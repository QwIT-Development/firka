import AppIntents
import Foundation

// How many school days the timetable widget is moved from today, and the day
// that was picked on, so the next day starts on today again. iOS doesn't say
// which widget a button is on, so every timetable widget shares it.
enum DayOffset {
  private static let defaults = UserDefaults(suiteName: appGroup)

  static func current(today: Date) -> Int {
    guard defaults?.string(forKey: "timetable_picked_on") == dayFormatter.string(from: today)
    else { return 0 }
    return defaults?.integer(forKey: "timetable_day_offset") ?? 0
  }

  static func shift(by: Int) {
    let today = Calendar.current.startOfDay(for: .now)
    defaults?.set(current(today: today) + by, forKey: "timetable_day_offset")
    defaults?.set(dayFormatter.string(from: today), forKey: "timetable_picked_on")
  }
}

struct ShiftDayIntent: AppIntent {
  static let title: LocalizedStringResource = "Shift timetable day"
  static let isDiscoverable = false

  @Parameter(title: "By")
  var by: Int

  init() {}

  init(by: Int) {
    self.by = by
  }

  func perform() async throws -> some IntentResult {
    DayOffset.shift(by: by)
    return .result()
  }
}
