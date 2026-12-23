//! Signed `.fpk` plugin packages, as described in `firka_plugin_api/spec/package.md`.

use std::collections::BTreeMap;
use std::io::{Cursor, Read, Write};
use std::path::Path;
use std::time::SystemTime;

use sha2::{Digest, Sha512};
use zip::ZipArchive;
use zip::write::SimpleFileOptions;

use crate::manifest::{Manifest, ManifestError};
use crate::signature::{SigningKey, TrustAnchors, verify};

const META_DIR: &str = "META-INF/";
const FILES_SHA512: &str = "META-INF/files.sha512";
const SIGNATURE: &str = "META-INF/signature.bin";
const SIGNER: &str = "META-INF/signer.pem";
const MANIFEST: &str = "firka-plugin.toml";

/// Most a package may hold uncompressed
pub const MAX_PACKAGE_BYTES: u64 = 64 * 1024 * 1024;

#[derive(Debug, thiserror::Error)]
pub enum PackageError {
    #[error(transparent)]
    Manifest(#[from] ManifestError),
    #[error(transparent)]
    Signature(#[from] crate::signature::SignatureError),
    #[error("package: {0}")]
    Invalid(String),
    #[error("package zip: {0}")]
    Zip(#[from] zip::result::ZipError),
    #[error("package I/O: {0}")]
    Io(#[from] std::io::Error),
}

fn invalid<T>(msg: impl Into<String>) -> Result<T, PackageError> {
    Err(PackageError::Invalid(msg.into()))
}

/// The files of a package by path, `META-INF/` included
type Files = BTreeMap<String, Vec<u8>>;

/// A parsed `.fpk`. Create it with [`Package::read`] or [`Package::open`].
#[derive(Debug)]
pub struct Package {
    manifest: Manifest,
    files: Files,
}

impl Package {
    /// Parses and validates the zip bytes of a package. Nothing is verified here; see [`Self::verify`].
    ///
    /// # Errors
    /// Returns a [`PackageError`] when the zip, an entry name, the size or the manifest is bad.
    pub fn read(bytes: &[u8]) -> Result<Self, PackageError> {
        let files = read_zip(bytes)?;
        let toml = files
            .get(MANIFEST)
            .ok_or_else(|| PackageError::Invalid(format!("{MANIFEST} is missing")))?;
        let manifest = Manifest::parse(
            std::str::from_utf8(toml)
                .map_err(|_| PackageError::Invalid("firka-plugin.toml is not UTF-8".into()))?,
        )?;
        Ok(Self { manifest, files })
    }

    /// Reads the file at `path` and hands it to [`Self::read`].
    ///
    /// # Errors
    /// Returns a [`PackageError`] when the file cannot be read or [`Self::read`] fails.
    pub fn open(path: impl AsRef<Path>) -> Result<Self, PackageError> {
        Self::read(&std::fs::read(path)?)
    }

    /// The parsed `firka-plugin.toml`
    pub fn manifest(&self) -> &Manifest {
        &self.manifest
    }

    /// The bytes of the file at `path`, if the package holds it.
    pub fn file(&self, path: &str) -> Option<&[u8]> {
        self.files.get(path).map(Vec::as_slice)
    }

    /// Every path in the package, sorted.
    pub fn paths(&self) -> impl Iterator<Item = &str> {
        self.files.keys().map(String::as_str)
    }

    /// The files `files.sha512` covers: everything outside `META-INF/`.
    pub fn content_files(&self) -> impl Iterator<Item = (&str, &[u8])> {
        self.files
            .iter()
            .filter(|(p, _)| !is_meta(p))
            .map(|(p, b)| (p.as_str(), b.as_slice()))
    }

    /// Checks that `META-INF/files.sha512` lists exactly the package's other files with matching
    /// hashes, and that `signature.bin` over it was made by the chain in `signer.pem`.
    ///
    /// # Errors
    /// Returns a [`PackageError`] for a missing or mismatching `META-INF` file or a bad chain.
    pub fn verify(&self, anchors: &TrustAnchors, now: SystemTime) -> Result<(), PackageError> {
        let listed = self
            .files
            .get(FILES_SHA512)
            .ok_or_else(|| PackageError::Invalid(format!("{FILES_SHA512} is missing")))?;
        let signature = self
            .files
            .get(SIGNATURE)
            .ok_or_else(|| PackageError::Invalid(format!("{SIGNATURE} is missing")))?;
        let signer = self
            .files
            .get(SIGNER)
            .ok_or_else(|| PackageError::Invalid(format!("{SIGNER} is missing")))?;
        let expected = files_sha512(self.content_files());
        if listed != expected.as_bytes() {
            return invalid("files.sha512 does not match the package's files");
        }
        let signer = std::str::from_utf8(signer)
            .map_err(|_| PackageError::Invalid("signer.pem is not UTF-8".into()))?;
        verify(listed, signature, signer, anchors, now)?;
        Ok(())
    }

    /// Writes every file of the package under `dir`.
    ///
    /// # Errors
    /// Returns a [`PackageError`] when a file cannot be written.
    pub fn extract_to(&self, dir: &Path) -> Result<(), PackageError> {
        for (path, bytes) in &self.files {
            let target = dir.join(path);
            if let Some(parent) = target.parent() {
                std::fs::create_dir_all(parent)?;
            }
            std::fs::write(target, bytes)?;
        }
        Ok(())
    }

    /// The raw content files, to re-seal.
    fn content(&self) -> Files {
        self.files
            .iter()
            .filter(|(p, _)| !is_meta(p))
            .map(|(p, b)| (p.clone(), b.clone()))
            .collect()
    }
}

fn is_meta(path: &str) -> bool {
    path.starts_with(META_DIR)
}

/// Checks an entry name: relative, with no `..`, no backslash, not empty.
fn check_name(name: &str) -> Result<(), PackageError> {
    let bad = name.is_empty()
        || name.starts_with('/')
        || name.contains('\\')
        || name.contains(':')
        || name
            .split('/')
            .any(|c| c.is_empty() && name != name.trim_end_matches('/'))
        || name
            .trim_end_matches('/')
            .split('/')
            .any(|c| c == ".." || c.is_empty());
    if bad {
        return invalid(format!("bad file name {name:?}"));
    }
    Ok(())
}

fn read_zip(bytes: &[u8]) -> Result<Files, PackageError> {
    let mut archive = ZipArchive::new(Cursor::new(bytes))?;
    let mut files = Files::new();
    let mut total = 0u64;
    for i in 0..archive.len() {
        let entry = archive.by_index(i)?;
        if entry.is_dir() {
            continue;
        }
        let name = entry.name()?.into_owned();
        check_name(&name)?;
        if files.contains_key(&name) {
            return invalid(format!("duplicate file {name:?}"));
        }
        total = total.saturating_add(entry.size());
        if total > MAX_PACKAGE_BYTES {
            return invalid("package is larger than 64 MiB uncompressed");
        }
        let mut data = Vec::with_capacity(entry.size() as usize);
        entry.take(MAX_PACKAGE_BYTES).read_to_end(&mut data)?;
        files.insert(name, data);
    }
    Ok(files)
}

/// `<hex sha512>  <path>` for every file, sorted by path, one per line with a final newline.
pub fn files_sha512<'a>(files: impl IntoIterator<Item = (&'a str, &'a [u8])>) -> String {
    let mut lines: Vec<(String, String)> = files
        .into_iter()
        .map(|(path, bytes)| (path.to_owned(), hex::encode(Sha512::digest(bytes))))
        .collect();
    lines.sort();
    let mut out = String::new();
    for (path, hash) in lines {
        out.push_str(&hash);
        out.push_str("  ");
        out.push_str(&path);
        out.push('\n');
    }
    out
}

fn write_zip(files: &Files) -> Result<Vec<u8>, PackageError> {
    let mut zip = zip::ZipWriter::new(Cursor::new(Vec::new()));
    let options = SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated);
    for (path, bytes) in files {
        zip.start_file(path, options)?;
        zip.write_all(bytes)?;
    }
    Ok(zip.finish()?.into_inner())
}

/// Zips the plugin in `dir` into an unsigned package. `META-INF/` in `dir` is left out.
///
/// # Errors
/// Fails unless `firka-plugin.toml` parses, names an `entry` the directory holds and the directory
/// can be read.
pub fn pack_dir(dir: &Path) -> Result<Vec<u8>, PackageError> {
    let files = read_dir_files(dir)?;
    let manifest = parse_manifest(&files)?;
    if !files.contains_key(&manifest.plugin.entry) {
        return invalid(format!("entry {:?} is missing", manifest.plugin.entry));
    }
    write_zip(&files)
}

fn parse_manifest(files: &Files) -> Result<Manifest, PackageError> {
    let toml = files
        .get(MANIFEST)
        .ok_or_else(|| PackageError::Invalid(format!("{MANIFEST} is missing")))?;
    Ok(Manifest::parse(std::str::from_utf8(toml).map_err(
        |_| PackageError::Invalid("firka-plugin.toml is not UTF-8".into()),
    )?)?)
}

fn read_dir_files(dir: &Path) -> Result<Files, PackageError> {
    let mut files = Files::new();
    collect_files(dir, dir, &mut files)?;
    Ok(files)
}

fn collect_files(root: &Path, dir: &Path, files: &mut Files) -> Result<(), PackageError> {
    let mut entries = std::fs::read_dir(dir)?.collect::<Result<Vec<_>, _>>()?;
    entries.sort_by_key(|e| e.file_name());
    for entry in entries {
        let path = entry.path();
        if path.is_dir() {
            collect_files(root, &path, files)?;
        } else {
            let name = path
                .strip_prefix(root)
                .map_err(|_| PackageError::Invalid("path escapes the directory".into()))?;
            let name = name.to_string_lossy().replace('\\', "/");
            if is_meta(&name) {
                continue;
            }
            check_name(&name)?;
            files.insert(name, std::fs::read(&path)?);
        }
    }
    Ok(())
}

/// Adds `META-INF/files.sha512`, `signature.bin` and `signer.pem` to an unsigned package.
///
/// # Errors
/// Returns a [`PackageError`] when the zip is not a valid package or the chain does not parse.
pub fn sign(
    unsigned_zip: &[u8],
    key: &SigningKey,
    chain_pem: &str,
) -> Result<Vec<u8>, PackageError> {
    let package = Package::read(unsigned_zip)?;
    if package.paths().any(is_meta) {
        return invalid("package already has a META-INF");
    }
    let mut files = package.content();
    let files_sha512 = files_sha512(package.content_files());
    let signature = key.sign(files_sha512.as_bytes());
    files.insert(FILES_SHA512.into(), files_sha512.into_bytes());
    files.insert(SIGNATURE.into(), signature);
    files.insert(SIGNER.into(), chain_pem.trim_end().to_owned().into_bytes());
    let chain = crate::signature::parse_chain(chain_pem)?;
    if chain.is_empty() {
        return invalid("signer chain has no certificate");
    }
    write_zip(&files)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::signature::{SignatureError, issue_root, issue_signer};

    const TOML: &str = r#"
[plugin]
id = "app.firka.test"
category = "feature"
name = "Test"
version = "1.0.0"
api = "1.0"
min-app = "1.4.0"
abi = "component"
entry = "plugin.wasm"
default-locale = "hu"
"#;

    struct Sealed {
        zip: Vec<u8>,
        anchors: TrustAnchors,
    }

    fn plugin_dir() -> tempfile::TempDir {
        let dir = tempfile::tempdir().expect("dir");
        std::fs::create_dir(dir.path().join("l10n")).expect("l10n");
        std::fs::write(dir.path().join(MANIFEST), TOML).expect("toml");
        std::fs::write(dir.path().join("plugin.wasm"), b"\0asm Plugin").expect("wasm");
        std::fs::write(dir.path().join("l10n/hu.json"), b"{}").expect("l10n");
        std::fs::create_dir(dir.path().join("META-INF")).expect("meta");
        std::fs::write(dir.path().join("META-INF/signature.bin"), b"stale").expect("stale");
        dir
    }

    fn seal(zip: Vec<u8>) -> Sealed {
        let (root_key, root) = issue_root("CN=Test Root", 30).expect("root");
        let (key, signer) =
            issue_signer(&root_key, root.der(), "CN=Test Signer", 30).expect("signer");
        let chain = format!("{}{}", signer.pem(), root.pem());
        Sealed {
            zip: sign(&zip, &key, &chain).expect("sign"),
            anchors: TrustAnchors::from_roots(&[root.der()]),
        }
    }

    fn sealed() -> Sealed {
        let dir = plugin_dir();
        seal(pack_dir(dir.path()).expect("pack"))
    }

    fn now() -> SystemTime {
        SystemTime::now()
    }

    fn replace(zip: &[u8], path: &str, bytes: &[u8]) -> Vec<u8> {
        let package = Package::read(zip).expect("read");
        let mut files: Files = package.files.clone();
        files.insert(path.into(), bytes.to_vec());
        write_zip(&files).expect("zip")
    }

    #[test]
    fn pack_sign_verify_and_extract_round_trip() {
        let sealed = sealed();
        let package = Package::read(&sealed.zip).expect("read");
        package.verify(&sealed.anchors, now()).expect("verified");
        assert_eq!(package.manifest().plugin.id, "app.firka.test");
        assert_eq!(package.file("plugin.wasm"), Some(&b"\0asm Plugin"[..]));
        assert!(package.file("META-INF/signature.bin").is_some());
        let out = tempfile::tempdir().expect("dir");
        package.extract_to(out.path()).expect("extract");
        assert_eq!(
            std::fs::read(out.path().join("l10n/hu.json")).expect("file"),
            b"{}"
        );
    }

    #[test]
    fn stale_meta_inf_in_the_source_dir_is_dropped() {
        let zip = pack_dir(plugin_dir().path()).expect("pack");
        assert!(!Package::read(&zip).expect("read").paths().any(is_meta));
    }

    #[test]
    fn pack_fails_without_a_parsing_manifest_or_entry() {
        let dir = tempfile::tempdir().expect("dir");
        assert!(pack_dir(dir.path()).is_err(), "no manifest");
        std::fs::write(dir.path().join(MANIFEST), TOML).expect("toml");
        assert!(pack_dir(dir.path()).is_err(), "no entry");
    }

    #[test]
    fn tampered_plugin_fails() {
        let sealed = sealed();
        let tampered = replace(&sealed.zip, "plugin.wasm", b"\0asm Plagin");
        assert!(matches!(
            Package::read(&tampered)
                .expect("read")
                .verify(&sealed.anchors, now()),
            Err(PackageError::Invalid(_))
        ));
    }

    #[test]
    fn extra_unlisted_file_fails() {
        let sealed = sealed();
        let extra = replace(&sealed.zip, "extra.txt", b"x");
        assert!(
            Package::read(&extra)
                .expect("read")
                .verify(&sealed.anchors, now())
                .is_err()
        );
    }

    #[test]
    fn unknown_root_fails() {
        let sealed = sealed();
        let other = TrustAnchors::from_roots(&[issue_root("CN=Other", 30).expect("root").1.der()]);
        assert!(matches!(
            Package::read(&sealed.zip)
                .expect("read")
                .verify(&other, now()),
            Err(PackageError::Signature(SignatureError::Cert(_)))
        ));
    }

    #[test]
    fn zip_slip_names_are_rejected() {
        for name in ["../evil", "/abs", "a/../../b", "a\\b", "C:/x", "a//b"] {
            let zip = replace(&sealed().zip, name, b"x");
            assert!(
                matches!(Package::read(&zip), Err(PackageError::Invalid(_))),
                "{name}"
            );
        }
    }

    #[test]
    fn files_sha512_is_sorted_and_newline_terminated() {
        let out = files_sha512([("b.txt", &b"2"[..]), ("a.txt", &b"1"[..])]);
        let mut lines = out.lines();
        let first = lines.next().expect("line").to_owned();
        assert!(first.ends_with("  a.txt"), "{first}");
        assert!(out.ends_with("  b.txt\n"));
    }
}

/// The committed dev keys sign packages that debug builds trust.
#[cfg(all(test, feature = "dev-root"))]
mod dev_root {
    use super::*;

    #[test]
    fn a_dev_signed_package_verifies_against_firka_anchors() {
        let dir = tempfile::tempdir().expect("dir");
        std::fs::write(
            dir.path().join(MANIFEST),
            r#"
[plugin]
id = "app.firka.dev"
category = "feature"
name = "Dev"
version = "0.1.0"
api = "1.0"
min-app = "1.4.0"
abi = "component"
entry = "plugin.wasm"
default-locale = "hu"
"#,
        )
        .expect("toml");
        std::fs::write(dir.path().join("plugin.wasm"), b"\0asm").expect("wasm");
        let key =
            SigningKey::from_pem(include_str!("../testdata/dev/signer.key.pem")).expect("dev key");
        let zip = sign(
            &pack_dir(dir.path()).expect("pack"),
            &key,
            include_str!("../testdata/dev/chain.pem"),
        )
        .expect("sign");
        Package::read(&zip)
            .expect("read")
            .verify(&TrustAnchors::firka(true), SystemTime::now())
            .expect("dev root is trusted");
    }
}
