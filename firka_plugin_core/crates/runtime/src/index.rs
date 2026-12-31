//! The signed update index, as described in `firka_plugin_api/spec/index.md`.

use std::time::SystemTime;

use semver::Version;
use serde::{Deserialize, Serialize};

use crate::manifest::Category;
use crate::signature::{SignatureError, TrustAnchors, verify};

/// The only index format this runtime reads
pub const FORMAT: u64 = 1;

/// `index.json`
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Index {
    pub format: u64,
    pub sequence: u64,
    /// RFC 3339
    pub generated: String,
    pub plugins: Vec<PluginEntry>,
}

/// The versions published for one plugin
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PluginEntry {
    pub id: String,
    pub category: Category,
    pub versions: Vec<VersionEntry>,
}

/// The release line a version is published on, least stable first
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, PartialOrd, Ord, Serialize, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum Release {
    #[default]
    BleedingEdge,
    Beta,
    Stable,
}

/// One published `.fpk`
#[derive(Clone, Debug, Serialize, Deserialize)]
#[serde(deny_unknown_fields, rename_all = "kebab-case")]
pub struct VersionEntry {
    pub version: Version,
    pub api: String,
    pub min_app: Version,
    /// Entries from before release lines were all published from dev
    #[serde(default)]
    pub release: Release,
    pub size: u64,
    /// hex
    pub sha512: String,
    pub url: String,
}

#[derive(Debug, thiserror::Error)]
pub enum IndexError {
    #[error(transparent)]
    Json(#[from] serde_json::Error),
    #[error(transparent)]
    Signature(#[from] SignatureError),
    #[error("index: {0}")]
    Invalid(String),
}

/// Parses `index.json`, checks its signature and chain like a package's, and rejects a `sequence`
/// below `min_sequence` (the highest one the app has seen) and any other `format`.
///
/// # Errors
/// Returns an [`IndexError`] for malformed JSON, an unknown format, a rollback or a bad signature.
pub fn verify_index(
    json: &[u8],
    sig: &[u8],
    chain_pem: &str,
    anchors: &TrustAnchors,
    now: SystemTime,
    min_sequence: u64,
) -> Result<Index, IndexError> {
    let index: Index = serde_json::from_slice(json)?;
    if index.format != FORMAT {
        return Err(IndexError::Invalid(format!(
            "unknown format {}",
            index.format
        )));
    }
    if index.sequence < min_sequence {
        return Err(IndexError::Invalid(format!(
            "sequence {} is below the seen {}",
            index.sequence, min_sequence
        )));
    }
    verify(json, sig, chain_pem, anchors, now)?;
    Ok(index)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::signature::{issue_root, issue_signer};

    fn signed(index: &Index) -> (Vec<u8>, Vec<u8>, String, TrustAnchors) {
        let (root_key, root) = issue_root("CN=Index Root", 30).expect("root");
        let (key, signer) =
            issue_signer(&root_key, root.der(), "CN=Index Signer", 30).expect("signer");
        let json = serde_json::to_vec(index).expect("json");
        let sig = key.sign(&json);
        (
            json,
            sig,
            format!("{}{}", signer.pem(), root.pem()),
            TrustAnchors::from_roots(&[root.der()]),
        )
    }

    fn entry(sequence: u64) -> Index {
        Index {
            format: FORMAT,
            sequence,
            generated: "2027-01-02T10:00:00Z".into(),
            plugins: vec![PluginEntry {
                id: "app.firka.kreta_student".into(),
                category: Category::Platform,
                versions: vec![VersionEntry {
                    version: "1.0.1".parse().expect("semver"),
                    api: "1.0".into(),
                    min_app: "1.4.0".parse().expect("semver"),
                    release: Release::Stable,
                    size: 812_345,
                    sha512: "ab".into(),
                    url: "https://git.firka.app/x.fpk".into(),
                }],
            }],
        }
    }

    #[test]
    fn a_current_index_verifies_and_parses() {
        let (json, sig, chain, anchors) = signed(&entry(42));
        let index =
            verify_index(&json, &sig, &chain, &anchors, SystemTime::now(), 42).expect("verified");
        assert_eq!(index.plugins[0].versions[0].version.to_string(), "1.0.1");
    }

    #[test]
    fn a_version_without_a_release_is_bleeding_edge() {
        let version: VersionEntry = serde_json::from_str(
            r#"{"version":"1.0.0","api":"1.0","min-app":"1.3.2","size":1,"sha512":"ab","url":"x"}"#,
        )
        .expect("parsed");
        assert_eq!(version.release, Release::BleedingEdge);
    }

    #[test]
    fn a_lower_sequence_is_a_rollback() {
        let (json, sig, chain, anchors) = signed(&entry(41));
        assert!(verify_index(&json, &sig, &chain, &anchors, SystemTime::now(), 42).is_err());
    }

    #[test]
    fn unknown_format_and_tampering_are_rejected() {
        let (mut json, sig, chain, anchors) = signed(&entry(42));
        json[0] = b' ';
        assert!(
            verify_index(&json, &sig, &chain, &anchors, SystemTime::now(), 0).is_err(),
            "tampered"
        );
        json = br#"{"format":2,"sequence":43,"generated":"x","plugins":[]}"#.to_vec();
        assert!(
            verify_index(&json, &sig, &chain, &anchors, SystemTime::now(), 0).is_err(),
            "format 2"
        );
    }
}
