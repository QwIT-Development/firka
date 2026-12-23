//! The permission vocabulary from `firka_plugin_api/spec/permissions.md`.

use std::collections::HashSet;
use std::fmt;
use std::str::FromStr;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum RecordKind {
    Student,
    ClassGroups,
    Grades,
    Lessons,
    Homework,
    Tests,
    Omissions,
    Messages,
    Subjects,
    ClassAverages,
}

impl RecordKind {
    pub const ALL: [RecordKind; 10] = [
        RecordKind::Student,
        RecordKind::ClassGroups,
        RecordKind::Grades,
        RecordKind::Lessons,
        RecordKind::Homework,
        RecordKind::Tests,
        RecordKind::Omissions,
        RecordKind::Messages,
        RecordKind::Subjects,
        RecordKind::ClassAverages,
    ];

    pub fn as_str(self) -> &'static str {
        match self {
            RecordKind::Student => "student",
            RecordKind::ClassGroups => "class-groups",
            RecordKind::Grades => "grades",
            RecordKind::Lessons => "lessons",
            RecordKind::Homework => "homework",
            RecordKind::Tests => "tests",
            RecordKind::Omissions => "omissions",
            RecordKind::Messages => "messages",
            RecordKind::Subjects => "subjects",
            RecordKind::ClassAverages => "class-averages",
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Hook {
    AppStart,
    AppLifecycle,
    NotificationCheck,
    DataSynced,
    Account,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum UiPermission {
    Screen,
    HomeCard,
    Sheet,
    Toast,
    Canvas,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub enum Permission {
    BackendProvide,
    NetHttp,
    NotificationsPost,
    AccountsRead,
    Hook(Hook),
    Ui(UiPermission),
    DataRead(RecordKind),
    DataWrite(RecordKind),
    ShareRead { owner: String, collection: String },
    ShareWrite { owner: String, collection: String },
}

impl Permission {
    /// Sensitive optional permissions get their own switch at install, off by default
    pub fn is_sensitive(&self) -> bool {
        matches!(
            self,
            Permission::NetHttp
                | Permission::NotificationsPost
                | Permission::AccountsRead
                | Permission::Hook(Hook::NotificationCheck)
                | Permission::Ui(UiPermission::Screen | UiPermission::Canvas)
                | Permission::DataRead(_)
                | Permission::DataWrite(_)
                | Permission::ShareRead { .. }
                | Permission::ShareWrite { .. }
        )
    }
}

#[derive(Debug, thiserror::Error)]
#[error("unknown permission {0:?}")]
pub struct UnknownPermission(pub String);

impl FromStr for Permission {
    type Err = UnknownPermission;

    fn from_str(s: &str) -> Result<Self, Self::Err> {
        let unknown = || UnknownPermission(s.to_owned());
        let simple = match s {
            "backend.provide" => Some(Permission::BackendProvide),
            "net.http" => Some(Permission::NetHttp),
            "notifications.post" => Some(Permission::NotificationsPost),
            "accounts.read" => Some(Permission::AccountsRead),
            "hook.app-start" => Some(Permission::Hook(Hook::AppStart)),
            "hook.app-lifecycle" => Some(Permission::Hook(Hook::AppLifecycle)),
            "hook.notification-check" => Some(Permission::Hook(Hook::NotificationCheck)),
            "hook.data-synced" => Some(Permission::Hook(Hook::DataSynced)),
            "hook.account" => Some(Permission::Hook(Hook::Account)),
            "ui.screen" => Some(Permission::Ui(UiPermission::Screen)),
            "ui.home-card" => Some(Permission::Ui(UiPermission::HomeCard)),
            "ui.sheet" => Some(Permission::Ui(UiPermission::Sheet)),
            "ui.toast" => Some(Permission::Ui(UiPermission::Toast)),
            "ui.canvas" => Some(Permission::Ui(UiPermission::Canvas)),
            _ => None,
        };
        if let Some(p) = simple {
            return Ok(p);
        }
        let kind_of = |name: &str| RecordKind::ALL.into_iter().find(|k| k.as_str() == name);
        if let Some(kind) = s.strip_prefix("data.read.") {
            return kind_of(kind).map(Permission::DataRead).ok_or_else(unknown);
        }
        if let Some(kind) = s.strip_prefix("data.write.") {
            return kind_of(kind).map(Permission::DataWrite).ok_or_else(unknown);
        }
        let share = |rest: &str| {
            let (owner, collection) = rest.split_once('/')?;
            (!owner.is_empty() && !collection.is_empty())
                .then(|| (owner.to_owned(), collection.to_owned()))
        };
        if let Some(rest) = s.strip_prefix("share.read:") {
            let (owner, collection) = share(rest).ok_or_else(unknown)?;
            return Ok(Permission::ShareRead { owner, collection });
        }
        if let Some(rest) = s.strip_prefix("share.write:") {
            let (owner, collection) = share(rest).ok_or_else(unknown)?;
            return Ok(Permission::ShareWrite { owner, collection });
        }
        Err(unknown())
    }
}

impl fmt::Display for Permission {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Permission::BackendProvide => f.write_str("backend.provide"),
            Permission::NetHttp => f.write_str("net.http"),
            Permission::NotificationsPost => f.write_str("notifications.post"),
            Permission::AccountsRead => f.write_str("accounts.read"),
            Permission::Hook(h) => f.write_str(match h {
                Hook::AppStart => "hook.app-start",
                Hook::AppLifecycle => "hook.app-lifecycle",
                Hook::NotificationCheck => "hook.notification-check",
                Hook::DataSynced => "hook.data-synced",
                Hook::Account => "hook.account",
            }),
            Permission::Ui(u) => f.write_str(match u {
                UiPermission::Screen => "ui.screen",
                UiPermission::HomeCard => "ui.home-card",
                UiPermission::Sheet => "ui.sheet",
                UiPermission::Toast => "ui.toast",
                UiPermission::Canvas => "ui.canvas",
            }),
            Permission::DataRead(k) => write!(f, "data.read.{}", k.as_str()),
            Permission::DataWrite(k) => write!(f, "data.write.{}", k.as_str()),
            Permission::ShareRead { owner, collection } => {
                write!(f, "share.read:{owner}/{collection}")
            }
            Permission::ShareWrite { owner, collection } => {
                write!(f, "share.write:{owner}/{collection}")
            }
        }
    }
}

/// What one plugin may use right now
#[derive(Clone, Debug, Default)]
pub struct GrantSet(HashSet<Permission>);

impl GrantSet {
    pub fn new(granted: impl IntoIterator<Item = Permission>) -> Self {
        Self(granted.into_iter().collect())
    }

    pub fn allows(&self, p: &Permission) -> bool {
        self.0.contains(p)
    }

    pub fn iter(&self) -> impl Iterator<Item = &Permission> {
        self.0.iter()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_spelling_round_trips() {
        let all = [
            "backend.provide",
            "net.http",
            "notifications.post",
            "accounts.read",
            "hook.app-start",
            "hook.app-lifecycle",
            "hook.notification-check",
            "hook.data-synced",
            "hook.account",
            "ui.screen",
            "ui.home-card",
            "ui.sheet",
            "ui.toast",
            "ui.canvas",
            "data.read.class-averages",
            "data.write.grades",
            "share.read:app.firka.x/notes",
            "share.write:app.firka.x/notes",
        ];
        for s in all {
            assert_eq!(s.parse::<Permission>().unwrap().to_string(), s);
        }
    }

    #[test]
    fn rejects_malformed() {
        for s in [
            "data.read.cats",
            "share.read:/notes",
            "share.read:x",
            "net.ftp",
        ] {
            assert!(s.parse::<Permission>().is_err(), "{s}");
        }
    }
}
