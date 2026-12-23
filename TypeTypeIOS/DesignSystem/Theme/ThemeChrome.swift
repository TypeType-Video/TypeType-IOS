import SwiftUI
import UIKit

// Navigation bars, tab bars and list cells are UIKit views: they read the palette from a window trait, not the
// SwiftUI environment.
struct ThemeChrome: Equatable {
  var background: UIColor
  var row: UIColor
}

private struct ThemeChromeTrait: UITraitDefinition {
  static let defaultValue = ThemeChrome(
    background: .secondarySystemBackground,
    row: .secondarySystemBackground
  )
}

extension ThemeChrome {
  @MainActor
  static func installAppearance() {
    let background = UIColor { $0[ThemeChromeTrait.self].background }
    let row = UIColor { $0[ThemeChromeTrait.self].row }
    // Scoped to navigation stacks: system menus are lists too, and unscoped colours paint dark bands above and below
    // their options. Every app list sits in a NavigationStack, sheets included.
    let inApp = [UINavigationController.self]
    UITableViewHeaderFooterView.appearance(whenContainedInInstancesOf: inApp).backgroundColor = .clear
    UITableViewCell.appearance(whenContainedInInstancesOf: inApp).backgroundColor = row
    UICollectionViewCell.appearance(whenContainedInInstancesOf: inApp).backgroundColor = row
    UITableView.appearance(whenContainedInInstancesOf: inApp).backgroundColor = background
    UICollectionView.appearance(whenContainedInInstancesOf: inApp).backgroundColor = background
    let navigation = UINavigationBarAppearance()
    navigation.configureWithOpaqueBackground()
    navigation.backgroundColor = background
    // iOS 26 draws a large title under the bar background: an opaque one at the top of a page hides it.
    let pageTop = UINavigationBarAppearance()
    pageTop.configureWithTransparentBackground()
    pageTop.largeTitleTextAttributes[.font] = roundedLargeTitle
    navigation.largeTitleTextAttributes[.font] = roundedLargeTitle
    UINavigationBar.appearance().standardAppearance = navigation
    UINavigationBar.appearance().scrollEdgeAppearance = pageTop
    UINavigationBar.appearance().compactAppearance = navigation
    UINavigationBar.appearance(whenContainedInInstancesOf: inApp).tintColor = .label
    let tab = UITabBarAppearance()
    tab.configureWithOpaqueBackground()
    tab.backgroundColor = background
    UITabBar.appearance().standardAppearance = tab
    UITabBar.appearance().scrollEdgeAppearance = tab
  }

  private static var roundedLargeTitle: UIFont {
    let size = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .largeTitle).pointSize
    let system = UIFont.systemFont(ofSize: size, weight: .heavy)
    return system.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? system
  }
}

struct ThemeChromeBridge: UIViewRepresentable {
  let chrome: ThemeChrome

  func makeUIView(context: Context) -> BridgeView {
    BridgeView()
  }

  func updateUIView(_ view: BridgeView, context: Context) {
    view.chrome = chrome
  }

  final class BridgeView: UIView {
    var chrome: ThemeChrome? {
      didSet { apply() }
    }

    override func didMoveToWindow() {
      super.didMoveToWindow()
      apply()
    }

    private func apply() {
      guard let chrome, let window else { return }
      window.traitOverrides[ThemeChromeTrait.self] = chrome
    }
  }
}
