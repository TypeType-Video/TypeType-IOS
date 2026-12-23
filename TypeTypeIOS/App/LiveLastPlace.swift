import Foundation

// Where the person was when they left. After an hour it is a new visit, which starts on the page chosen in the settings.
struct LiveLastPlace: Codable, Equatable {
  let tab: LiveAuthenticatedTab
  let librarySection: LiveLibrarySection?
  let account: String
  let date: Date

  static let lifetime: TimeInterval = 3_600
  private static let key = "typetype.last.place"

  func save(in defaults: UserDefaults = .standard) {
    guard let data = try? JSONEncoder().encode(self) else { return }
    defaults.set(data, forKey: Self.key)
  }

  static func recent(for account: String, now: Date = .now, in defaults: UserDefaults = .standard) -> LiveLastPlace? {
    guard let data = defaults.data(forKey: key), let place = try? JSONDecoder().decode(Self.self, from: data),
      place.account == account, (0..<lifetime).contains(now.timeIntervalSince(place.date))
    else { return nil }
    return place
  }
}
