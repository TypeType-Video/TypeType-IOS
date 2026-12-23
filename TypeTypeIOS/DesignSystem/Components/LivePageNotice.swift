import SwiftUI

private struct LiveOfflineKey: EnvironmentKey {
  static let defaultValue = false
}

private struct LiveTabOpenerKey: EnvironmentKey {
  static let defaultValue: ((LiveAuthenticatedTab) -> Void)? = nil
}

private struct LiveReturnsKey: EnvironmentKey {
  static let defaultValue = 0
}

extension EnvironmentValues {
  // Counts the times the network or the server came back.
  var liveReturns: Int {
    get { self[LiveReturnsKey.self] }
    set { self[LiveReturnsKey.self] = newValue }
  }

  var liveIsOffline: Bool {
    get { self[LiveOfflineKey.self] }
    set { self[LiveOfflineKey.self] = newValue }
  }

  var liveOpenTab: ((LiveAuthenticatedTab) -> Void)? {
    get { self[LiveTabOpenerKey.self] }
    set { self[LiveTabOpenerKey.self] = newValue }
  }
}

// A page with nothing to show: the little television, one useful sentence and one button.
struct LivePageNotice: View {
  enum Kind {
    case empty
    case failure
    case done
  }

  let kind: Kind
  let title: Text
  var message: Text?
  var actionTitle: LocalizedStringKey?
  var action: (() -> Void)?
  @Environment(\.liveIsOffline) private var isOffline
  @Environment(\.liveReturns) private var returns
  @Environment(\.verticalSizeClass) private var heightClass

  init(
    _ kind: Kind, title: LocalizedStringKey, message: Text? = nil,
    actionTitle: LocalizedStringKey? = nil, action: (() -> Void)? = nil
  ) {
    self.kind = kind
    self.title = Text(title)
    self.message = message
    self.actionTitle = actionTitle
    self.action = action
  }

  static func failure(_ title: LocalizedStringKey, message: String, retry: @escaping () -> Void) -> LivePageNotice {
    LivePageNotice(.failure, title: title, message: Text(verbatim: message), actionTitle: "Try again", action: retry)
  }

  private var television: LiveLittleTelevision.State {
    switch kind {
    case .empty: .testCard
    case .failure: isOffline ? .unplugged : .snow
    case .done: .tuned(nil)
    }
  }

  private var isUnplugged: Bool { kind == .failure && isOffline }

  var body: some View {
    ContentUnavailableView {
      VStack(spacing: LiveSpace.regular) {
        LiveLittleTelevision(state: television, size: heightClass == .compact ? 72 : 120)
        (isUnplugged ? Text("You are offline") : title)
          .liveText(.section)
      }
    } description: {
      if isUnplugged {
        Text("This page comes back with the network. Your downloads still play.")
      } else {
        message
      }
    } actions: {
      if let actionTitle, let action {
        Button(actionTitle, action: action).liveProminentButton()
      }
    }
    .liveThemedEmptyState()
    .onChange(of: returns) { if kind == .failure { action?() } }
  }
}
