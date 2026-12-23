//! `firka-plugin.toml`, as described in `firka_plugin_api/spec/manifest.md`.

use std::collections::HashSet;
use std::fmt;
use std::str::FromStr;

use semver::Version;
use serde::{Deserialize, Deserializer, Serialize};

use crate::grants::{Permission, UiPermission};

/// The `firka:plugin` version this runtime implements
pub const HOST_API: ApiVersion = ApiVersion { major: 1, minor: 0 };

const MAX_MEMORY_MB: u32 = 256;
const DEFAULT_MEMORY_MB: u32 = 64;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct ApiVersion {
    pub major: u32,
    pub minor: u32,
}

impl ApiVersion {
    pub fn runs_on(self, host: ApiVersion) -> bool {
        self.major == host.major && self.minor <= host.minor
    }
}

impl FromStr for ApiVersion {
    type Err = ManifestError;

    fn from_str(s: &str) -> Result<Self, Self::Err> {
        let bad = || ManifestError::Invalid(format!("api {s:?} is not <major>.<minor>"));
        let (major, minor) = s.split_once('.').ok_or_else(bad)?;
        Ok(Self {
            major: major.parse().map_err(|_| bad())?,
            minor: minor.parse().map_err(|_| bad())?,
        })
    }
}

impl fmt::Display for ApiVersion {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}.{}", self.major, self.minor)
    }
}

impl<'de> Deserialize<'de> for ApiVersion {
    fn deserialize<D: Deserializer<'de>>(d: D) -> Result<Self, D::Error> {
        String::deserialize(d)?
            .parse()
            .map_err(serde::de::Error::custom)
    }
}

#[derive(Debug, thiserror::Error)]
pub enum ManifestError {
    #[error("firka-plugin.toml: {0}")]
    Parse(#[from] toml::de::Error),
    #[error("firka-plugin.toml: {0}")]
    Invalid(String),
}

fn invalid<T>(msg: impl Into<String>) -> Result<T, ManifestError> {
    Err(ManifestError::Invalid(msg.into()))
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Manifest {
    pub plugin: PluginSection,
    #[serde(default)]
    pub permissions: PermissionsSection,
    pub net: Option<NetSection>,
    pub backend: Option<BackendSection>,
    #[serde(default)]
    pub platforms: Vec<PlatformDecl>,
    #[serde(default)]
    pub settings: Vec<SettingDecl>,
    #[serde(default)]
    pub screens: Vec<ScreenDecl>,
    #[serde(default)]
    pub collections: Vec<CollectionDecl>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields, rename_all = "kebab-case")]
pub struct PluginSection {
    pub id: String,
    pub name: String,
    pub description: Option<String>,
    pub version: Version,
    pub api: ApiVersion,
    pub min_app: Version,
    pub category: Category,
    pub abi: Abi,
    pub entry: String,
    pub icon: Option<String>,
    pub default_locale: String,
    pub memory_mb: Option<u32>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize, Serialize)]
#[serde(rename_all = "kebab-case")]
pub enum Category {
    /// School systems Firka logs in to
    Platform,
    Feature,
    Integration,
    Appearance,
    Tool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum Abi {
    Component,
    DartBridge,
}

#[derive(Clone, Debug, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PermissionsSection {
    #[serde(default)]
    pub required: Vec<String>,
    #[serde(default)]
    pub optional: Vec<String>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct NetSection {
    pub hosts: Vec<String>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields, rename_all = "kebab-case")]
pub struct BackendSection {
    pub id: String,
    pub display_name: String,
    pub lesson_chunk_days: u32,
    pub login: Vec<LoginKind>,
    #[serde(default)]
    pub legacy_cache_salt: bool,
}

/// In platform plugins: a platform with its display name and optional sub-platforms. In
/// other plugins: `<platform>` or `<platform>/<sub>` it works with, id only. See
/// spec/manifest.md.
#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PlatformDecl {
    pub id: String,
    pub name: Option<String>,
    pub icon: Option<String>,
    #[serde(default)]
    pub subs: Vec<SubPlatformDecl>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SubPlatformDecl {
    pub id: String,
    pub name: String,
}

impl PlatformDecl {
    /// The ids an account can be on: `<id>/<sub>` for each sub-platform, or `<id>`
    pub fn leaves(&self) -> impl Iterator<Item = String> + '_ {
        let own = self.subs.is_empty().then(|| self.id.clone());
        own.into_iter()
            .chain(self.subs.iter().map(|s| format!("{}/{}", self.id, s.id)))
    }
    /// Whether an account on `platform` is covered: equal ids, or this entry names the
    /// platform without a sub-platform
    pub fn covers(&self, platform: &str) -> bool {
        self.id == platform
            || (!self.id.contains('/')
                && platform
                    .strip_prefix(self.id.as_str())
                    .is_some_and(|rest| rest.starts_with('/')))
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum LoginKind {
    Web,
    Password,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum SettingType {
    Bool,
    Int,
    Double,
    Enum,
    String,
    Color,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct EnumOption {
    pub value: String,
    pub label: String,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SettingDecl {
    pub key: String,
    #[serde(rename = "type")]
    pub kind: SettingType,
    pub default: toml::Value,
    pub label: String,
    pub subtitle: Option<String>,
    pub group: Option<String>,
    pub min: Option<f64>,
    pub max: Option<f64>,
    pub step: Option<f64>,
    pub options: Option<Vec<EnumOption>>,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ScreenDecl {
    pub id: String,
    pub title: String,
    pub icon: String,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum FieldType {
    String,
    Int,
    Double,
    Bool,
    Timestamp,
    Bytes,
    Json,
    Ref,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FieldDecl {
    pub name: String,
    #[serde(rename = "type")]
    pub kind: FieldType,
    #[serde(default)]
    pub optional: bool,
    #[serde(default)]
    pub indexed: bool,
    pub to: Option<String>,
}

#[derive(Clone, Copy, Debug, Default, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Share {
    #[serde(default)]
    pub read: bool,
    #[serde(default)]
    pub write: bool,
}

#[derive(Clone, Debug, Deserialize)]
#[serde(deny_unknown_fields, rename_all = "kebab-case")]
pub struct CollectionDecl {
    pub name: String,
    pub version: u32,
    #[serde(default)]
    pub per_account: bool,
    #[serde(default)]
    pub reset: bool,
    pub fields: Vec<FieldDecl>,
    #[serde(default)]
    pub share: Share,
}

impl Manifest {
    pub fn parse(text: &str) -> Result<Self, ManifestError> {
        let m: Manifest = toml::from_str(text)?;
        m.validate()?;
        Ok(m)
    }

    pub fn memory_mb(&self) -> u32 {
        self.plugin.memory_mb.unwrap_or(DEFAULT_MEMORY_MB)
    }

    pub fn required(&self) -> impl Iterator<Item = Permission> + '_ {
        self.permissions
            .required
            .iter()
            .filter_map(|p| p.parse().ok())
    }

    pub fn optional(&self) -> impl Iterator<Item = Permission> + '_ {
        self.permissions
            .optional
            .iter()
            .filter_map(|p| p.parse().ok())
    }

    pub fn requests(&self, p: &Permission) -> bool {
        self.required().chain(self.optional()).any(|r| &r == p)
    }

    pub fn setting(&self, key: &str) -> Option<&SettingDecl> {
        self.settings.iter().find(|s| s.key == key)
    }

    /// Whether this platform plugin logs in to exactly `platform`, a leaf id
    pub fn provides(&self, platform: &str) -> bool {
        self.plugin.category == Category::Platform
            && self
                .platforms
                .iter()
                .any(|p| p.leaves().any(|leaf| leaf == platform))
    }

    /// Whether the plugin works for an account on `platform`; no list means every platform
    pub fn supports(&self, platform: &str) -> bool {
        self.platforms.is_empty() || self.platforms.iter().any(|p| p.covers(platform))
    }

    pub fn collection(&self, name: &str) -> Option<&CollectionDecl> {
        self.collections.iter().find(|c| c.name == name)
    }

    fn validate(&self) -> Result<(), ManifestError> {
        let p = &self.plugin;
        if !is_plugin_id(&p.id) {
            return invalid(format!("plugin id {:?} is not reverse-DNS lowercase", p.id));
        }
        if p.entry.is_empty() || p.entry.starts_with("META-INF/") {
            return invalid("entry must name a file outside META-INF/");
        }
        if p.memory_mb.is_some_and(|mb| mb == 0 || mb > MAX_MEMORY_MB) {
            return invalid(format!("memory-mb must be 1..={MAX_MEMORY_MB}"));
        }

        let mut seen = HashSet::new();
        for raw in self
            .permissions
            .required
            .iter()
            .chain(&self.permissions.optional)
        {
            if let Err(e) = raw.parse::<Permission>() {
                return invalid(e.to_string());
            }
            if !seen.insert(raw) {
                return invalid(format!("permission {raw} is listed twice"));
            }
        }

        let paired = |perm: Permission, has_section: bool, section: &str| match (
            self.requests(&perm),
            has_section,
        ) {
            (true, false) => invalid(format!("{perm} needs {section}")),
            (false, true) => invalid(format!("{section} needs the {perm} permission")),
            _ => Ok(()),
        };
        if (p.category == Category::Platform) != self.requests(&Permission::BackendProvide) {
            return invalid("platform plugins, and only they, must request backend.provide");
        }
        paired(Permission::NetHttp, self.net.is_some(), "[net]")?;
        paired(
            Permission::BackendProvide,
            self.backend.is_some(),
            "[backend]",
        )?;
        paired(
            Permission::Ui(UiPermission::Screen),
            !self.screens.is_empty(),
            "[[screens]]",
        )?;

        if let Some(net) = &self.net {
            if net.hosts.is_empty() {
                return invalid("[net] hosts is empty");
            }
            if let Some(h) = net.hosts.iter().find(|h| !is_host_pattern(h)) {
                return invalid(format!("[net] host {h:?} is not a host name or *.suffix"));
            }
        }
        if let Some(b) = &self.backend
            && (b.id.is_empty() || b.login.is_empty() || b.lesson_chunk_days == 0)
        {
            return invalid("[backend] needs an id, a login kind and lesson-chunk-days > 0");
        }

        let platform_plugin = p.category == Category::Platform;
        if platform_plugin && self.platforms.is_empty() {
            return invalid("platform plugins must list their [[platforms]]");
        }
        let mut platform_ids = HashSet::new();
        for pl in &self.platforms {
            if !is_platform_id(&pl.id) || !platform_ids.insert(pl.id.as_str()) {
                return invalid(format!("platform {:?} is malformed or repeated", pl.id));
            }
            let described = pl.name.is_some() || pl.icon.is_some() || !pl.subs.is_empty();
            if platform_plugin && (pl.name.is_none() || pl.id.contains('/')) {
                return invalid(format!(
                    "platform {:?} needs a name and lists sub-platforms under subs",
                    pl.id
                ));
            }
            if !platform_plugin && described {
                return invalid(format!(
                    "platform {:?}: name, icon and subs are only for platform plugins",
                    pl.id
                ));
            }
            let mut subs = HashSet::new();
            for sub in &pl.subs {
                if !is_platform_id(&format!("{}/{}", pl.id, sub.id)) || !subs.insert(&sub.id) {
                    return invalid(format!(
                        "sub-platform {}/{} is malformed or repeated",
                        pl.id, sub.id
                    ));
                }
            }
        }

        let mut keys = HashSet::new();
        for s in &self.settings {
            if !is_key(&s.key) || !keys.insert(s.key.as_str()) {
                return invalid(format!("setting key {:?} is malformed or repeated", s.key));
            }
            validate_setting(s)?;
        }

        let mut ids = HashSet::new();
        if let Some(s) = self
            .screens
            .iter()
            .find(|s| !is_key(&s.id) || !ids.insert(&s.id))
        {
            return invalid(format!("screen id {:?} is malformed or repeated", s.id));
        }

        let mut names = HashSet::new();
        for c in &self.collections {
            if !is_key(&c.name) || !names.insert(c.name.as_str()) {
                return invalid(format!("collection {:?} is malformed or repeated", c.name));
            }
            let mut fields = HashSet::new();
            for f in &c.fields {
                if !is_key(&f.name) || !fields.insert(f.name.as_str()) {
                    return invalid(format!("{}.{} is malformed or repeated", c.name, f.name));
                }
                match (f.kind, &f.to) {
                    (FieldType::Ref, Some(to)) if self.collection(to).is_some() => {}
                    (FieldType::Ref, _) => {
                        return invalid(format!(
                            "{}.{} needs `to` naming a collection",
                            c.name, f.name
                        ));
                    }
                    (_, Some(_)) => {
                        return invalid(format!("{}.{}: `to` is only for ref", c.name, f.name));
                    }
                    (_, None) => {}
                }
            }
        }
        Ok(())
    }
}

fn validate_setting(s: &SettingDecl) -> Result<(), ManifestError> {
    use toml::Value;

    let numeric_only = s.min.is_some() || s.max.is_some() || s.step.is_some();
    let in_range = |v: f64| s.min.is_none_or(|min| v >= min) && s.max.is_none_or(|max| v <= max);
    let ok = match (s.kind, &s.default) {
        (SettingType::Bool, Value::Boolean(_)) => !numeric_only && s.options.is_none(),
        (SettingType::Int, Value::Integer(v)) => s.options.is_none() && in_range(*v as f64),
        (SettingType::Double, Value::Float(v)) => s.options.is_none() && in_range(*v),
        (SettingType::Double, Value::Integer(v)) => s.options.is_none() && in_range(*v as f64),
        (SettingType::String, Value::String(_)) => !numeric_only && s.options.is_none(),
        (SettingType::Color, Value::String(v)) => {
            !numeric_only && s.options.is_none() && is_argb(v)
        }
        (SettingType::Enum, Value::String(v)) => {
            !numeric_only
                && s.options
                    .as_ref()
                    .is_some_and(|o| !o.is_empty() && o.iter().any(|o| &o.value == v))
        }
        _ => false,
    };
    if ok {
        Ok(())
    } else {
        invalid(format!(
            "setting {:?}: default, range or options do not fit type {:?}",
            s.key, s.kind
        ))
    }
}

pub fn is_plugin_id(id: &str) -> bool {
    let parts: Vec<_> = id.split('.').collect();
    parts.len() >= 3
        && parts.iter().all(|p| {
            p.starts_with(|c: char| c.is_ascii_lowercase())
                && p.chars()
                    .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_')
        })
}

/// `<platform>[/<sub>]`, sub-platforms like university names keep their case
fn is_platform_id(id: &str) -> bool {
    let (platform, sub) = match id.split_once('/') {
        Some((p, s)) => (p, Some(s)),
        None => (id, None),
    };
    is_key(platform)
        && sub.is_none_or(|s| {
            (1..=64).contains(&s.len())
                && s.starts_with(|c: char| c.is_ascii_alphanumeric())
                && s.chars()
                    .all(|c| c.is_ascii_alphanumeric() || "_.-".contains(c))
        })
}

/// `^[a-z][a-z0-9_]{0,63}$`
fn is_key(s: &str) -> bool {
    (1..=64).contains(&s.len())
        && s.starts_with(|c: char| c.is_ascii_lowercase())
        && s.chars()
            .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_')
}

fn is_host_pattern(h: &str) -> bool {
    let host = h.strip_prefix("*.").unwrap_or(h);
    !host.is_empty()
        && host
            .split('.')
            .all(|l| !l.is_empty() && l.chars().all(|c| c.is_ascii_alphanumeric() || c == '-'))
}

fn is_argb(s: &str) -> bool {
    s.len() == 9 && s.starts_with('#') && s[1..].chars().all(|c| c.is_ascii_hexdigit())
}

/// Whether `host` is allowed by a `[net] hosts` entry
pub fn host_matches(pattern: &str, host: &str) -> bool {
    match pattern.strip_prefix("*.") {
        Some(suffix) => host
            .strip_suffix(suffix)
            .is_some_and(|rest| rest.ends_with('.') && rest.len() > 1),
        None => pattern.eq_ignore_ascii_case(host),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const FULL: &str = r##"
[plugin]
id = "app.firka.sample"
name = "@plugin.name"
version = "1.2.3"
api = "1.0"
min-app = "1.4.0"
category = "feature"
abi = "component"
entry = "plugin.wasm"
default-locale = "hu"

[permissions]
required = ["net.http", "ui.screen"]
optional = ["share.read:app.firka.other/notes"]

[net]
hosts = ["*.e-kreta.hu"]

[[settings]]
key = "mode"
type = "enum"
default = "a"
label = "@mode"
options = [{ value = "a", label = "@a" }, { value = "b", label = "@b" }]

[[settings]]
key = "tint"
type = "color"
default = "#FF112233"
label = "@tint"

[[screens]]
id = "main"
title = "@main"
icon = "majesticons:home"

[[collections]]
name = "notes"
version = 1
per-account = true
fields = [
  { name = "title", type = "string" },
  { name = "parent", type = "ref", to = "notes", optional = true },
]
share = { read = true }
"##;

    #[test]
    fn parses_a_full_manifest() {
        let m = Manifest::parse(FULL).unwrap();
        assert_eq!(m.plugin.version, Version::new(1, 2, 3));
        assert!(m.plugin.api.runs_on(HOST_API));
        assert_eq!(m.memory_mb(), 64);
        assert!(m.collection("notes").unwrap().share.read);
    }

    #[test]
    fn rejects_section_without_permission() {
        let text = FULL.replace(
            r#"required = ["net.http", "ui.screen"]"#,
            r#"required = ["ui.screen"]"#,
        );
        assert!(
            Manifest::parse(&text)
                .unwrap_err()
                .to_string()
                .contains("[net]")
        );
    }

    #[test]
    fn rejects_unknown_keys_and_bad_defaults() {
        let unknown = FULL.replace("abi = \"component\"", "abi = \"component\"\nfoo = 1");
        assert!(Manifest::parse(&unknown).is_err());
        let bad_enum = FULL.replace("default = \"a\"", "default = \"c\"");
        assert!(Manifest::parse(&bad_enum).is_err());
    }

    #[test]
    fn backend_belongs_to_platform_plugins() {
        let platform = FULL.replace("category = \"feature\"", "category = \"platform\"");
        assert!(Manifest::parse(&platform).is_err());
        let with_backend = platform
            .replace(r#"required = ["net.http", "ui.screen"]"#, r#"required = ["net.http", "ui.screen", "backend.provide"]"#)
            .replace("[net]", "[backend]\nid = \"x\"\ndisplay-name = \"X\"\nlesson-chunk-days = 14\nlogin = [\"web\"]\n\n[[platforms]]\nid = \"x\"\nname = \"X\"\n\n[net]");
        assert_eq!(
            Manifest::parse(&with_backend).unwrap().plugin.category,
            Category::Platform
        );
        let feature_backend =
            with_backend.replace("category = \"platform\"", "category = \"feature\"");
        assert!(Manifest::parse(&feature_backend).is_err());
    }

    #[test]
    fn platforms() {
        let with = |category: &str, platforms: &str| {
            let text = FULL.replace(
                "category = \"feature\"",
                &format!("category = \"{category}\""),
            );
            let text = if category == "platform" {
                text.replace(r#"required = ["net.http", "ui.screen"]"#, r#"required = ["net.http", "ui.screen", "backend.provide"]"#)
                    .replace("[net]", "[backend]\nid = \"neptun\"\ndisplay-name = \"Neptun\"\nlesson-chunk-days = 7\nlogin = [\"web\"]\n\n[net]")
            } else {
                text
            };
            Manifest::parse(&format!("{text}\n{platforms}"))
        };
        let neptun = r#"[[platforms]]
id = "neptun"
name = "@platforms.neptun"
subs = [{ id = "BME", name = "@platforms.bme" }, { id = "ELTE", name = "ELTE" }]

[[platforms]]
id = "kreta_teacher"
name = "@platforms.kreta_teacher""#;
        let m = with("platform", neptun).unwrap();
        assert!(m.provides("neptun/ELTE") && m.provides("kreta_teacher"));
        assert!(!m.provides("neptun"), "a platform with subs is not a leaf");
        assert!(!m.provides("neptun/SZTE"));
        assert!(
            with("platform", "").is_err(),
            "platform plugins list platforms"
        );
        assert!(
            with("platform", "[[platforms]]\nid = \"neptun\"").is_err(),
            "names are required"
        );
        assert!(
            with(
                "platform",
                "[[platforms]]\nid = \"neptun/ELTE\"\nname = \"x\""
            )
            .is_err(),
            "sub-platforms go under subs"
        );
        assert!(with("platform", "[[platforms]]\nid = \"Neptun\"\nname = \"x\"").is_err());
        assert!(
            with(
                "platform",
                "[[platforms]]\nid = \"neptun\"\nname = \"x\"\nsubs = [{ id = \"../x\", name = \"x\" }]"
            )
            .is_err()
        );

        let feature = with("feature", "[[platforms]]\nid = \"neptun\"").unwrap();
        assert!(
            feature.supports("neptun/ELTE")
                && feature.supports("neptun")
                && !feature.supports("neptunx/A")
        );
        assert!(!feature.supports("kreta_student"));
        assert!(
            with("feature", "").unwrap().supports("kreta_student"),
            "no list means every platform"
        );
        assert!(
            with(
                "feature",
                "[[platforms]]\nid = \"kreta_student\"\nname = \"x\""
            )
            .is_err()
        );
    }

    #[test]
    fn host_patterns() {
        assert!(host_matches("*.e-kreta.hu", "idp.e-kreta.hu"));
        assert!(!host_matches("*.e-kreta.hu", "e-kreta.hu"));
        assert!(!host_matches("*.e-kreta.hu", "evil-e-kreta.hu"));
        assert!(host_matches("idp.e-kreta.hu", "IDP.e-kreta.hu"));
    }

    #[test]
    fn api_compatibility() {
        let v = |s: &str| s.parse::<ApiVersion>().unwrap();
        assert!(v("1.0").runs_on(v("1.2")));
        assert!(!v("1.3").runs_on(v("1.2")));
        assert!(!v("2.0").runs_on(v("1.9")));
    }
}
