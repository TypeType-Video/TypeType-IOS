import Foundation

struct LiveHistoryDay: Equatable, Identifiable {
  let date: Date?
  var items: [LiveHistoryItem]

  var id: Date? { date }

  static func days(of items: [LiveHistoryItem], calendar: Calendar = .current) -> [LiveHistoryDay] {
    var days: [LiveHistoryDay] = []
    var places: [Date?: Int] = [:]
    for item in items {
      // Old entries can come without a date.
      let date = item.watchedAt > 0 ? calendar.startOfDay(for: item.watchedDate) : nil
      if let place = places[date] {
        days[place].items.append(item)
      } else {
        places[date] = days.count
        days.append(LiveHistoryDay(date: date, items: [item]))
      }
    }
    return days
  }

  func title(locale: Locale = .current, calendar: Calendar = .current) -> String {
    guard let date else { return String(localized: "Older") }
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.calendar = calendar
    guard calendar.isDateInToday(date) || calendar.isDateInYesterday(date) else {
      let sameYear = calendar.isDate(date, equalTo: .now, toGranularity: .year)
      formatter.setLocalizedDateFormatFromTemplate(sameYear ? "EEEEdMMMM" : "dMMMMyyyy")
      return formatter.string(from: date).capitalizingFirstLetter
    }
    // The system's own words for today and yesterday.
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    formatter.doesRelativeDateFormatting = true
    return formatter.string(from: date).capitalizingFirstLetter
  }
}

private extension String {
  var capitalizingFirstLetter: String { prefix(1).localizedUppercase + dropFirst() }
}
