use crate::bindings::exports::firka::plugin as exports;
use crate::bindings::firka::plugin;

/// Everything a plugin can export. Every method has a default, so a plugin overrides
/// only what it needs. The host calls an export only with its permission.
pub trait Plugin: Default + 'static {
    /// Called once per instance before anything else. An `Err` message is shown to the user.
    fn init(&mut self, ctx: exports::lifecycle::InitContext) -> Result<(), String> {
        let _ = ctx;
        Ok(())
    }

    fn on_app_start(&mut self) {}

    fn on_app_lifecycle(&mut self, state: exports::hooks::AppState) {
        let _ = state;
    }

    fn on_notification_check(&mut self, account_keys: Vec<i64>) -> Result<(), String> {
        let _ = account_keys;
        Ok(())
    }

    fn on_data_synced(&mut self, account_key: i64, kinds: Vec<plugin::types::RecordKind>) {
        let _ = (account_key, kinds);
    }

    fn on_account_added(&mut self, a: plugin::accounts::Account) {
        let _ = a;
    }

    fn on_account_removed(&mut self, account_key: i64) {
        let _ = account_key;
    }

    fn on_setting_changed(&mut self, key: String) {
        let _ = key;
    }

    fn on_permissions_changed(&mut self, granted: Vec<String>) {
        let _ = granted;
    }

    /// Builds the tree for `surface` ("screen:<id>" or "sheet:<id>").
    fn render(&mut self, surface: String) -> plugin::ui_types::UiTree {
        let _ = &self;
        unknown_surface(&surface)
    }

    /// Some re-renders the surface right away.
    fn handle_event(&mut self, e: plugin::ui_types::UiEvent) -> Option<plugin::ui_types::UiTree> {
        let _ = e;
        None
    }

    fn home_cards(&mut self, account_key: i64) -> Vec<plugin::ui_types::HomeCard> {
        let _ = (self, account_key);
        Vec::new()
    }

    fn web_login_start_url(
        &mut self,
        platform: String,
        username: Option<String>,
        institution: Option<String>,
    ) -> Result<String, exports::backend::BackendError> {
        let _ = (platform, username, institution);
        Err(unsupported())
    }

    fn web_login_is_redirect(&mut self, url: String) -> bool {
        let _ = (self, url);
        false
    }

    fn web_login_complete(
        &mut self,
        platform: String,
        redirect_url: String,
    ) -> Result<plugin::types::Session, exports::backend::BackendError> {
        let _ = (platform, redirect_url);
        Err(unsupported())
    }

    fn password_login(
        &mut self,
        platform: String,
        username: String,
        password: String,
    ) -> Result<plugin::types::Session, exports::backend::BackendError> {
        let _ = (platform, username, password);
        Err(unsupported())
    }

    fn refresh_session(
        &mut self,
        s: plugin::types::Session,
    ) -> Result<plugin::types::Session, exports::backend::BackendError> {
        let _ = s;
        Err(unsupported())
    }

    fn fetch_student(
        &mut self,
        s: plugin::types::Session,
    ) -> Result<Vec<plugin::types::StudentRecord>, exports::backend::BackendError> {
        let _ = s;
        Err(unsupported())
    }

    fn fetch_class_groups(
        &mut self,
        s: plugin::types::Session,
    ) -> Result<Vec<plugin::types::ClassGroupRecord>, exports::backend::BackendError> {
        let _ = s;
        Err(unsupported())
    }

    fn fetch_grades(
        &mut self,
        s: plugin::types::Session,
    ) -> Result<Vec<plugin::types::GradeRecord>, exports::backend::BackendError> {
        let _ = s;
        Err(unsupported())
    }

    fn fetch_lessons(
        &mut self,
        s: plugin::types::Session,
        range: plugin::types::TimeRange,
    ) -> Result<Vec<plugin::types::LessonRecord>, exports::backend::BackendError> {
        let _ = (s, range);
        Err(unsupported())
    }

    fn fetch_homework(
        &mut self,
        s: plugin::types::Session,
        range: Option<plugin::types::TimeRange>,
    ) -> Result<Vec<plugin::types::HomeworkRecord>, exports::backend::BackendError> {
        let _ = (s, range);
        Err(unsupported())
    }

    fn fetch_tests(
        &mut self,
        s: plugin::types::Session,
        range: Option<plugin::types::TimeRange>,
    ) -> Result<Vec<plugin::types::TestRecord>, exports::backend::BackendError> {
        let _ = (s, range);
        Err(unsupported())
    }

    fn fetch_omissions(
        &mut self,
        s: plugin::types::Session,
    ) -> Result<Vec<plugin::types::OmissionRecord>, exports::backend::BackendError> {
        let _ = s;
        Err(unsupported())
    }

    fn fetch_notice_board(
        &mut self,
        s: plugin::types::Session,
        range: Option<plugin::types::TimeRange>,
    ) -> Result<Vec<plugin::types::MessageRecord>, exports::backend::BackendError> {
        let _ = (s, range);
        Err(unsupported())
    }

    fn fetch_notes(
        &mut self,
        s: plugin::types::Session,
        range: Option<plugin::types::TimeRange>,
    ) -> Result<Vec<plugin::types::MessageRecord>, exports::backend::BackendError> {
        let _ = (s, range);
        Err(unsupported())
    }

    fn fetch_subjects(
        &mut self,
        s: plugin::types::Session,
    ) -> Result<Vec<plugin::types::SubjectRecord>, exports::backend::BackendError> {
        let _ = s;
        Err(unsupported())
    }

    fn fetch_class_averages(
        &mut self,
        s: plugin::types::Session,
        educational_order_uid: String,
    ) -> Result<Vec<plugin::types::ClassAverageRecord>, exports::backend::BackendError> {
        let _ = (s, educational_order_uid);
        Err(unsupported())
    }

    fn import_legacy(
        &mut self,
        kind: plugin::types::RecordKind,
        json: String,
    ) -> Result<exports::backend::LegacyRecords, exports::backend::BackendError> {
        let _ = (kind, json);
        Err(unsupported())
    }
}

fn unsupported() -> exports::backend::BackendError {
    exports::backend::BackendError::Unsupported
}

fn unknown_surface(surface: &str) -> plugin::ui_types::UiTree {
    use plugin::ui_types::{Node, NodeKind, Text, TextStyle};

    plugin::ui_types::UiTree {
        nodes: vec![Node {
            key: None,
            kind: NodeKind::Text(Text {
                value: format!("unknown surface {surface}"),
                style: TextStyle::P14,
                color: None,
                max_lines: None,
            }),
        }],
        root: 0,
    }
}

thread_local! {
    // One instance per thread and plugin type, so state lives as long as the instance does
    static INSTANCES: std::cell::RefCell<Vec<(std::any::TypeId, Box<dyn std::any::Any>)>> =
        const { std::cell::RefCell::new(Vec::new()) };
}

pub(super) fn with<P: Plugin, R>(f: impl FnOnce(&mut P) -> R) -> R {
    INSTANCES.with(|instances| {
        let mut instances = instances.borrow_mut();
        let id = std::any::TypeId::of::<P>();
        let entry = instances.iter_mut().find(|(i, _)| *i == id);
        let slot = match entry {
            Some((_, boxed)) => boxed.as_mut(),
            None => {
                instances.push((id, Box::new(P::default())));
                let Some((_, boxed)) = instances.last_mut() else {
                    unreachable!("just pushed")
                };
                boxed.as_mut()
            }
        };
        let p = slot
            .downcast_mut::<P>()
            .expect("value stored under P's TypeId is a P");
        f(p)
    })
}

/// Implements every `firka:plugin` export by forwarding to `P: Plugin`.
#[macro_export]
macro_rules! export {
    ($ty:ty) => {
        #[allow(non_camel_case_types)]
        type __FirkaPluginExport = $crate::__PluginExport<$ty>;
        $crate::bindings::export!(__FirkaPluginExport);
    };
}

pub use exports::hooks::AppState;

/// What `firka_plugin::export!` hands to the generated bindings. Not public API.
#[doc(hidden)]
pub struct __PluginExport<P>(std::marker::PhantomData<P>);

mod guest_impls {
    use super::{__PluginExport, Plugin, with};
    use crate::bindings::exports::firka::plugin as exports;
    use crate::bindings::firka::plugin;
    use exports::backend::BackendError;

    macro_rules! forward {
        ($( fn $name:ident($($arg:ident : $ty:ty),*) $( -> $ret:ty )?; )*) => {$(
            fn $name($($arg : $ty),*) $( -> $ret )? {
                with::<P, _>(|p| p.$name($($arg),*))
            }
        )*};
    }

    impl<P: Plugin> exports::lifecycle::Guest for __PluginExport<P> {
        forward!(
            fn init(ctx: exports::lifecycle::InitContext) -> Result<(), String>;
        );
    }

    impl<P: Plugin> exports::hooks::Guest for __PluginExport<P> {
        forward! {
            fn on_app_start();
            fn on_app_lifecycle(state: exports::hooks::AppState);
            fn on_notification_check(account_keys: Vec<i64>) -> Result<(), String>;
            fn on_data_synced(account_key: i64, kinds: Vec<plugin::types::RecordKind>);
            fn on_account_added(a: plugin::accounts::Account);
            fn on_account_removed(account_key: i64);
            fn on_setting_changed(key: String);
            fn on_permissions_changed(granted: Vec<String>);
        }
    }

    impl<P: Plugin> exports::ui::Guest for __PluginExport<P> {
        forward! {
            fn render(surface: String) -> plugin::ui_types::UiTree;
            fn handle_event(e: plugin::ui_types::UiEvent) -> Option<plugin::ui_types::UiTree>;
            fn home_cards(account_key: i64) -> Vec<plugin::ui_types::HomeCard>;
        }
    }

    impl<P: Plugin> exports::backend::Guest for __PluginExport<P> {
        forward! {
            fn web_login_start_url(platform: String, username: Option<String>, institution: Option<String>) -> Result<String, BackendError>;
            fn web_login_is_redirect(url: String) -> bool;
            fn web_login_complete(platform: String, redirect_url: String) -> Result<plugin::types::Session, BackendError>;
            fn password_login(platform: String, username: String, password: String) -> Result<plugin::types::Session, BackendError>;
            fn refresh_session(s: plugin::types::Session) -> Result<plugin::types::Session, BackendError>;
            fn fetch_student(s: plugin::types::Session) -> Result<Vec<plugin::types::StudentRecord>, BackendError>;
            fn fetch_class_groups(s: plugin::types::Session) -> Result<Vec<plugin::types::ClassGroupRecord>, BackendError>;
            fn fetch_grades(s: plugin::types::Session) -> Result<Vec<plugin::types::GradeRecord>, BackendError>;
            fn fetch_lessons(s: plugin::types::Session, range: plugin::types::TimeRange) -> Result<Vec<plugin::types::LessonRecord>, BackendError>;
            fn fetch_homework(s: plugin::types::Session, range: Option<plugin::types::TimeRange>) -> Result<Vec<plugin::types::HomeworkRecord>, BackendError>;
            fn fetch_tests(s: plugin::types::Session, range: Option<plugin::types::TimeRange>) -> Result<Vec<plugin::types::TestRecord>, BackendError>;
            fn fetch_omissions(s: plugin::types::Session) -> Result<Vec<plugin::types::OmissionRecord>, BackendError>;
            fn fetch_notice_board(s: plugin::types::Session, range: Option<plugin::types::TimeRange>) -> Result<Vec<plugin::types::MessageRecord>, BackendError>;
            fn fetch_notes(s: plugin::types::Session, range: Option<plugin::types::TimeRange>) -> Result<Vec<plugin::types::MessageRecord>, BackendError>;
            fn fetch_subjects(s: plugin::types::Session) -> Result<Vec<plugin::types::SubjectRecord>, BackendError>;
            fn fetch_class_averages(s: plugin::types::Session, educational_order_uid: String) -> Result<Vec<plugin::types::ClassAverageRecord>, BackendError>;
            fn import_legacy(kind: plugin::types::RecordKind, json: String) -> Result<exports::backend::LegacyRecords, BackendError>;
        }
    }
}
