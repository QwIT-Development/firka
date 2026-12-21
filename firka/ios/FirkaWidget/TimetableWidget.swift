import AppIntents
import SwiftUI
import WidgetKit

struct TimetableEntry: TimelineEntry {
  let date: Date
  let data: WidgetData?
}

struct TimetableProvider: TimelineProvider {
  func placeholder(in context: Context) -> TimetableEntry {
    TimetableEntry(date: .now, data: WidgetData.load())
  }

  func getSnapshot(in context: Context, completion: @escaping (TimetableEntry) -> Void) {
    completion(placeholder(in: context))
  }

  // A new entry whenever a lesson ends, so a list too long for the widget
  // moves on, and a new timeline at midnight, when "today" moves
  func getTimeline(in context: Context, completion: @escaping (Timeline<TimetableEntry>) -> Void) {
    let data = WidgetData.load()
    let now = Date.now
    let calendar = Calendar.current
    let midnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now)!)
    let ends = (data?.lessons ?? []).map(\.end).filter { $0 > now && $0 < midnight }
    let entries = ([now] + ends).map { TimetableEntry(date: $0, data: data) }
    completion(Timeline(entries: entries, policy: .after(midnight)))
  }
}

struct TimetableWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TimetableWidget", provider: TimetableProvider()) { entry in
      TimetableView(entry: entry)
    }
    .configurationDisplayName("Timetable")
    .supportedFamilies([.systemMedium, .systemLarge])
    .contentMarginsDisabled()
  }
}

private let cardHeight: CGFloat = 46
private let cardSpacing: CGFloat = 4

struct TimetableView: View {
  let entry: TimetableEntry

  var body: some View {
    if let data = entry.data {
      content(data)
        .containerBackground(data.colors.background, for: .widget)
    } else {
      Text("Widget használata előtt jelentkezz be")
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(Color(red: 0x39 / 255, green: 0x4C / 255, blue: 0x0A / 255))
        .padding(16)
        .containerBackground(Color(red: 0xFA / 255, green: 0xFF / 255, blue: 0xF0 / 255), for: .widget)
    }
  }

  private func content(_ data: WidgetData) -> some View {
    let c = data.colors
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: entry.date)
    let days = Array(Set(data.lessons.map { calendar.startOfDay(for: $0.start) })).sorted()
    // the first school day from today (or the day the app asked for) on
    let base = data.displayDate ?? today
    let baseIndex = days.firstIndex { $0 >= base } ?? days.count - 1
    let index = min(max(baseIndex + DayOffset.current(today: today), 0), max(days.count - 1, 0))
    let day = days.indices.contains(index) ? days[index] : nil
    let lessons = data.lessons.filter { calendar.startOfDay(for: $0.start) == day }

    return VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 4) {
        Text(dayLabel(data, day: day, today: today))
          .font(.widgetTitleSmall)
          .foregroundStyle(c.textPrimary)
          .lineLimit(1)
        Spacer()
        arrow("chevron_left", by: -1, enabled: index > 0, c)
        arrow("chevron_right", by: 1, enabled: index < days.count - 1, c)
      }
      .padding(EdgeInsets(top: 0, leading: 4, bottom: 8, trailing: 4))
      if lessons.isEmpty {
        Text(data.text("no_lessons"))
          .font(.widgetBodyLarge)
          .foregroundStyle(c.textSecondary)
          .padding(4)
        Spacer(minLength: 0)
      } else {
        GeometryReader { size in
          let fits = max(Int((size.size.height + cardSpacing) / (cardHeight + cardSpacing)), 1)
          VStack(spacing: cardSpacing) {
            ForEach(visible(lessons, fits: fits), id: \.start) { lesson in
              LessonCard(lesson: lesson, colors: c)
                .padding(.horizontal, 4)
            }
          }
        }
      }
    }
    .padding(12)
  }

  // A widget can't scroll, so when the day doesn't fit, lessons that are
  // over make room for the ones still to come
  private func visible(_ lessons: [WidgetLesson], fits: Int) -> ArraySlice<WidgetLesson> {
    guard lessons.count > fits else { return lessons[...] }
    let upcoming = lessons.firstIndex { $0.end > entry.date } ?? lessons.count
    let first = min(upcoming, lessons.count - fits)
    return lessons[first..<first + fits]
  }

  private func dayLabel(_ data: WidgetData, day: Date?, today: Date) -> String {
    guard let day else { return "" }
    if day == today { return data.text("timetable_today") }
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: data.language)
    formatter.dateFormat = data.language == "hu" ? "MMMM d., EEEE" : "EEEE, MMMM d"
    let label = formatter.string(from: day)
    return label.prefix(1).uppercased() + label.dropFirst()
  }

  @ViewBuilder
  private func arrow(_ icon: String, by: Int, enabled: Bool, _ c: WidgetColors) -> some View {
    let image = Image(icon)
      .renderingMode(.template)
      .resizable()
      .frame(width: 18, height: 18)
      .foregroundStyle(enabled ? c.accent : c.a15p)
      .frame(width: 28, height: 28)
      .background(c.card, in: Circle())
    if enabled {
      Button(intent: ShiftDayIntent(by: by)) { image }
        .buttonStyle(.plain)
    } else {
      image
    }
  }
}
