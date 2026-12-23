import SwiftUI

// The first two pages are one place: the television lights a dark room, and the words change under it.
struct LiveWelcomeStage<Content: View>: View {
  let television: LiveLittleTelevision.State
  let title: Text
  let subtitle: Text
  // With the keyboard up, the fields and the button need the room.
  var isTyping = false
  @ViewBuilder let content: () -> Content
  @Environment(\.themePalette) private var palette

  var body: some View {
    GeometryReader { proxy in
      ScrollView {
        VStack(spacing: LiveSpace.wide) {
          LiveLittleTelevision(state: television, size: isTyping ? 88 : 148)
            .background { glow }
          VStack(spacing: LiveSpace.tight) {
            title
              .liveText(.page)
              .minimumScaleFactor(0.7)
              .accessibilityAddTraits(.isHeader)
            subtitle
              .liveText(.text)
              .foregroundStyle(.secondary)
          }
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
          content()
        }
        .frame(maxWidth: 420)
        .padding(.horizontal, LiveSpace.wide)
        .padding(.vertical, LiveSpace.section)
        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
      }
      .scrollBounceBehavior(.basedOnSize)
      .scrollDismissesKeyboard(.interactively)
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .liveMotion(.natural, value: isTyping)
  }

  private var glow: some View {
    RadialGradient(colors: [palette.accent.opacity(0.28), palette.accent.opacity(0)], center: .center, startRadius: 0, endRadius: 260)
      .frame(width: 520, height: 520)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }
}

struct LiveWelcomeButton: View {
  let title: LocalizedStringKey
  var isMain = true
  var isBusy = false
  let action: () -> Void
  @Environment(\.themePalette) private var palette
  @Environment(\.isEnabled) private var isEnabled

  var body: some View {
    Button(action: action) {
      Text(title)
        .liveText(.title)
        .opacity(isBusy ? 0 : 1)
        .overlay { if isBusy { ProgressView().tint(isMain ? palette.onAccent : .primary) } }
        .foregroundStyle(isMain ? palette.onAccent : .primary)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(isMain ? AnyShapeStyle(palette.accent) : AnyShapeStyle(.primary.opacity(0.08)), in: Capsule())
        .opacity(isEnabled || isBusy ? 1 : 0.4)
        .contentShape(Capsule())
    }
    .buttonStyle(LivePressStyle(scale: 0.97))
  }
}
