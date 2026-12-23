//! `i18n` import.

/// The app's locale, like "hu".
pub fn locale() -> String {
    crate::bindings::firka::plugin::i18n::locale()
}

/// `key` from the plugin's `l10n/<lang>.json`, `{name}` placeholders filled from `args`.
pub fn text(key: &str, args: &[(&str, &str)]) -> String {
    crate::bindings::firka::plugin::i18n::text(
        key,
        args.iter()
            .map(|&(k, v)| (k.to_owned(), v.to_owned()))
            .collect::<Vec<_>>()
            .as_slice(),
    )
}
