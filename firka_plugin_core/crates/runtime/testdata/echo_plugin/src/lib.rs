//! Runtime test plugin; the behaviour here is what the runtime tests assert on.

use firka_plugin::bindings::firka::plugin::ui_types::{HomeCard, UiEvent, UiTree};
use firka_plugin::bindings::firka::plugin::types::Value;
use firka_plugin::{export, storage::field, storage::Collection, storage::Op, AppState, Plugin};

#[derive(Default)]
struct Echo;

fn main_tree() -> UiTree {
    let count = firka_plugin::settings::get_int("count").unwrap_or(-1);
    let mut t = firka_plugin::ui::TreeBuilder::new();
    let text = t.text(format!("count={count}"));
    t.keyed("count");
    let button = t.button("+", "inc");
    let root = t.column([text, button]);
    t.build(root)
}

fn empty_tree() -> UiTree {
    firka_plugin::ui::TreeBuilder::new().build(0)
}

impl Plugin for Echo {
    fn render(&mut self, surface: String) -> UiTree {
        match surface.as_str() {
            "screen:main" => main_tree(),
            // Spins until the host's deadline trap
            "screen:loop" => loop {},
            _ => empty_tree(),
        }
    }

    fn handle_event(&mut self, e: UiEvent) -> Option<UiTree> {
        (e.handler == "inc").then(|| {
            let count = firka_plugin::settings::get_int("count").unwrap_or(0);
            let _ = firka_plugin::settings::set("count", Value::Int(count + 1));
            main_tree()
        })
    }

    fn on_app_start(&mut self) {
        let result = match firka_plugin::http::get("https://example.com/") {
            Ok(r) => format!("ok:{}", r.status),
            Err(e) => format!("err:{e:?}"),
        };
        let _ = firka_plugin::settings::set("last_http", Value::Str(result));
    }

    fn on_app_lifecycle(&mut self, state: AppState) {
        if state != AppState::Resumed {
            return;
        }
        let items = Collection::new("items");
        let outcome = storage_roundtrip(&items);
        let _ = firka_plugin::settings::set("storage_ok", Value::Str(outcome));
        let bad = match firka_plugin::settings::set("count", Value::Str("x".into())) {
            Err(e) => format!("{e:?}"),
            Ok(()) => "no error".to_owned(),
        };
        let _ = firka_plugin::settings::set("bad_set", Value::Str(bad));
    }

    fn home_cards(&mut self, _account_key: i64) -> Vec<HomeCard> {
        let mut t = firka_plugin::ui::TreeBuilder::new();
        let root = t.text("card");
        vec![HomeCard { id: "c1".to_owned(), at: 0, tree: t.build(root) }]
    }
}

fn storage_roundtrip(items: &Collection) -> String {
    let run = || {
        items.put(
            "a",
            vec![("title".into(), Value::Str("hello".into())), ("n".into(), Value::Int(1))],
        )?;
        let rows = items.find(items.query().r#where("n", Op::Eq, Value::Int(1)))?;
        let title = match rows.first().map(|(_, row)| row).and_then(|row| field(row, "title")) {
            Some(Value::Str(s)) => s.clone(),
            _ => return Err(firka_plugin::permissions::HostError::NotFound("title".into())),
        };
        Ok::<_, firka_plugin::permissions::HostError>(format!("{}:{title}", rows.len()))
    };
    run().unwrap_or_else(|e| format!("err:{e:?}"))
}

export!(Echo);
