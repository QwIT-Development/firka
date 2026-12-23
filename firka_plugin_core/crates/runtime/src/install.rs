//! Turns a downloaded or bundled `.fpk` into an extracted directory the runtime can load.

use std::path::{Path, PathBuf};
use std::time::SystemTime;

use crate::manifest::{HOST_API, Manifest};
use crate::package::Package;
use crate::signature::TrustAnchors;

pub struct Installed {
    pub manifest: Manifest,
    pub dir: PathBuf,
}

/// Verifies `bytes` and extracts it to `<root>/<id>/<version>/`. Nothing is written unless
/// the package is signed, compatible with this app and well formed.
pub fn install(
    bytes: &[u8],
    root: &Path,
    anchors: &TrustAnchors,
    app_version: &semver::Version,
) -> anyhow::Result<Installed> {
    let package = Package::read(bytes)?;
    package.verify(anchors, SystemTime::now())?;
    let manifest = package.manifest().clone();
    let p = &manifest.plugin;
    anyhow::ensure!(
        p.api.runs_on(HOST_API),
        "{} needs plugin api {}, this app has {HOST_API}",
        p.id,
        p.api
    );
    anyhow::ensure!(
        &p.min_app <= app_version,
        "{} needs Firka {}",
        p.id,
        p.min_app
    );

    let dir = root.join(&p.id).join(p.version.to_string());
    let tmp = root.join(&p.id).join(format!(".{}.tmp", p.version));
    if tmp.exists() {
        std::fs::remove_dir_all(&tmp)?;
    }
    std::fs::create_dir_all(&tmp)?;
    package.extract_to(&tmp)?;
    if dir.exists() {
        std::fs::remove_dir_all(&dir)?;
    }
    std::fs::rename(&tmp, &dir)?;
    Ok(Installed { manifest, dir })
}
