import SwiftUI

// Shared with the app, see lib/data/widget.dart
let appGroup = Bundle.main.object(forInfoDictionaryKey: "AppGroup") as! String

// What the app stores under widget_state in the app group, the same JSON
// Android reads from widget_state.json
struct WidgetData {
  let colors: WidgetColors
  let lessons: [WidgetLesson]
  let language: String
  let strings: [String: String]
  let displayDate: Date?

  func text(_ key: String) -> String { strings[key] ?? "" }

  static func load() -> WidgetData? {
    guard
      let raw = UserDefaults(suiteName: appGroup)?.string(forKey: "widget_state"),
      let json = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [String: Any],
      let timetable = json["timetable"] as? [[String: Any]]
    else { return nil }
    return WidgetData(
      colors: WidgetColors(json["colors"] as? [String: Any] ?? [:]),
      lessons: timetable.compactMap(WidgetLesson.init).sorted { $0.start < $1.start },
      language: json["language"] as? String ?? "hu",
      strings: json["strings"] as? [String: String] ?? [:],
      displayDate: (json["displayDate"] as? String).flatMap(dayFormatter.date)
    )
  }
}

struct WidgetLesson {
  let name: String
  let start: Date
  let end: Date
  let lessonNumber: Int?
  let roomName: String?
  let substituteTeacher: String?
  let icon: String?

  // The Hungarian keys are what older app versions wrote
  init?(_ json: [String: Any]) {
    func string(_ keys: String...) -> String? {
      keys.lazy.compactMap { json[$0] as? String }.first
    }
    func present(_ value: String?) -> String? {
      guard let value, value != "null", value != "-",
        !value.trimmingCharacters(in: .whitespaces).isEmpty
      else { return nil }
      return value
    }
    guard let start = string("start", "KezdetIdopont").flatMap(parseLocal),
      let end = string("end", "VegIdopont").flatMap(parseLocal)
    else { return nil }
    self.name = string("name", "Nev") ?? ""
    self.start = start
    self.end = end
    self.lessonNumber = (json["dailyNth"] ?? json["Oraszam"]) as? Int
    self.roomName = present(string("roomName", "TeremNeve"))
    self.substituteTeacher = present(string("substituteTeacher", "HelyettesTanarNeve"))
    self.icon = json["icon"] as? String
  }
}

struct WidgetColors {
  let background: Color
  let card: Color
  let textPrimary: Color
  let textSecondary: Color
  let accent: Color
  let a15p: Color
  let warning15p: Color
  let warningText: Color

  init(_ json: [String: Any]) {
    func color(_ key: String, _ fallback: UInt32) -> Color {
      let argb = (json[key] as? NSNumber)?.uint32Value ?? fallback
      return Color(
        .sRGB,
        red: Double((argb >> 16) & 0xFF) / 255,
        green: Double((argb >> 8) & 0xFF) / 255,
        blue: Double(argb & 0xFF) / 255,
        opacity: Double(argb >> 24) / 255
      )
    }
    // the light theme, as in _defaultColors in widget.dart
    background = color("background", 0xFFFA_FFF0)
    card = color("card", 0xFFEF_F4E3)
    textPrimary = color("textPrimary", 0xFF1B_1C18)
    textSecondary = color("textSecondary", 0xFF45_483D)
    accent = color("accent", 0xFF4C_662B)
    a15p = color("a15p", 0x264C_662B)
    warning15p = color("warning15p", 0x26E6_5100)
    warningText = color("warningText", 0xFFBF_360C)
  }
}

let dayFormatter: DateFormatter = {
  let formatter = DateFormatter()
  formatter.locale = Locale(identifier: "en_US_POSIX")
  formatter.dateFormat = "yyyy-MM-dd"
  return formatter
}()

private let localFormatter: DateFormatter = {
  let formatter = DateFormatter()
  formatter.locale = Locale(identifier: "en_US_POSIX")
  formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
  return formatter
}()

// Read as wall clock time with any offset dropped, like WidgetLesson.kt does
private func parseLocal(_ raw: String) -> Date? {
  localFormatter.date(from: String(raw.prefix(19)))
}
