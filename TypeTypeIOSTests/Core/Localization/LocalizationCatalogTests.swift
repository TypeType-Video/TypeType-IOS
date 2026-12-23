import XCTest
@testable import TypeTypeIOS

final class LocalizationCatalogTests: XCTestCase {
  func testCriticalKeysAreAvailableInEnglishAndFrench() throws {
    for localization in LocalizationCatalog.supportedLocalizations {
      let table = LocalizationCatalog.table(for: localization)

      for key in LocalizationCatalog.criticalKeys {
        XCTAssertNotNil(
          table[key],
          "Missing \(localization) translation for key: \(key)"
        )
      }
    }
  }

  func testFrenchTranslationsDifferFromDevelopmentKeys() {
    let french = LocalizationCatalog.table(for: "fr")

    for key in ["Home", "Settings", "Player options", "Downloads"] {
      let translation = french[key]
      XCTAssertNotEqual(translation, key)
      XCTAssertEqual(translation, french[key])
    }
  }

  func testCriticalCatalogHasNoDuplicatesAndCoversCoreSurfaces() {
    let keys = LocalizationCatalog.criticalKeys

    XCTAssertEqual(keys.count, Set(keys).count)
    XCTAssertGreaterThanOrEqual(keys.count, 140)
    XCTAssertTrue(keys.contains("Account identity"))
    XCTAssertTrue(keys.contains("Continue as guest"))
    XCTAssertTrue(keys.contains("Manage subscription groups"))
    XCTAssertTrue(keys.contains("Open video %@"))
    XCTAssertTrue(keys.contains("Continue watching"))
    XCTAssertTrue(keys.contains("Search videos, channels..."))
    XCTAssertTrue(keys.contains("Comments"))
    XCTAssertTrue(keys.contains("%lld replies"))
  }

  func testEveryEnglishKeyHasAFrenchTranslation() {
    let english = Set(LocalizationCatalog.table(for: "en").keys)
    let french = Set(LocalizationCatalog.table(for: "fr").keys)

    XCTAssertEqual(english.symmetricDifference(french), [])
  }

  func testCountedKeysFollowTheSingularInFrench() throws {
    let path = try XCTUnwrap(Bundle.main.path(forResource: "fr", ofType: "lproj"))
    let french = try XCTUnwrap(Bundle(path: path))

    for (key, one) in [
      "%lld reports": "1 signalement", "%lld users": "1 utilisateur", "%lld history entries": "1 entrée d’historique",
      "%lld already watched": "1 déjà vue", "%lld channels": "1 chaîne",
    ] {
      let format = french.localizedString(forKey: key, value: nil, table: nil)
      XCTAssertEqual(String(format: format, locale: Locale(identifier: "fr_FR"), 1), one)
    }
  }
}
