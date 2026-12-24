//! The JSON of every WIT type the host sends to Dart, as serde writes it, against the
//! fixture the Dart side parses. `UPDATE_FIXTURES=1` rewrites the fixture.

use firka_plugin_runtime::bindings::exports::firka::plugin::backend::{
    BackendError, LegacyRecords,
};
use firka_plugin_runtime::bindings::exports::firka::plugin::hooks::AppState;
use firka_plugin_runtime::bindings::exports::firka::plugin::lifecycle::InitContext;
use firka_plugin_runtime::bindings::firka::plugin::accounts::Account;
use firka_plugin_runtime::bindings::firka::plugin::http::{Request, Response};
use firka_plugin_runtime::bindings::firka::plugin::log::Level;
use firka_plugin_runtime::bindings::firka::plugin::notifications::Notification;
use firka_plugin_runtime::bindings::firka::plugin::storage::{Condition, Op, Query};
use firka_plugin_runtime::bindings::firka::plugin::types::GradeValueKind;
use firka_plugin_runtime::bindings::firka::plugin::types::*;
use firka_plugin_runtime::bindings::firka::plugin::ui_types::*;
use firka_plugin_runtime::host::{Records, SchoolDataCall, UiCall};
use firka_plugin_runtime::runtime::{BackendCall, BackendReply, HookCall};

/// Keys are `<Dart type>` or `<Dart type>#<sample>`, so one type can have several samples
const FIXTURE: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../../test/fixtures/wit.json");

macro_rules! fixture {
    ($($key:literal => $value:expr),* $(,)?) => {{
        let mut fixture = serde_json::Map::new();
        $(
            fixture.insert(
                $key.to_owned(),
                serde_json::to_value(&$value).expect(concat!($key, " serializes")),
            );
        )*
        fixture
    }};
}

#[test]
fn wit_json_matches_fixture() -> anyhow::Result<()> {
    let fixture = samples();
    if std::env::var_os("UPDATE_FIXTURES").is_some() {
        std::fs::create_dir_all(std::path::Path::new(FIXTURE).parent().unwrap())?;
        std::fs::write(
            FIXTURE,
            format!("{}\n", serde_json::to_string_pretty(&fixture)?),
        )?;
        return Ok(());
    }
    let expected: serde_json::Value =
        serde_json::from_str(&std::fs::read_to_string(FIXTURE)?).expect("fixture is JSON");
    assert_eq!(
        serde_json::Value::Object(fixture),
        expected,
        "fixture differs; run with UPDATE_FIXTURES=1 to rewrite {FIXTURE}"
    );
    Ok(())
}

fn samples() -> serde_json::Map<String, serde_json::Value> {
    let student = StudentRecord {
        uid: "student-1".to_owned(),
        id: Some(12_345),
        name: "Kovács Anna".to_owned(),
        birthday: 1_104_537_600_000,
    };
    let math = EntityRef {
        uid: "subject-math".to_owned(),
        id: Some(-4242),
        name: "Matematika".to_owned(),
    };
    let class = EntityRef {
        uid: "class-9a".to_owned(),
        id: None,
        name: "9.A".to_owned(),
    };
    let session = Session {
        backend_id: "kreta".to_owned(),
        platform: "kreta_student".to_owned(),
        account_key: 987_654_321,
        student_id: 12_345,
        username: "student".to_owned(),
        institution: "kreta".to_owned(),
        id_token: "eyJhbGciOiJSUzI1NiJ9.id".to_owned(),
        access_token: "eyJhbGciOiJSUzI1NiJ9.access".to_owned(),
        refresh_token: "refresh-token".to_owned(),
        expires_at: 1_767_225_600_000,
        token_version: Some(3),
    };
    let grades = vec![GradeRecord {
        uid: "grade-1".to_owned(),
        id: None,
        recorded_at: 1_767_225_600_000,
        created_at: 1_767_225_500_000,
        subject: math.clone(),
        class_group: class.clone(),
        topic: Some("Derivált".to_owned()),
        type_label: "Írásbeli röpdolgozat".to_owned(),
        mode_label: None,
        value_kind: GradeValueKind::Numeric,
        value_label: "5".to_owned(),
        numeric_value: Some(5),
        text_value: "5".to_owned(),
        weight_percentage: Some(100),
        teacher: "Nagy Tanár".to_owned(),
        period: GradePeriod::HalfYear,
    }];
    let lessons = vec![LessonRecord {
        uid: "lesson-7".to_owned(),
        id: None,
        start: 1_767_331_200_000,
        end: 1_767_333_000_000,
        daily_nth: Some(3),
        yearly_nth: None,
        name: "Matematika".to_owned(),
        topic: Some("Függvények".to_owned()),
        room_name: Some("107".to_owned()),
        kind: LessonKind::Lesson,
        cancelled: false,
        raw_state: "Fuvar".to_owned(),
        raw_type: "Tanora".to_owned(),
        teacher: Some("Nagy Tanár".to_owned()),
        substitute_teacher: Some("Kis Tanár".to_owned()),
        modified_at: 1_767_225_600_000,
        class_group: Some(class.clone()),
        subject: Some(math.clone()),
        test: None,
        homework: Some(EntityRef {
            uid: "homework-9".to_owned(),
            id: Some(9),
            name: "Feladatok".to_owned(),
        }),
    }];
    let homework = vec![HomeworkRecord {
        uid: "homework-9".to_owned(),
        id: None,
        teacher_name: "Nagy Tanár".to_owned(),
        due_date: 1_767_488_400_000,
        start_date: 1_767_225_600_000,
        description: "<p>Feladatok <b>42</b></p>".to_owned(),
        created_at: 1_767_225_600_000,
        subject: math.clone(),
        class_group: None,
    }];
    let tests = vec![TestRecord {
        uid: "test-3".to_owned(),
        id: None,
        topic: Some("Műveletek törtekkel".to_owned()),
        method_label: "Írásbeli".to_owned(),
        teacher_name: "Kis Tanár".to_owned(),
        created_at: 1_767_225_600_000,
        class_group: Some(class.clone()),
    }];
    let omissions = vec![OmissionRecord {
        uid: "omission-1".to_owned(),
        id: None,
        late_mins: Some(0),
        state: OmissionState::Pending,
        teacher_name: "Nagy Tanár".to_owned(),
        proof_type_label: None,
        created_at: 1_767_225_600_000,
        class_group: None,
        lesson_start: 1_767_331_200_000,
        lesson_end: 1_767_333_000_000,
    }];
    let messages = vec![MessageRecord {
        uid: "message-1".to_owned(),
        id: None,
        author: "Igazgató".to_owned(),
        title: "Fontos".to_owned(),
        content_html: "<p>Kérjük <i>elolvasni</i></p>".to_owned(),
        content_text: Some("Kérjük elolvasni".to_owned()),
        created_at: 1_767_225_600_000,
        valid_from: None,
        valid_to: Some(1_778_620_800_000),
        item_created_at: None,
        kind: MessageKind::NoticeBoard,
        raw_type: "Bejelentes".to_owned(),
    }];
    let class_groups = vec![ClassGroupRecord {
        uid: "class-9a".to_owned(),
        id: None,
        name: "9.A".to_owned(),
        is_active: true,
        is_class: true,
        raw_type: "Osztaly".to_owned(),
        educational_order_uid: "order-1".to_owned(),
        educational_order_name: "9. évfolyam".to_owned(),
        educational_order_description: String::new(),
    }];
    let subjects = SubjectRecord {
        uid: "subject-math".to_owned(),
        id: None,
        name: "Matematika".to_owned(),
    };
    let class_averages = ClassAverageRecord {
        uid: "average-1".to_owned(),
        id: None,
        subject: math.clone(),
        class_average: 3.75,
        student_average: 4.5,
    };

    let text = NodeKind::Text(Text {
        value: "Hello <b>plugin</b> \"quotes\" \\ éáőű".to_owned(),
        style: TextStyle::H16,
        color: Some(Color::Argb(0xFF00AAFF)),
        max_lines: Some(0),
    });
    let icon = NodeKind::Icon(Icon {
        name: "majesticons:book-open".to_owned(),
        color: Some(Color::Token(ColorToken::A15p)),
        size: Some(24.5),
    });
    let edge = Edge {
        left: 0.0,
        top: 12.5,
        right: -1.25,
        bottom: 1.0,
    };
    let canvas = NodeKind::Canvas(Canvas {
        width: 320.5,
        height: 200.25,
        ops: vec![
            DrawOp::Rect(RectOp {
                x: 1.5,
                y: 2.5,
                width: 3.5,
                height: 4.5,
                radius: 0.25,
                color: Color::Argb(0x80123456),
            }),
            DrawOp::Circle(CircleOp {
                x: 10.0,
                y: 0.0,
                radius: 7.5,
                color: Color::Token(ColorToken::Grade3),
            }),
            DrawOp::Line(LineOp {
                x1: -1.0,
                y1: 0.5,
                x2: 1.0,
                y2: 100.75,
                stroke: 2.0,
                color: Color::Token(ColorToken::Error),
            }),
            DrawOp::Label(LabelOp {
                x: 3.0,
                y: 4.0,
                value: "átlag".to_owned(),
                style: TextStyle::Mono,
                color: Color::Token(ColorToken::TextPrimary),
            }),
        ],
    });
    let node = |kind| Node {
        key: Some(
            format!("{kind:?}")
                .split('(')
                .next()
                .unwrap_or_default()
                .trim_start_matches("NodeKind::")
                .to_owned(),
        ),
        kind,
    };
    let tree = UiTree {
        nodes: vec![
            node(NodeKind::Column(Flex {
                children: vec![1, 8, 14, 19, 22, 23, 24, 25, 26],
                main: Align::SpaceBetween,
                cross: Align::Center,
                gap: 8.0,
            })),
            node(NodeKind::Padding(Padding {
                insets: edge,
                child: 2,
            })),
            node(NodeKind::Card(Card {
                left: vec![3],
                center: vec![4],
                right: vec![5],
                on_tap: Some("open".to_owned()),
                color: Some(Color::Token(ColorToken::CardTranslucent)),
            })),
            node(text.clone()),
            node(NodeKind::Heading("Cím".to_owned())),
            node(NodeKind::Toggle(Toggle {
                value: true,
                on_change: "toggle".to_owned(),
            })),
            node(NodeKind::Row(Flex {
                children: vec![9, 10, 11, 12, 13],
                main: Align::Start,
                cross: Align::Stretch,
                gap: 0.0,
            })),
            node(NodeKind::Sized(SizedBox {
                width: Some(120.5),
                height: None,
                child: 15,
            })),
            node(NodeKind::Image(Image {
                asset: "assets/banner.png".to_owned(),
                width: None,
                height: Some(48.0),
            })),
            node(NodeKind::IconButton(IconButton {
                icon: Icon {
                    name: "firka:refresh".to_owned(),
                    color: None,
                    size: None,
                },
                on_tap: "refresh".to_owned(),
            })),
            node(NodeKind::Divider),
            node(NodeKind::Spacer(6.5)),
            node(NodeKind::Expanded(16)),
            node(canvas.clone()),
            node(NodeKind::Slider(Slider {
                value: 0.5,
                min: 0.0,
                max: 1.0,
                step: Some(0.1),
                on_change: "slide".to_owned(),
            })),
            node(NodeKind::TextField(TextField {
                value: String::new(),
                hint: Some("Írj valamit".to_owned()),
                on_change: None,
                on_submit: Some("submit".to_owned()),
                obscure: true,
            })),
            node(NodeKind::ListView(ListView {
                children: vec![17, 18],
                on_refresh: Some("refresh".to_owned()),
            })),
            node(NodeKind::TintedIcon(TintedIcon {
                color: Color::Token(ColorToken::Warning),
                icon: Icon {
                    name: "firka:star".to_owned(),
                    color: Some(Color::Argb(0xFF000000)),
                    size: Some(16.0),
                },
            })),
            node(NodeKind::Button(Button {
                label: "Mentés".to_owned(),
                icon: Some(Icon {
                    name: "firka:save".to_owned(),
                    color: None,
                    size: None,
                }),
                on_tap: "save".to_owned(),
                style: ButtonStyle::Primary,
            })),
            node(NodeKind::Chips(Chips {
                labels: vec!["Heti".to_owned(), "Havi".to_owned()],
                selected: 1,
                on_select: "select".to_owned(),
            })),
            node(NodeKind::Table(Table {
                rows: vec![
                    ("Név".to_owned(), "Érték".to_owned()),
                    ("átlag".to_owned(), "4.50".to_owned()),
                ],
            })),
            node(NodeKind::BackHeader("Visszaszámolás".to_owned())),
            node(NodeKind::Grade(Grade {
                value: "4,5".to_owned(),
                value_kind: GradeValueKind::Numeric,
                numeric: Some(45),
            })),
            node(NodeKind::Scroll(27)),
            node(NodeKind::Spinner),
            node(NodeKind::Heading("".to_owned())),
        ],
        root: 0,
    };
    let event = |label: &str, data: EventData| {
        (
            label.to_owned(),
            UiEvent {
                surface: "screen:notes".to_owned(),
                handler: "toggle".to_owned(),
                data,
            },
        )
    };
    let events = [
        event("toggled", EventData::Toggled(true)),
        event("changed", EventData::Changed("new text".to_owned())),
        event("slid", EventData::Slid(0.75)),
        event("selected", EventData::Selected(0)),
        event("submitted", EventData::Submitted("query".to_owned())),
        event("refresh", EventData::Refresh),
    ];
    let mut fixture = fixture! {
        // types.wit
        "Timestamp" => 1_767_225_600_000_i64,
        "HostError#permission-denied" => HostError::PermissionDenied("net.http".to_owned()),
        "HostError#not-found" => HostError::NotFound("no such key".to_owned()),
        "HostError#invalid" => HostError::Invalid("expected a bool".to_owned()),
        "HostError#io" => HostError::Io("disk full".to_owned()),
        "HostError#timeout" => HostError::Timeout,
        "EntityRef" => math.clone(),
        "TimeRange" => TimeRange { start: 1_767_225_600_000, end: Some(1_767_488_400_000) },
        "Session" => session.clone(),
        "StudentRecord" => student,
        "ClassGroupRecord" => class_groups[0],
        "LessonRecord" => lessons[0],
        "GradeRecord" => grades[0],
        "HomeworkRecord" => homework[0],
        "TestRecord" => tests[0],
        "OmissionRecord" => omissions[0],
        "MessageRecord" => messages[0],
        "SubjectRecord" => subjects,
        "ClassAverageRecord" => class_averages,
        "LessonKind" => LessonKind::Event,
        "GradeValueKind" => GradeValueKind::Percentage,
        "GradePeriod" => GradePeriod::YearEnd,
        "MessageKind" => MessageKind::MissingItem,
        "OmissionState" => OmissionState::Unknown,
        "RecordKind" => RecordKind::ClassAverages,
        "Value#null" => Value::Null,
        "Value#str" => Value::Str("text".to_owned()),
        "Value#int" => Value::Int(-9_007_199_254_740_993),
        "Value#float" => Value::Float(1.5),
        "Value#boolean" => Value::Boolean(true),
        "Value#time" => Value::Time(1_767_225_600_000),
        "Value#bytes" => Value::Bytes(vec![0, 127, 128, 255]),
        "Value#json" => Value::Json(r#"{"a":[1,null,"x"]}"#.to_owned()),
        "Row" => vec![
            ("title".to_owned(), Value::Str("notes".to_owned())),
            ("count".to_owned(), Value::Int(2)),
        ],

        // host.wit, storage.wit
        "Account" => Account {
            account_key: 987_654_321,
            backend_id: "kreta".to_owned(),
            platform: "kreta_student".to_owned(),
            display_name: "Kovács Anna".to_owned(),
            institution: "kreta".to_owned(),
            active: true,
        },
        "Notification" => Notification {
            id: "grade-1".to_owned(),
            title: "Új jegy".to_owned(),
            body: "Matematika: 5".to_owned(),
            channel: "grades".to_owned(),
            deep_link: Some("firka://grades".to_owned()),
        },
        "Condition" => Condition {
            field: "title".to_owned(),
            op: Op::InList,
            value: Value::Json(r#"["a","b"]"#.to_owned()),
        },
        "Op" => Op::Lt,
        "Query" => Query {
            owner: Some("app.firka.other".to_owned()),
            collection: "notes".to_owned(),
            account_key: Some(987_654_321),
            conditions: vec![
                Condition {
                    field: "due".to_owned(),
                    op: Op::Ge,
                    value: Value::Time(1_767_225_600_000),
                },
                Condition {
                    field: "title".to_owned(),
                    op: Op::Prefix,
                    value: Value::Str("matek".to_owned()),
                },
            ],
            order_by: Some("due".to_owned()),
            descending: true,
            limit: Some(0),
            offset: 40,
        },
        "Request" => Request {
            method: "POST".to_owned(),
            url: "https://idp.e-kreta.hu/connect/token".to_owned(),
            headers: vec![("content-type".to_owned(), "application/x-www-form-urlencoded".to_owned())],
            body: Some(vec![0, 1, 2, 250, 255]),
            timeout_ms: Some(0),
        },
        "Response" => Response {
            status: 503,
            headers: vec![("content-length".to_owned(), "0".to_owned())],
            body: Vec::new(),
        },
        "Level" => Level::Warn,

        // hooks.wit, lifecycle
        "AppState" => AppState::Paused,
        "InitContext" => InitContext {
            app_version: "1.5.0".to_owned(),
            api: "1.0".to_owned(),
            locale: "hu".to_owned(),
            granted: vec!["backend.provide".to_owned(), "hook.app-start".to_owned()],
            headless: true,
            device_model: "Pixel 9".to_owned(),
            os_version: "16".to_owned(),
            sdk_version: "36".to_owned(),
        },

        // backend.wit
        "BackendError#session-expired" => BackendError::SessionExpired,
        "BackendError#unauthorized" => BackendError::Unauthorized,
        "BackendError#network" => BackendError::Network("connection reset".to_owned()),
        "BackendError#invalid-response" => BackendError::InvalidResponse("not JSON".to_owned()),
        "BackendError#unsupported" => BackendError::Unsupported,
        "BackendError#other" => BackendError::Other("boom".to_owned()),
        "LegacyRecords#student" => LegacyRecords::Student(vec![StudentRecord {
            uid: "s".to_owned(),
            id: Some(12_345),
            name: "Legacy".to_owned(),
            birthday: 0,
        }]),
        "LegacyRecords#class-groups" => LegacyRecords::ClassGroups(class_groups),
        "LegacyRecords#grades" => LegacyRecords::Grades(grades),
        "LegacyRecords#lessons" => LegacyRecords::Lessons(lessons.clone()),
        "LegacyRecords#homework" => LegacyRecords::Homework(homework),
        "LegacyRecords#tests" => LegacyRecords::Tests(tests),
        "LegacyRecords#omissions" => LegacyRecords::Omissions(omissions),
        "LegacyRecords#messages" => LegacyRecords::Messages(messages),

        // ui.wit
        "UiTree" => tree.clone(),
        "NodeKind#card" => tree.nodes[2].kind.clone(),
        "NodeKind#padding" => tree.nodes[1].kind.clone(),
        "NodeKind#canvas" => canvas,
        "NodeKind#text" => text.clone(),
        "NodeKind#icon" => icon,
        "NodeId" => u32::MAX,
        "NodeKind#button" => tree.nodes[13].kind.clone(),
        "Color#token" => Color::Token(ColorToken::Grade5),
        "Color#argb" => Color::Argb(0xFEDCBA98),
        "ColorToken" => ColorToken::A10p,
        "TextStyle" => TextStyle::B14sb,
        "Align" => Align::End,
        "Edge" => edge,
        "Flex" => Flex { children: Vec::new(), main: Align::Start, cross: Align::Stretch, gap: 0.0 },
        "Text" => Text { value: String::new(), style: TextStyle::P14, color: None, max_lines: None },
        "Icon" => Icon { name: "firka:x".to_owned(), color: None, size: None },
        "Image" => Image { asset: "a.png".to_owned(), width: None, height: None },
        "Card" => Card { left: Vec::new(), center: vec![0], right: Vec::new(), on_tap: None, color: None },
        "ButtonStyle" => ButtonStyle::Text,
        "Button" => Button {
            label: "Mégse".to_owned(),
            icon: None,
            on_tap: "cancel".to_owned(),
            style: ButtonStyle::Secondary,
        },
        "IconButton" => IconButton {
            icon: Icon { name: "firka:close".to_owned(), color: None, size: None },
            on_tap: "close".to_owned(),
        },
        "Toggle" => Toggle { value: false, on_change: "change".to_owned() },
        "Slider" => Slider { value: 0.0, min: 0.0, max: 10.0, step: None, on_change: "change".to_owned() },
        "TextField" => TextField {
            value: "x".to_owned(),
            hint: None,
            on_change: Some("change".to_owned()),
            on_submit: None,
            obscure: false,
        },
        "Chips" => Chips { labels: vec![String::new()], selected: 0, on_select: "select".to_owned() },
        "Table" => Table { rows: Vec::new() },
        "ListView" => ListView { children: Vec::new(), on_refresh: None },
        "TintedIcon" => TintedIcon {
            color: Color::Token(ColorToken::Accent),
            icon: Icon { name: "firka:x".to_owned(), color: None, size: None },
        },
        "Grade" => Grade { value: "–".to_owned(), value_kind: GradeValueKind::Other, numeric: None },
        "RectOp" => RectOp { x: 0.0, y: 0.0, width: 1.0, height: 1.0, radius: 0.5, color: Color::Argb(1) },
        "CircleOp" => CircleOp { x: 1.0, y: 2.0, radius: 3.0, color: Color::Argb(2) },
        "LineOp" => LineOp { x1: 1.0, y1: 2.0, x2: 3.0, y2: 4.0, stroke: 5.0, color: Color::Argb(3) },
        "LabelOp" => LabelOp { x: 1.0, y: 2.0, value: "l".to_owned(), style: TextStyle::H1, color: Color::Argb(4) },
        "Canvas" => Canvas { width: 0.0, height: 0.0, ops: Vec::new() },
        "Node" => Node { key: Some("k".to_owned()), kind: NodeKind::Divider },
        "EventData#toggled" => EventData::Toggled(true),
        "EventData#changed" => EventData::Changed(String::new()),
        "EventData#slid" => EventData::Slid(-0.5),
        "EventData#selected" => EventData::Selected(u32::MAX),
        "EventData#submitted" => EventData::Submitted("\n".to_owned()),
        "EventData#refresh" => EventData::Refresh,
        "UiEvent#tap" => UiEvent {
            surface: "sheet:picker".to_owned(),
            handler: "open".to_owned(),
            data: EventData::Tap,
        },
        "HomeCard" => HomeCard {
            id: "card-1".to_owned(),
            at: 1_767_225_600_000,
            tree,
        },

        // The runtime's own types, written by hand on the Dart side
        "HookCall#app-start" => HookCall::AppStart,
        "HookCall#data-synced" => HookCall::DataSynced {
            account: 987_654_321,
            kinds: vec![RecordKind::Grades, RecordKind::Lessons],
        },
        "HookCall#notification-check" => HookCall::NotificationCheck(vec![1, 2]),
        "HookCall#account-added" => HookCall::AccountAdded(Account {
            account_key: 1,
            backend_id: "neptun".to_owned(),
            platform: "neptun/ELTE".to_owned(),
            display_name: "Legacy".to_owned(),
            institution: String::new(),
            active: false,
        }),
        "BackendCall#web-login-start-url" => BackendCall::WebLoginStartUrl {
            platform: "kreta_student".to_owned(),
            username: Some("student".to_owned()),
            institution: None,
        },
        "BackendCall#fetch-lessons" => BackendCall::FetchLessons(
            session.clone(),
            TimeRange { start: 0, end: Some(1) },
        ),
        "BackendCall#import-legacy" => BackendCall::ImportLegacy(RecordKind::Grades, "{}".to_owned()),
        "BackendReply#is-redirect" => BackendReply::IsRedirect(true),
        "BackendReply#session" => BackendReply::Session(session),
        "BackendReply#legacy" => BackendReply::Legacy(LegacyRecords::Grades(Vec::new())),
        "SchoolDataCall#read" => SchoolDataCall::Read {
            account: None,
            kind: RecordKind::Homework,
            range: None,
        },
        "SchoolDataCall#upsert" => SchoolDataCall::Upsert {
            account: Some(5),
            records: Records::Lessons(lessons),
        },
        "SchoolDataCall#delete" => SchoolDataCall::Delete {
            account: None,
            kind: RecordKind::Messages,
            uids: vec!["a".to_owned()],
        },
        "Records#messages" => Records::Messages(Vec::new()),
        "UiCall#show-popup" => UiCall::ShowPopup {
            title: "Törlés".to_owned(),
            body: "Biztos?".to_owned(),
            actions: vec![("cancel".to_owned(), "Mégse".to_owned()), ("ok".to_owned(), "OK".to_owned())],
        },
        "UiCall#toast" => UiCall::Toast("Kész".to_owned()),
    };
    for (label, event) in events {
        let key = format!("UiEvent#{label}");
        fixture.insert(key, serde_json::to_value(&event).expect("event serializes"));
    }
    fixture
}
