import SwiftUI

// The design's text styles, see WidgetFont in WidgetText.kt
extension Font {
  static let widgetTitleSmall = Font.custom("Montserrat", size: 14).weight(.semibold)
  static let widgetBody = Font.custom("Figtree", size: 12).weight(.medium)
  static let widgetBodyLarge = Font.custom("Figtree", size: 14).weight(.medium)
}

let hhmm: DateFormatter = {
  let formatter = DateFormatter()
  formatter.locale = Locale(identifier: "en_US_POSIX")
  formatter.dateFormat = "H:mm"
  return formatter
}()

// The subject icons are named after icon_helper.dart's ClassIcon. The school
// stands in for subjects the app draws with a Material icon.
func subjectIcon(_ name: String?) -> String {
  guard let name, UIImage(named: "subject_" + name) != nil else { return "school" }
  return "subject_" + name
}

struct LessonCard: View {
  let lesson: WidgetLesson
  let colors: WidgetColors

  var body: some View {
    let substitute = lesson.substituteTeacher != nil
    HStack(spacing: 0) {
      if let number = lesson.lessonNumber {
        Text(String(number))
          .font(.widgetBody)
          .foregroundStyle(substitute ? colors.warningText : colors.textSecondary)
          .frame(width: 24, height: 22)
          .background(substitute ? colors.warning15p : colors.a15p, in: Capsule())
          .padding(.trailing, 4)
      }
      Image(subjectIcon(lesson.icon))
        .renderingMode(.template)
        .resizable()
        .frame(width: 20, height: 20)
        .foregroundStyle(colors.accent)
        .padding(.trailing, 6)
      Text(lesson.name)
        .font(.widgetTitleSmall)
        .foregroundStyle(colors.textPrimary)
        .lineLimit(1)
      Spacer(minLength: 8)
      Text(hhmm.string(from: lesson.start))
        .font(.widgetBodyLarge)
        .foregroundStyle(colors.textPrimary)
        .padding(.trailing, 8)
      Text(lesson.roomName ?? "N/A")
        .font(.widgetBody)
        .foregroundStyle(colors.accent)
        .lineLimit(1)
        .padding(4)
        .frame(width: 48, height: 22)
        .background(colors.a15p, in: Capsule())
    }
    .padding(12)
    .background(colors.card, in: RoundedRectangle(cornerRadius: 16))
  }
}
