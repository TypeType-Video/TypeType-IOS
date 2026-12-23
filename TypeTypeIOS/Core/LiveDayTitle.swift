import Foundation

enum LiveDayTitle {
  static func text(for date: Date, locale: Locale = .current, calendar: Calendar = .current) -> String {
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.calendar = calendar
    if calendar.isDateInToday(date) || calendar.isDateInYesterday(date) {
      // The system's own words for today and yesterday.
      formatter.dateStyle = .medium
      formatter.timeStyle = .none
      formatter.doesRelativeDateFormatting = true
    } else {
      let sameYear = calendar.isDate(date, equalTo: .now, toGranularity: .year)
      formatter.setLocalizedDateFormatFromTemplate(sameYear ? "EEEEdMMMM" : "dMMMMyyyy")
    }
    let text = formatter.string(from: date)
    return text.prefix(1).localizedUppercase + text.dropFirst()
  }
}
