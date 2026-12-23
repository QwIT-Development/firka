# IETF hackathon vectors

From https://github.com/IETF-Hackathon/pqc-certificates, commit
`ac57d88e70aca889c1659af6e3a2ce6dea608d1c`, `providers/bc/artifacts_certs_r5.zip`
(Bouncy Castle). The algorithm is `id-MLDSA65-Ed25519-SHA512`, OID 1.3.6.1.5.5.7.6.48.

- `*_priv.der`: the composite private key, PKCS#8 (ML-DSA-65 seed then Ed25519 seed).
- `*_ta.der`: the trust anchor certificate holding the matching public key, self-signed.

`signature.rs` verifies the TA's self-signature with this crate's own composite verifier, which
cross-checks the RFC 10073 construction against another implementation.
