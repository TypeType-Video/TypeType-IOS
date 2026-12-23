import Foundation

// The feed cut into days. What is on air now has no day: it stands first.
struct LiveSubscriptionDay: Equatable, Identifiable {
  enum Place: Hashable {
    case live
    case day(Date)
    case undated
  }

  let place: Place
  var videos: [LiveVideoItem]

  var id: Place { place }

  static func days(of videos: [LiveVideoItem], calendar: Calendar = .current) -> [LiveSubscriptionDay] {
    var days: [LiveSubscriptionDay] = []
    var positions: [Place: Int] = [:]
    for video in videos {
      let place: Place = video.isLive ? .live : video.publicationDate.map { .day(calendar.startOfDay(for: $0)) } ?? .undated
      if let position = positions[place] {
        days[position].videos.append(video)
      } else {
        positions[place] = days.count
        days.append(LiveSubscriptionDay(place: place, videos: [video]))
      }
    }
    guard let live = days.firstIndex(where: { $0.place == .live }), live > 0 else { return days }
    days.insert(days.remove(at: live), at: 0)
    return days
  }

  func title(locale: Locale = .current, calendar: Calendar = .current) -> String {
    switch place {
    case .live: return String(localized: "Live now")
    case let .day(date): return LiveDayTitle.text(for: date, locale: locale, calendar: calendar)
    case .undated: return String(localized: "Older")
    }
  }
}
