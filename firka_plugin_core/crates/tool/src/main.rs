//! `firka-plugin-tool`: packs, signs and verifies `.fpk` plugin packages and the update index.

use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use anyhow::{Context, bail};
use clap::{Args, Parser, Subcommand};
use firka_plugin_runtime::index::{FORMAT, Index, PluginEntry, Release, VersionEntry};
use firka_plugin_runtime::package::{self, Package};
use firka_plugin_runtime::signature::{self, SigningKey, TrustAnchors};

mod dart_types;

#[derive(Parser)]
#[command(name = "firka-plugin-tool", version, about)]
struct Cli {
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Create a root CA and a signer issued by it
    Ca(CaArgs),
    /// Zip a plugin directory into an unsigned .fpk
    Pack(PackArgs),
    /// Add META-INF to an unsigned .fpk
    Sign(SignArgs),
    /// Check a .fpk's files and signature
    Verify(VerifyArgs),
    /// Build and sign the update index
    Index(IndexArgs),
    /// Write the Dart classes for every type of the firka:plugin WIT package
    DartTypes(DartTypesArgs),
}

#[derive(Args)]
struct CaArgs {
    #[command(subcommand)]
    command: CaCommand,
}

#[derive(Subcommand)]
enum CaCommand {
    /// Write root.pem, root.key.pem, signer.pem, signer.key.pem and chain.pem
    Init {
        /// Directory to write to, created if missing; existing files are not overwritten
        #[arg(long)]
        out: PathBuf,
        /// Subject of the root, RFC 4514
        #[arg(long, default_value = "CN=Firka Root CA")]
        subject: String,
        #[arg(long, default_value = "3650")]
        validity_days: u64,
    },
}

#[derive(Args)]
struct PackArgs {
    /// Plugin directory holding firka-plugin.toml
    dir: PathBuf,
    #[arg(short, long)]
    out: PathBuf,
}

#[derive(Args)]
struct SignArgs {
    /// Unsigned .fpk
    input: PathBuf,
    /// Signer private key, PKCS#8 PEM
    #[arg(long)]
    key: PathBuf,
    /// Signer certificate first, then intermediates
    #[arg(long)]
    chain: PathBuf,
    #[arg(short, long)]
    out: PathBuf,
}

#[derive(Args)]
struct VerifyArgs {
    /// Signed .fpk
    file: PathBuf,
    /// Extra trusted root, PEM; repeatable
    #[arg(long)]
    root: Vec<PathBuf>,
    /// Also trust the Firka Dev Root from the repository
    #[arg(long)]
    dev: bool,
}

/// Write the Dart classes for every type of the firka:plugin WIT package
#[derive(Args)]
struct DartTypesArgs {
    /// Directory holding the package's .wit files
    #[arg(long)]
    wit: PathBuf,
    #[arg(long)]
    out: PathBuf,
}

#[derive(Args)]
struct IndexArgs {
    #[command(subcommand)]
    command: IndexCommand,
}

#[derive(Subcommand)]
enum IndexCommand {
    /// Add or replace one plugin version and bump the sequence
    Add {
        #[arg(long)]
        index: PathBuf,
        #[arg(long)]
        fpk: PathBuf,
        #[arg(long)]
        url: String,
        /// Release line: bleeding-edge, beta or stable
        #[arg(long, value_parser = parse_release)]
        release: Release,
    },
    /// Move a published version to a more stable line; does nothing if it is already there
    Promote {
        #[arg(long)]
        index: PathBuf,
        /// The version's url in the index
        #[arg(long)]
        url: String,
        #[arg(long, value_parser = parse_release)]
        release: Release,
    },
    /// Write index.json.sig and index.pem next to the index
    Sign {
        #[arg(long)]
        index: PathBuf,
        #[arg(long)]
        key: PathBuf,
        #[arg(long)]
        chain: PathBuf,
    },
}

fn parse_release(s: &str) -> Result<Release, serde_json::Error> {
    serde_json::from_value(s.into())
}

fn main() -> anyhow::Result<()> {
    match Cli::parse().command {
        Command::Ca(args) => ca_init(args),
        Command::Pack(args) => {
            let zip = package::pack_dir(&args.dir)
                .with_context(|| format!("pack {}", args.dir.display()))?;
            write_new(&args.out, &zip)
        }
        Command::Sign(args) => {
            let unsigned = std::fs::read(&args.input)
                .with_context(|| format!("read {}", args.input.display()))?;
            let key = SigningKey::from_pem(&read_string(&args.key)?)?;
            let chain = read_string(&args.chain)?;
            let signed = package::sign(&unsigned, &key, &chain)?;
            write_new(&args.out, &signed)
        }
        Command::Verify(args) => verify(&args),
        Command::DartTypes(args) => {
            let source = dart_types::generate(&args.wit)
                .with_context(|| format!("read {}", args.wit.display()))?;
            write_new(&args.out, source.as_bytes())
        }
        Command::Index(args) => match args.command {
            IndexCommand::Add {
                index,
                fpk,
                url,
                release,
            } => index_add(&index, &fpk, &url, release),
            IndexCommand::Promote {
                index,
                url,
                release,
            } => index_promote(&index, &url, release),
            IndexCommand::Sign { index, key, chain } => index_sign(&index, &key, &chain),
        },
    }
}

fn write_new(path: &Path, bytes: &[u8]) -> anyhow::Result<()> {
    if let Some(parent) = path.parent().filter(|p| !p.as_os_str().is_empty()) {
        std::fs::create_dir_all(parent).with_context(|| format!("create {}", parent.display()))?;
    }
    std::fs::write(path, bytes).with_context(|| format!("write {}", path.display()))
}

fn read_string(path: &Path) -> anyhow::Result<String> {
    std::fs::read_to_string(path).with_context(|| format!("read {}", path.display()))
}

fn ca_init(args: CaArgs) -> anyhow::Result<()> {
    let CaCommand::Init {
        out,
        subject,
        validity_days,
    } = args.command;
    let names = [
        "root.pem",
        "root.key.pem",
        "signer.pem",
        "signer.key.pem",
        "chain.pem",
    ];
    let existing = names.iter().find(|n| out.join(n).exists());
    if let Some(name) = existing {
        bail!("{} already exists in {}", name, out.display());
    }
    let (root_key, root) = signature::issue_root(&format!("{subject} Root"), validity_days)?;
    let (signer_key, signer) = signature::issue_signer(
        &root_key,
        root.der(),
        &format!("{subject} Signer"),
        validity_days,
    )?;
    std::fs::create_dir_all(&out).with_context(|| format!("create {}", out.display()))?;
    std::fs::write(out.join("root.pem"), format!("{}\n", root.pem()))?;
    std::fs::write(
        out.join("root.key.pem"),
        format!("{}\n", root_key.to_pem()?),
    )?;
    std::fs::write(out.join("signer.pem"), format!("{}\n", signer.pem()))?;
    std::fs::write(
        out.join("signer.key.pem"),
        format!("{}\n", signer_key.to_pem()?),
    )?;
    std::fs::write(out.join("chain.pem"), format!("{}\n", signer.pem()))?;
    Ok(())
}

fn verify(args: &VerifyArgs) -> anyhow::Result<()> {
    let mut anchors = TrustAnchors::firka(false);
    for root in &args.root {
        anchors.add_pem(&read_string(root)?)?;
    }
    if args.dev {
        anchors.add_pem(include_str!("../../runtime/testdata/dev/root.pem"))?;
    }
    let package =
        Package::open(&args.file).with_context(|| format!("read {}", args.file.display()))?;
    package.verify(&anchors, SystemTime::now())?;
    println!(
        "{} {} verified",
        package.manifest().plugin.id,
        package.manifest().plugin.version
    );
    Ok(())
}

fn index_add(index: &Path, fpk: &Path, url: &str, release: Release) -> anyhow::Result<()> {
    let mut doc: Index = match std::fs::read(index) {
        Ok(bytes) => {
            serde_json::from_slice(&bytes).with_context(|| format!("parse {}", index.display()))?
        }
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Index {
            format: FORMAT,
            sequence: 0,
            generated: String::new(),
            plugins: Vec::new(),
        },
        Err(e) => return Err(e).with_context(|| format!("read {}", index.display())),
    };
    let package = Package::open(fpk).with_context(|| format!("read {}", fpk.display()))?;
    let manifest = package.manifest();
    let entry = VersionEntry {
        version: manifest.plugin.version.clone(),
        api: manifest.plugin.api.to_string(),
        min_app: manifest.plugin.min_app.clone(),
        release,
        size: std::fs::metadata(fpk)?.len(),
        sha512: sha512_hex(&std::fs::read(fpk)?),
        url: url.to_owned(),
    };
    let plugin = match doc.plugins.iter_mut().find(|p| p.id == manifest.plugin.id) {
        Some(plugin) => plugin,
        None => {
            doc.plugins.push(PluginEntry {
                id: manifest.plugin.id.clone(),
                category: manifest.plugin.category,
                versions: Vec::new(),
            });
            doc.plugins.last_mut().expect("just pushed")
        }
    };
    match plugin
        .versions
        .iter_mut()
        .find(|v| v.version == entry.version)
    {
        Some(old) => *old = entry,
        None => plugin.versions.push(entry),
    }
    index_save(index, doc)
}

fn index_promote(index: &Path, url: &str, release: Release) -> anyhow::Result<()> {
    let mut doc: Index = serde_json::from_str(&read_string(index)?)
        .with_context(|| format!("parse {}", index.display()))?;
    let Some(entry) = doc
        .plugins
        .iter_mut()
        .flat_map(|p| &mut p.versions)
        .find(|v| v.url == url)
    else {
        bail!("{url} is not in {}", index.display());
    };
    if entry.release >= release {
        return Ok(());
    }
    entry.release = release;
    index_save(index, doc)
}

fn index_save(index: &Path, mut doc: Index) -> anyhow::Result<()> {
    doc.sequence += 1;
    doc.generated = rfc3339_now();
    let json = serde_json::to_string_pretty(&doc)?;
    std::fs::write(index, format!("{json}\n"))?;
    println!("{} sequence {}", index.display(), doc.sequence);
    Ok(())
}

fn index_sign(index: &Path, key: &Path, chain: &Path) -> anyhow::Result<()> {
    let json = std::fs::read(index).with_context(|| format!("read {}", index.display()))?;
    let key = SigningKey::from_pem(&read_string(key)?)?;
    let chain = read_string(chain)?.trim_end().to_owned();
    signature::parse_chain(&chain)?;
    write_new(&index.with_extension("json.sig"), &key.sign(&json))?;
    write_new(&index.with_extension("pem"), chain.as_bytes())?;
    Ok(())
}

fn sha512_hex(bytes: &[u8]) -> String {
    use sha2::Digest;
    hex::encode(sha2::Sha512::digest(bytes))
}

/// `YYYY-MM-DDTHH:MM:SSZ`
fn rfc3339_now() -> String {
    let secs = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or(Duration::ZERO)
        .as_secs();
    let days = i64::try_from(secs / 86_400).unwrap_or(i64::MAX);
    // Howard Hinnant's civil_from_days.
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z.rem_euclid(146_097);
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = if m <= 2 { y + 1 } else { y };
    format!(
        "{y:04}-{m:02}-{d:02}T{:02}:{:02}:{:02}Z",
        secs / 3600 % 24,
        secs / 60 % 60,
        secs % 60
    )
}
