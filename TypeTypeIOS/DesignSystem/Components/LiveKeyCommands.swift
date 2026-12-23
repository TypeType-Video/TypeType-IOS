import SwiftUI
import UIKit

struct LiveKeyCommand {
  let key: String
  let title: String
  let run: @MainActor () -> Void
}

// Bare keys of a hardware keyboard. The system keeps the arrows and Escape for its own focus unless a first
// responder claims them with priority, which SwiftUI shortcuts cannot do.
struct LiveKeyCommands: UIViewRepresentable {
  let commands: [LiveKeyCommand]

  func makeUIView(context: Context) -> LiveKeyCommandView { LiveKeyCommandView() }
  func updateUIView(_ view: LiveKeyCommandView, context: Context) { view.commands = commands }
}

final class LiveKeyCommandView: UIView {
  var commands: [LiveKeyCommand] = []
  private var observers: [NSObjectProtocol] = []

  // Without an empty input view, a system menu opened over a first responder brings up the on-screen keyboard.
  private let noKeyboard = UIView()

  override var canBecomeFirstResponder: Bool { true }
  override var inputView: UIView? { noKeyboard }

  override var keyCommands: [UIKeyCommand]? {
    commands.enumerated().map { place, command in
      let key = UIKeyCommand(
        title: command.title, action: #selector(pressed(_:)), input: command.key, modifierFlags: [], propertyList: place
      )
      key.wantsPriorityOverSystemBehavior = true
      return key
    }
  }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    observers.forEach(NotificationCenter.default.removeObserver)
    observers = []
    guard window != nil else { return }
    becomeFirstResponder()
    // A field that was typed in gives the keys back when it is left.
    observers = [UITextField.textDidEndEditingNotification, UITextView.textDidEndEditingNotification].map { name in
      NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
        DispatchQueue.main.async { self?.becomeFirstResponder() }
      }
    }
  }

  @objc private func pressed(_ key: UIKeyCommand) {
    guard let place = key.propertyList as? Int, commands.indices.contains(place) else { return }
    commands[place].run()
  }
}
