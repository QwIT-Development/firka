//! Composite `id-MLDSA65-Ed25519-SHA512` signatures (RFC 10073, OID 1.3.6.1.5.5.7.6.48)
//! and the certificate chains built on them.

use std::time::{Duration, SystemTime};

use der::asn1::ObjectIdentifier;
use der::asn1::{BitString, GeneralizedTime, OctetString, Uint};
use der::{Decode, Encode};
use ed25519_dalek::Signer as _;
use ed25519_dalek::{
    Signature as EdSignature, SigningKey as EdSigningKey, VerifyingKey as EdVerifyingKey,
};
use ml_dsa::Keypair as _;
use ml_dsa::{
    MlDsa65, Signature as MlDsaSignature, SigningKey as MlDsaSigningKey,
    VerifyingKey as MlDsaVerifyingKey,
};
use sha2::{Digest, Sha256, Sha512};
use spki::{AlgorithmIdentifierOwned, SubjectPublicKeyInfoOwned};
use x509_cert::Certificate;
use x509_cert::Version;
use x509_cert::ext::Extension;
use x509_cert::ext::pkix::{BasicConstraints, ExtendedKeyUsage};
use x509_cert::name::Name;
use x509_cert::time::{Time, Validity};

const COMPOSITE_OID: &str = "1.3.6.1.5.5.7.6.48";
const CODE_SIGNING_OID: ObjectIdentifier = ObjectIdentifier::new_unwrap("1.3.6.1.5.5.7.3.3");
const BASIC_CONSTRAINTS_OID: ObjectIdentifier = ObjectIdentifier::new_unwrap("2.5.29.19");
const EXTENDED_KEY_USAGE_OID: ObjectIdentifier = ObjectIdentifier::new_unwrap("2.5.29.37");

/// `CompositeAlgorithmSignatures2025`
const PREFIX: &[u8] = b"CompositeAlgorithmSignatures2025";
const LABEL: &[u8] = b"COMPSIG-MLDSA65-Ed25519-SHA512";

const MLDSA65_PUBLIC_KEY_LEN: usize = 1952;
const MLDSA65_SIGNATURE_LEN: usize = 3309;
const ED25519_PUBLIC_KEY_LEN: usize = 32;
const ED25519_SIGNATURE_LEN: usize = 64;

/// Length of a serialized composite public key
pub const PUBLIC_KEY_LEN: usize = MLDSA65_PUBLIC_KEY_LEN + ED25519_PUBLIC_KEY_LEN;
/// Length of a serialized composite signature
pub const SIGNATURE_LEN: usize = MLDSA65_SIGNATURE_LEN + ED25519_SIGNATURE_LEN;
/// Length of a serialized composite private key: the ML-DSA seed then the Ed25519 seed
pub const PRIVATE_KEY_LEN: usize = 64;

const PRIVATE_KEY_TAG: &str = "PRIVATE KEY";
const CERTIFICATE_TAG: &str = "CERTIFICATE";

#[derive(Debug, thiserror::Error)]
pub enum SignatureError {
    #[error("signature: {0}")]
    Invalid(String),
    #[error("certificate: {0}")]
    Cert(String),
    #[error("key: {0}")]
    Key(String),
    #[error("unsupported signature algorithm: {oid}")]
    UnsupportedAlgorithm { oid: String },
    #[error("PEM: {0}")]
    Pem(String),
    #[error("encoding: {0}")]
    Der(#[from] der::Error),
}

impl From<pem::PemError> for SignatureError {
    fn from(e: pem::PemError) -> Self {
        Self::Pem(e.to_string())
    }
}

fn invalid<T>(msg: impl Into<String>) -> Result<T, SignatureError> {
    Err(SignatureError::Invalid(msg.into()))
}

/// The composite signature algorithms Firka accepts. Only post-quantum/classical composites
/// qualify: a classical-only or purely post-quantum algorithm is never on this list.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SignatureAlgorithm {
    /// `id-MLDSA65-Ed25519-SHA512`, RFC 10073
    MlDsa65Ed25519Sha512,
}

/// Every algorithm [`SignatureAlgorithm`] has; the only place an algorithm is accepted.
pub const SUPPORTED_ALGORITHMS: &[SignatureAlgorithm] = &[SignatureAlgorithm::MlDsa65Ed25519Sha512];

impl SignatureAlgorithm {
    /// The algorithm's object identifier.
    pub fn oid(self) -> ObjectIdentifier {
        match self {
            Self::MlDsa65Ed25519Sha512 => oid(COMPOSITE_OID),
        }
    }

    /// The algorithm's RFC 10073 name.
    pub fn name(self) -> &'static str {
        match self {
            Self::MlDsa65Ed25519Sha512 => "id-MLDSA65-Ed25519-SHA512",
        }
    }

    /// The algorithm for an OID, if Firka accepts it.
    pub fn from_oid(oid: &ObjectIdentifier) -> Option<Self> {
        SUPPORTED_ALGORITHMS
            .iter()
            .copied()
            .find(|a| a.oid() == *oid)
    }

    /// The algorithm identifier (no parameters), as certificates carry it.
    pub fn algorithm_identifier(self) -> AlgorithmIdentifierOwned {
        AlgorithmIdentifierOwned {
            oid: self.oid(),
            parameters: None,
        }
    }

    /// Length of the serialized composite public key
    fn public_key_len(self) -> usize {
        match self {
            Self::MlDsa65Ed25519Sha512 => PUBLIC_KEY_LEN,
        }
    }

    /// Length of the serialized composite signature
    fn signature_len(self) -> usize {
        match self {
            Self::MlDsa65Ed25519Sha512 => SIGNATURE_LEN,
        }
    }

    /// Checks `signature` over `message` against the composite public key `key` (the
    /// SubjectPublicKeyInfo's bits).
    fn verify_key(
        self,
        message: &[u8],
        signature: &[u8],
        key: &[u8],
    ) -> Result<(), SignatureError> {
        match self {
            Self::MlDsa65Ed25519Sha512 => verify_mldsa65_ed25519(message, signature, key),
        }
    }

    /// Checks a composite signature against a SubjectPublicKeyInfo, which must use this algorithm.
    ///
    /// # Errors
    /// Returns [`SignatureError::UnsupportedAlgorithm`] for another key algorithm, and
    /// [`SignatureError::Invalid`] when either component fails or the input is malformed.
    pub fn verify_signature(
        self,
        message: &[u8],
        signature: &[u8],
        public_key_der: &[u8],
    ) -> Result<(), SignatureError> {
        let spki = SubjectPublicKeyInfoOwned::from_der(public_key_der).map_err(|_| {
            SignatureError::Invalid("public key is not a SubjectPublicKeyInfo".into())
        })?;
        if spki.algorithm.oid != self.oid() {
            return Err(SignatureError::UnsupportedAlgorithm {
                oid: spki.algorithm.oid.to_string(),
            });
        }
        let key = spki.subject_public_key.raw_bytes();
        if key.len() != self.public_key_len() {
            return invalid("public key has the wrong length");
        }
        if signature.len() != self.signature_len() {
            return invalid("signature has the wrong length");
        }
        self.verify_key(message, signature, key)
    }
}

fn oid(s: &str) -> ObjectIdentifier {
    ObjectIdentifier::new_unwrap(s)
}

fn verify_mldsa65_ed25519(
    message: &[u8],
    signature: &[u8],
    key: &[u8],
) -> Result<(), SignatureError> {
    let (mldsa_key, rest) = fixed::<MLDSA65_PUBLIC_KEY_LEN>(key, "public key")?;
    let ed_key: &[u8; ED25519_PUBLIC_KEY_LEN] = rest
        .try_into()
        .map_err(|_| SignatureError::Invalid("Ed25519 public key is not 32 bytes".into()))?;
    let (mldsa_sig, rest) = fixed::<MLDSA65_SIGNATURE_LEN>(signature, "signature")?;
    let ed_sig: &[u8; ED25519_SIGNATURE_LEN] = rest
        .try_into()
        .map_err(|_| SignatureError::Invalid("Ed25519 signature is not 64 bytes".into()))?;

    let m_prime = message_representative(message, b"");
    let mldsa = MlDsaVerifyingKey::<MlDsa65>::decode(mldsa_key.into());
    let mldsa_sig = MlDsaSignature::<MlDsa65>::decode(mldsa_sig.into())
        .ok_or_else(|| SignatureError::Invalid("malformed ML-DSA signature".into()))?;
    if !mldsa.verify_with_context(&m_prime, LABEL, &mldsa_sig) {
        return invalid("ML-DSA component does not verify");
    }
    let ed = EdVerifyingKey::from_bytes(ed_key)
        .map_err(|_| SignatureError::Invalid("malformed Ed25519 public key".into()))?;
    let ed_sig = EdSignature::from_bytes(ed_sig);
    ed.verify_strict(&m_prime, &ed_sig)
        .map_err(|_| SignatureError::Invalid("Ed25519 component does not verify".into()))
}
/// Builds the message representative `Prefix || Label || len(ctx) || ctx || PH(M)` (RFC 10073 3.2).
fn message_representative(message: &[u8], ctx: &[u8]) -> Vec<u8> {
    let mut m = Vec::with_capacity(PREFIX.len() + LABEL.len() + 1 + ctx.len() + 64);
    m.extend_from_slice(PREFIX);
    m.extend_from_slice(LABEL);
    // Callers only pass the empty context.
    m.push(ctx.len().try_into().unwrap_or(u8::MAX));
    m.extend_from_slice(ctx);
    m.extend_from_slice(&Sha512::digest(message));
    m
}

fn fixed<'a, const N: usize>(
    bytes: &'a [u8],
    what: &str,
) -> Result<(&'a [u8; N], &'a [u8]), SignatureError> {
    bytes
        .split_first_chunk::<N>()
        .ok_or_else(|| SignatureError::Invalid(format!("short {what}")))
}
/// A composite signing key, for the one algorithm Firka issues with.
pub struct SigningKey {
    mldsa: MlDsaSigningKey<MlDsa65>,
    ed: EdSigningKey,
}

impl SigningKey {
    /// The algorithm this key signs with.
    pub fn algorithm(&self) -> SignatureAlgorithm {
        SignatureAlgorithm::MlDsa65Ed25519Sha512
    }

    /// Generates a fresh key from the OS RNG.
    ///
    /// # Errors
    /// Returns [`SignatureError::Key`] when the OS RNG fails.
    pub fn generate() -> Result<Self, SignatureError> {
        let mut seed = [0u8; PRIVATE_KEY_LEN];
        getrandom::fill(&mut seed).map_err(|e| SignatureError::Key(e.to_string()))?;
        let (mldsa_seed, ed_seed) = seed.split_at(32);
        Ok(Self {
            mldsa: MlDsaSigningKey::<MlDsa65>::from_seed(
                mldsa_seed.try_into().expect("32-byte seed"),
            ),
            ed: EdSigningKey::from_bytes(ed_seed.try_into().expect("32-byte seed")),
        })
    }

    /// Loads a PKCS#8 `PRIVATE KEY` PEM whose `privateKey` holds the 64 seed bytes (RFC 10073 4.2).
    ///
    /// # Errors
    /// Returns [`SignatureError::UnsupportedAlgorithm`] for any other algorithm.
    pub fn from_pem(pem_text: &str) -> Result<Self, SignatureError> {
        let der = single_pem(pem_text, PRIVATE_KEY_TAG)?;
        let info = PrivateKeyInfo::from_der(&der)
            .map_err(|_| SignatureError::Key("not a PKCS#8 key".into()))?;
        if SignatureAlgorithm::from_oid(&info.algorithm.oid)
            != Some(SignatureAlgorithm::MlDsa65Ed25519Sha512)
        {
            return Err(SignatureError::UnsupportedAlgorithm {
                oid: info.algorithm.oid.to_string(),
            });
        }
        let seed: &[u8; PRIVATE_KEY_LEN] = info
            .private_key
            .as_bytes()
            .try_into()
            .map_err(|_| SignatureError::Key("private key is not 64 bytes".into()))?;
        let (mldsa_seed, ed_seed) = seed.split_at(32);
        Ok(Self {
            mldsa: MlDsaSigningKey::<MlDsa65>::from_seed(
                mldsa_seed.try_into().expect("32-byte seed"),
            ),
            ed: EdSigningKey::from_bytes(ed_seed.try_into().expect("32-byte seed")),
        })
    }

    /// The private key as the PKCS#8 PEM [`Self::from_pem`] reads.
    ///
    /// # Errors
    /// Returns [`SignatureError::Der`] if the key does not encode.
    pub fn to_pem(&self) -> Result<String, SignatureError> {
        let mut seed = Vec::with_capacity(PRIVATE_KEY_LEN);
        seed.extend_from_slice(self.mldsa.as_seed().as_slice());
        seed.extend_from_slice(self.ed.as_bytes());
        let info = PrivateKeyInfo {
            version: 0u8,
            algorithm: self.algorithm().algorithm_identifier(),
            private_key: OctetString::new(seed)?,
        };
        Ok(encode_pem(PRIVATE_KEY_TAG, &info.to_der()?))
    }

    /// The SubjectPublicKeyInfo, DER encoded.
    ///
    /// # Errors
    /// Returns [`SignatureError::Der`] if the key does not encode.
    pub fn public_key_der(&self) -> Result<Vec<u8>, SignatureError> {
        let mut key = Vec::with_capacity(PUBLIC_KEY_LEN);
        key.extend_from_slice(&self.mldsa.verifying_key().encode());
        key.extend_from_slice(self.ed.verifying_key().as_bytes());
        let spki = SubjectPublicKeyInfoOwned {
            algorithm: self.algorithm().algorithm_identifier(),
            subject_public_key: BitString::from_bytes(&key)?,
        };
        Ok(spki.to_der()?)
    }

    /// Signs `message` with an empty application context.
    pub fn sign(&self, message: &[u8]) -> Vec<u8> {
        let m_prime = message_representative(message, b"");
        // Only a context over 255 bytes fails.
        let mldsa_sig = self
            .mldsa
            .expanded_key()
            .sign_deterministic(&m_prime, LABEL)
            .expect("short context");
        let ed_sig = self.ed.sign(&m_prime);
        let mut sig = Vec::with_capacity(SIGNATURE_LEN);
        sig.extend_from_slice(&mldsa_sig.encode());
        sig.extend_from_slice(&ed_sig.to_bytes());
        sig
    }
}

/// PKCS#8 `OneAsymmetricKey`, version 0, no public key (RFC 10073 section 5).
#[derive(der::Sequence)]
struct PrivateKeyInfo {
    version: u8,
    algorithm: AlgorithmIdentifierOwned,
    private_key: OctetString,
}

/// A trusted root certificate: its DER, which ends chains, and its SHA-256, which identifies it.
#[derive(Clone, Debug)]
pub struct Root {
    der: Vec<u8>,
    sha256: [u8; 32],
}

impl Root {
    /// Wraps a root certificate given as DER.
    ///
    /// # Errors
    /// Returns [`SignatureError::Cert`] when the bytes are not a certificate.
    pub fn from_der(der: Vec<u8>) -> Result<Self, SignatureError> {
        Certificate::from_der(&der)
            .map_err(|_| SignatureError::Cert("root is not a certificate".into()))?;
        let sha256 = Sha256::digest(&der).into();
        Ok(Self { der, sha256 })
    }

    /// Wraps a root certificate given as PEM.
    ///
    /// # Errors
    /// Returns [`SignatureError::Pem`] or [`SignatureError::Cert`] when it is not a certificate.
    pub fn from_pem(pem_text: &str) -> Result<Self, SignatureError> {
        Self::from_der(single_pem(pem_text, CERTIFICATE_TAG)?)
    }

    /// SHA-256 of the certificate DER
    pub fn sha256(&self) -> &[u8; 32] {
        &self.sha256
    }

    /// The certificate DER
    pub fn der(&self) -> &[u8] {
        &self.der
    }
}

/// The roots a chain may end at.
#[derive(Clone, Debug, Default)]
pub struct TrustAnchors {
    roots: Vec<Root>,
}

impl TrustAnchors {
    /// An empty set; add roots with [`Self::add_pem`].
    pub fn new() -> Self {
        Self::default()
    }

    /// The Firka Root CA, plus the Firka Dev Root when `dev` is set in a build with the
    /// `dev-root` feature; release builds never contain the dev root.
    pub fn firka(dev: bool) -> Self {
        let mut anchors = Self::new();
        // Shipped with the crate.
        anchors
            .add_pem(include_str!("../certs/root.pem"))
            .expect("Firka Root CA parses");
        #[cfg(feature = "dev-root")]
        if dev {
            anchors
                .add_pem(include_str!("../testdata/dev/root.pem"))
                .expect("Firka Dev Root parses");
        }
        #[cfg(not(feature = "dev-root"))]
        let _ = dev;
        anchors
    }

    /// Trusts these DER certificates, for tests.
    pub fn from_roots(ders: &[&[u8]]) -> Self {
        let mut anchors = Self::new();
        for der in ders {
            anchors.add_der(der.to_vec()).expect("root parses");
        }
        anchors
    }

    /// Adds a root from PEM.
    ///
    /// # Errors
    /// Returns [`SignatureError::Pem`] or [`SignatureError::Cert`] when it is not a certificate.
    pub fn add_pem(&mut self, pem_text: &str) -> Result<(), SignatureError> {
        self.add_der(single_pem(pem_text, CERTIFICATE_TAG)?)
    }

    /// Adds a root from DER.
    ///
    /// # Errors
    /// Returns [`SignatureError::Cert`] when it is not a certificate.
    pub fn add_der(&mut self, der: Vec<u8>) -> Result<(), SignatureError> {
        self.roots.push(Root::from_der(der)?);
        Ok(())
    }

    /// The roots, in the order they were added.
    pub fn roots(&self) -> &[Root] {
        &self.roots
    }

    /// The certificate of the root named by `subject` (DER), parsed.
    fn issuer_of(&self, subject: &[u8]) -> Option<Certificate> {
        self.roots
            .iter()
            .map(|r| Certificate::from_der(&r.der).expect("root parses"))
            .find(|c| {
                c.tbs_certificate()
                    .subject()
                    .to_der()
                    .is_ok_and(|d| d == subject)
            })
    }
}

fn single_pem(text: &str, tag: &str) -> Result<Vec<u8>, SignatureError> {
    pem::parse_many(text)?
        .into_iter()
        .find(|b| b.tag() == tag)
        .map(|b| b.into_contents())
        .ok_or_else(|| SignatureError::Pem(format!("no {tag} block")))
}

fn encode_pem(tag: &str, der: &[u8]) -> String {
    pem::encode(&pem::Pem::new(tag, der))
}

/// Parses the certificates of a PEM file, in file order.
///
/// # Errors
/// Returns [`SignatureError::Cert`] for a block that is not a certificate.
pub fn parse_chain(chain_pem: &str) -> Result<Vec<Certificate>, SignatureError> {
    pem::parse_many(chain_pem)?
        .into_iter()
        .filter(|b| b.tag() == CERTIFICATE_TAG)
        .map(|b| {
            Certificate::from_der(&b.into_contents())
                .map_err(|e| SignatureError::Cert(e.to_string()))
        })
        .collect()
}

/// Verifies that `signature` over `message` was made by the leaf of `chain_pem` (leaf first, then
/// intermediates; the root may be left out) and that the chain ends at one of `anchors`.
///
/// Every certificate must be signed with OID .48 by the next one, issuers must be CAs, the leaf
/// must carry the `codeSigning` EKU, and everything must be valid at `now`.
///
/// # Errors
/// Returns [`SignatureError::Invalid`] for a bad signature and [`SignatureError::Cert`] for a chain
/// that breaks any rule.
pub fn verify(
    message: &[u8],
    signature: &[u8],
    chain_pem: &str,
    anchors: &TrustAnchors,
    now: SystemTime,
) -> Result<(), SignatureError> {
    let certs = parse_chain(chain_pem)?;
    verify_chain(&certs, anchors, now)?;
    // The chain check accepted the leaf's key algorithm.
    let leaf = &certs[0].tbs_certificate().subject_public_key_info();
    let algorithm = signature_algorithm(&certs[0])?;
    algorithm.verify_signature(message, signature, &leaf.to_der()?)
}

/// The chain rules of [`verify`], without the message signature.
///
/// # Errors
/// Returns [`SignatureError::UnsupportedAlgorithm`] when a certificate is signed or holds a key
/// with an algorithm outside [`SUPPORTED_ALGORITHMS`], and [`SignatureError::Cert`] for a chain
/// that breaks any other rule.
pub fn verify_chain(
    certs: &[Certificate],
    anchors: &TrustAnchors,
    now: SystemTime,
) -> Result<(), SignatureError> {
    if certs.is_empty() {
        return Err(SignatureError::Cert("chain has no certificate".into()));
    }
    for (i, cert) in certs.iter().enumerate() {
        let tbs = cert.tbs_certificate();
        let algorithm = signature_algorithm(cert)?;
        let key_algorithm = SignatureAlgorithm::from_oid(
            &tbs.subject_public_key_info().algorithm.oid,
        )
        .ok_or_else(|| SignatureError::UnsupportedAlgorithm {
            oid: tbs.subject_public_key_info().algorithm.oid.to_string(),
        })?;
        if key_algorithm != algorithm {
            return Err(SignatureError::Cert(format!(
                "certificate {i} key and signature algorithms differ"
            )));
        }
        if tbs.validity().not_before.to_system_time() > now {
            return Err(SignatureError::Cert(format!(
                "certificate {i} is not valid yet"
            )));
        }
        if tbs.validity().not_after.to_system_time() < now {
            return Err(SignatureError::Cert(format!("certificate {i} has expired")));
        }
        let root = if certs.get(i + 1).is_none() {
            anchors.issuer_of(&tbs.issuer().to_der()?)
        } else {
            None
        };
        let issuer = match (certs.get(i + 1), root.as_ref()) {
            (Some(next), _) => next,
            (None, Some(root)) => root,
            (None, None) => {
                return Err(SignatureError::Cert(format!(
                    "certificate {i} has no trusted issuer"
                )));
            }
        };
        if i > 0 {
            require_ca(cert, &format!("certificate {i}"))?;
        }
        require_ca(issuer, &format!("issuer of certificate {i}"))?;
        if i == 0 {
            require_code_signing(cert)?;
        }
        algorithm
            .verify_signature(
                &tbs.to_der()?,
                cert.signature().raw_bytes(),
                &issuer
                    .tbs_certificate()
                    .subject_public_key_info()
                    .to_der()?,
            )
            .map_err(|e| {
                SignatureError::Cert(format!("certificate {i} is not signed by its issuer: {e}"))
            })?;
    }
    Ok(())
}

/// The algorithm a certificate is signed with, requiring `signatureAlgorithm` and the
/// `tbsCertificate.signature` to name the same supported algorithm.
fn signature_algorithm(cert: &Certificate) -> Result<SignatureAlgorithm, SignatureError> {
    let outer = SignatureAlgorithm::from_oid(&cert.signature_algorithm().oid).ok_or_else(|| {
        SignatureError::UnsupportedAlgorithm {
            oid: cert.signature_algorithm().oid.to_string(),
        }
    })?;
    let inner =
        SignatureAlgorithm::from_oid(&cert.tbs_certificate().signature().oid).ok_or_else(|| {
            SignatureError::UnsupportedAlgorithm {
                oid: cert.tbs_certificate().signature().oid.to_string(),
            }
        })?;
    if outer != inner {
        return Err(SignatureError::Cert(
            "signatureAlgorithm differs from tbsCertificate.signature".into(),
        ));
    }
    Ok(outer)
}

fn extension<'a, T: Decode<'a>>(
    cert: &'a Certificate,
    oid: ObjectIdentifier,
) -> Result<Option<T>, SignatureError> {
    cert.tbs_certificate()
        .extensions()
        .into_iter()
        .flatten()
        .find(|e| e.extn_id == oid)
        .map(|e| {
            T::from_der(e.extn_value.as_bytes()).map_err(|e| SignatureError::Cert(e.to_string()))
        })
        .transpose()
}

fn require_ca(cert: &Certificate, what: &str) -> Result<(), SignatureError> {
    match extension::<BasicConstraints>(cert, BASIC_CONSTRAINTS_OID)? {
        Some(bc) if bc.ca => Ok(()),
        _ => Err(SignatureError::Cert(format!("{what} is not a CA"))),
    }
}

fn require_code_signing(cert: &Certificate) -> Result<(), SignatureError> {
    match extension::<ExtendedKeyUsage>(cert, EXTENDED_KEY_USAGE_OID)? {
        Some(eku) if eku.0.contains(&CODE_SIGNING_OID) => Ok(()),
        _ => Err(SignatureError::Cert("leaf may not sign code".into())),
    }
}

/// An issued certificate.
#[derive(Clone, Debug)]
pub struct Issued {
    cert_der: Vec<u8>,
    cert_pem: String,
}

impl Issued {
    /// The certificate as PEM
    pub fn pem(&self) -> &str {
        &self.cert_pem
    }

    /// The certificate DER
    pub fn der(&self) -> &[u8] {
        &self.cert_der
    }
}

/// Creates a self-signed CA named `subject` (RFC 4514, e.g. `CN=Firka Root`), valid from an hour
/// ago for `validity_days`, with a fresh key.
///
/// # Errors
/// Returns a [`SignatureError`] when key generation or encoding fails.
pub fn issue_root(
    subject: &str,
    validity_days: u64,
) -> Result<(SigningKey, Issued), SignatureError> {
    let key = SigningKey::generate()?;
    let cert = issue(
        &key,
        subject,
        Some(subject),
        &key,
        true,
        validity_days,
        None,
    )?;
    Ok((key, cert))
}

/// Creates a code-signing certificate named `subject`, issued by `issuer_cert` (DER) with
/// `issuer_key`, with a fresh key.
///
/// # Errors
/// Returns a [`SignatureError`] when key generation or encoding fails.
pub fn issue_signer(
    issuer_key: &SigningKey,
    issuer_cert: &[u8],
    subject: &str,
    validity_days: u64,
) -> Result<(SigningKey, Issued), SignatureError> {
    let issuer =
        Certificate::from_der(issuer_cert).map_err(|e| SignatureError::Cert(e.to_string()))?;
    let key = SigningKey::generate()?;
    let cert = issue(
        &key,
        subject,
        None,
        issuer_key,
        false,
        validity_days,
        Some(issuer.tbs_certificate().subject().clone()),
    )?;
    Ok((key, cert))
}

fn name(s: &str) -> Result<Name, SignatureError> {
    s.parse()
        .map_err(|e: der::Error| SignatureError::Cert(e.to_string()))
}

/// The certificate's DER shape, built by hand because `x509-cert` keeps its fields private.
#[derive(der::Sequence)]
struct TbsDer {
    #[asn1(context_specific = "0", tag_mode = "EXPLICIT")]
    version: Version,
    serial_number: Uint,
    signature: AlgorithmIdentifierOwned,
    issuer: Name,
    validity: Validity,
    subject: Name,
    subject_public_key_info: SubjectPublicKeyInfoOwned,
    #[asn1(context_specific = "3", tag_mode = "EXPLICIT", optional = "true")]
    extensions: Option<Vec<Extension>>,
}

#[derive(der::Sequence)]
struct CertificateDer {
    tbs_certificate: TbsDer,
    signature_algorithm: AlgorithmIdentifierOwned,
    signature: BitString,
}

fn issue(
    subject_key: &SigningKey,
    subject: &str,
    issuer: Option<&str>,
    issuer_key: &SigningKey,
    ca: bool,
    validity_days: u64,
    issuer_name: Option<Name>,
) -> Result<Issued, SignatureError> {
    let mut serial = [0u8; 16];
    getrandom::fill(&mut serial).map_err(|e| SignatureError::Cert(e.to_string()))?;
    serial[0] |= 0x01;
    let now = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .map_err(|e| SignatureError::Cert(e.to_string()))?;
    let time = |secs: u64| {
        Ok::<_, SignatureError>(Time::GeneralTime(GeneralizedTime::from_unix_duration(
            Duration::from_secs(secs),
        )?))
    };
    let exts = vec![
        Extension {
            extn_id: BASIC_CONSTRAINTS_OID,
            critical: true,
            extn_value: OctetString::new(
                BasicConstraints {
                    ca,
                    path_len_constraint: None,
                }
                .to_der()?,
            )?,
        },
        Extension {
            extn_id: EXTENDED_KEY_USAGE_OID,
            critical: false,
            extn_value: OctetString::new(ExtendedKeyUsage(vec![CODE_SIGNING_OID]).to_der()?)?,
        },
    ];
    let algorithm = SignatureAlgorithm::MlDsa65Ed25519Sha512;
    let tbs = TbsDer {
        version: Version::V3,
        serial_number: Uint::new(&serial)?,
        signature: algorithm.algorithm_identifier(),
        issuer: match issuer_name {
            Some(n) => n,
            None => name(issuer.expect("a root passes its subject"))?,
        },
        validity: Validity::new(
            time(now.as_secs().saturating_sub(3600))?,
            time(now.as_secs() + validity_days * 86_400)?,
        ),
        subject: name(subject)?,
        subject_public_key_info: SubjectPublicKeyInfoOwned::from_der(
            &subject_key.public_key_der()?,
        )
        .map_err(|e| SignatureError::Cert(e.to_string()))?,
        extensions: Some(exts),
    };
    let signature = issuer_key.sign(&tbs.to_der()?);
    let cert = CertificateDer {
        tbs_certificate: tbs,
        signature_algorithm: algorithm.algorithm_identifier(),
        signature: BitString::from_bytes(&signature)?,
    };
    let cert_der = cert.to_der()?;
    // Round-trips through x509-cert, which is what verification reads.
    Certificate::from_der(&cert_der).map_err(|e| SignatureError::Cert(e.to_string()))?;
    Ok(Issued {
        cert_pem: encode_pem(CERTIFICATE_TAG, &cert_der),
        cert_der,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    const IETF_DIR: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/testdata/ietf");
    const MLDSA65_OID: &str = "2.16.840.1.101.3.4.3.18";
    const ED25519_OID: &str = "1.3.101.112";

    fn ietf(name: &str) -> Vec<u8> {
        std::fs::read(format!("{IETF_DIR}/{name}")).expect("IETF vector present")
    }

    struct TestCa {
        root_key: SigningKey,
        root: Issued,
        signer_key: SigningKey,
        signer: Issued,
    }

    fn test_ca() -> TestCa {
        let (root_key, root) = issue_root("CN=Firka Test Root", 30).expect("root");
        let (signer_key, signer) =
            issue_signer(&root_key, root.der(), "CN=Firka Test Signer", 30).expect("signer");
        TestCa {
            root_key,
            root,
            signer_key,
            signer,
        }
    }

    fn now() -> SystemTime {
        SystemTime::now()
    }

    #[test]
    fn ietf_vector_verifies_with_our_composite_verifier() {
        let key = SigningKey::from_pem(&encode_pem(
            PRIVATE_KEY_TAG,
            &ietf("MLDSA65-Ed25519-SHA512-1.3.6.1.5.5.7.6.48_priv.der"),
        ))
        .expect("IETF key parses");
        let ta = Certificate::from_der(&ietf("MLDSA65-Ed25519-SHA512-1.3.6.1.5.5.7.6.48_ta.der"))
            .expect("IETF TA parses");
        let spki = ta
            .tbs_certificate()
            .subject_public_key_info()
            .to_der()
            .expect("spki");
        assert_eq!(
            key.public_key_der().expect("der"),
            spki,
            "the vector key is the TA's key"
        );
        let algorithm = SignatureAlgorithm::MlDsa65Ed25519Sha512;
        // Bouncy Castle's signature over its own TBS: a cross-check against another implementation.
        algorithm
            .verify_signature(
                &ta.tbs_certificate().to_der().expect("tbs"),
                ta.signature().raw_bytes(),
                &spki,
            )
            .expect("BC signature verifies");
        algorithm
            .verify_signature(b"hello", &key.sign(b"hello"), &spki)
            .expect("own signature verifies");
        assert!(
            algorithm
                .verify_signature(b"hellO", &key.sign(b"hello"), &spki)
                .is_err()
        );
    }

    #[test]
    fn sign_verify_round_trip() {
        let ca = test_ca();
        let anchors = TrustAnchors::from_roots(&[ca.root.der()]);
        let sig = ca.signer_key.sign(b"m");
        let full = format!("{}{}", ca.signer.pem(), ca.root.pem());
        verify(b"m", &sig, &full, &anchors, now()).expect("full chain");
        verify(b"m", &sig, ca.signer.pem(), &anchors, now()).expect("root left out");
        assert!(
            matches!(
                verify(
                    b"m",
                    &sig,
                    &full,
                    &anchors,
                    now() + Duration::from_secs(86400 * 31)
                ),
                Err(SignatureError::Cert(_))
            ),
            "expired leaf"
        );
        assert!(
            verify(b"m", &sig, &full, &TrustAnchors::new(), now()).is_err(),
            "unknown root"
        );
        assert!(
            verify(b"x", &sig, ca.signer.pem(), &anchors, now()).is_err(),
            "other message"
        );
        assert!(
            verify(
                b"m",
                &sig,
                ca.signer.pem(),
                &anchors,
                now() - Duration::from_secs(86400 * 2)
            )
            .is_err(),
            "not valid yet"
        );
    }

    #[test]
    fn private_key_survives_pem() {
        let key = SigningKey::generate().expect("key");
        let reloaded = SigningKey::from_pem(&key.to_pem().expect("pem")).expect("reload");
        assert_eq!(
            key.public_key_der().expect("der"),
            reloaded.public_key_der().expect("der")
        );
        assert_eq!(key.sign(b"a"), reloaded.sign(b"a"), "deterministic");
    }

    /// A certificate with `spki` and `extensions`, signed by `sign` over its TBS.
    fn foreign_cert(
        spki: SubjectPublicKeyInfoOwned,
        algorithm: AlgorithmIdentifierOwned,
        subject: &str,
        issuer: &Name,
        exts: Vec<Extension>,
        sign: impl Fn(&[u8]) -> Vec<u8>,
    ) -> Certificate {
        let now = SystemTime::now()
            .duration_since(SystemTime::UNIX_EPOCH)
            .expect("clock");
        let time = |secs: u64| {
            Time::GeneralTime(
                GeneralizedTime::from_unix_duration(Duration::from_secs(secs)).expect("time"),
            )
        };
        let tbs = TbsDer {
            version: Version::V3,
            serial_number: Uint::new(&[0x01, 0x02, 0x03][..]).expect("serial"),
            signature: algorithm.clone(),
            issuer: issuer.clone(),
            validity: Validity::new(
                time(now.as_secs() - 3600),
                time(now.as_secs() + 86_400 * 30),
            ),
            subject: name(subject).expect("name"),
            subject_public_key_info: spki,
            extensions: (!exts.is_empty()).then_some(exts),
        };
        let signature = sign(&tbs.to_der().expect("tbs"));
        let der = CertificateDer {
            tbs_certificate: tbs,
            signature_algorithm: algorithm,
            signature: BitString::from_bytes(&signature).expect("bits"),
        }
        .to_der()
        .expect("der");
        Certificate::from_der(&der).expect("round-trips")
    }

    fn ca_ext(code_signing: bool) -> Vec<Extension> {
        let mut exts = vec![Extension {
            extn_id: BASIC_CONSTRAINTS_OID,
            critical: true,
            extn_value: OctetString::new(
                BasicConstraints {
                    ca: true,
                    path_len_constraint: None,
                }
                .to_der()
                .expect("der"),
            )
            .expect("octets"),
        }];
        exts.extend(code_signing.then(|| {
            Extension {
                extn_id: EXTENDED_KEY_USAGE_OID,
                critical: false,
                extn_value: OctetString::new(
                    ExtendedKeyUsage(vec![CODE_SIGNING_OID])
                        .to_der()
                        .expect("der"),
                )
                .expect("octets"),
            }
        }));
        exts
    }

    fn spki(oid_text: &str, key: &[u8]) -> SubjectPublicKeyInfoOwned {
        SubjectPublicKeyInfoOwned {
            algorithm: AlgorithmIdentifierOwned {
                oid: oid(oid_text),
                parameters: None,
            },
            subject_public_key: BitString::from_bytes(key).expect("bits"),
        }
    }

    fn ed_key() -> EdSigningKey {
        let mut seed = [0u8; 32];
        getrandom::fill(&mut seed).expect("rng");
        EdSigningKey::from_bytes(&seed)
    }

    fn ed_algorithm() -> AlgorithmIdentifierOwned {
        AlgorithmIdentifierOwned {
            oid: oid(ED25519_OID),
            parameters: None,
        }
    }

    fn der_pem(cert: &Certificate) -> String {
        encode_pem(CERTIFICATE_TAG, &cert.to_der().expect("der"))
    }

    fn ed25519_chain() -> (TrustAnchors, String, Vec<u8>) {
        let root_key = ed_key();
        let root = foreign_cert(
            spki(ED25519_OID, root_key.verifying_key().as_bytes()),
            ed_algorithm(),
            "CN=Ed Root",
            &name("CN=Ed Root").expect("name"),
            ca_ext(false),
            |m| root_key.sign(m).to_bytes().to_vec(),
        );
        let signer_key = ed_key();
        let signer = foreign_cert(
            spki(ED25519_OID, signer_key.verifying_key().as_bytes()),
            ed_algorithm(),
            "CN=Ed Signer",
            root.tbs_certificate().subject(),
            ca_ext(true),
            |m| signer_key.sign(m).to_bytes().to_vec(),
        );
        (
            TrustAnchors::from_roots(&[&root.to_der().expect("der")]),
            format!("{}{}", der_pem(&signer), der_pem(&root)),
            signer_key.sign(b"m").to_bytes().to_vec(),
        )
    }

    #[test]
    fn classical_ed25519_chain_is_unsupported() {
        let (anchors, chain, sig) = ed25519_chain();
        assert!(matches!(
            verify(b"m", &sig, &chain, &anchors, now()),
            Err(SignatureError::UnsupportedAlgorithm { .. })
        ));
    }

    #[test]
    fn pure_mldsa_leaf_key_is_unsupported() {
        let ca = test_ca();
        let mldsa_key =
            MlDsaSigningKey::<MlDsa65>::from_seed((&[7u8; 32][..]).try_into().expect("32 bytes"));
        let leaf = foreign_cert(
            spki(MLDSA65_OID, &mldsa_key.verifying_key().encode()),
            SignatureAlgorithm::MlDsa65Ed25519Sha512.algorithm_identifier(),
            "CN=Pure",
            Certificate::from_der(ca.root.der())
                .expect("root")
                .tbs_certificate()
                .subject(),
            ca_ext(true),
            |m| ca.root_key.sign(m),
        );
        let chain = format!("{}{}", der_pem(&leaf), ca.root.pem());
        let anchors = TrustAnchors::from_roots(&[ca.root.der()]);
        assert!(matches!(
            verify(b"m", &ca.root_key.sign(b"m"), &chain, &anchors, now()),
            Err(SignatureError::UnsupportedAlgorithm { .. })
        ));
    }

    #[test]
    fn signing_key_rejects_other_algorithms() {
        let ed = ed_key();
        let info = PrivateKeyInfo {
            version: 0u8,
            algorithm: AlgorithmIdentifierOwned {
                oid: oid(ED25519_OID),
                parameters: None,
            },
            private_key: OctetString::new(ed.as_bytes().to_vec()).expect("octets"),
        };
        assert!(matches!(
            SigningKey::from_pem(&encode_pem(PRIVATE_KEY_TAG, &info.to_der().expect("der"))),
            Err(SignatureError::UnsupportedAlgorithm { .. })
        ));
    }
}
