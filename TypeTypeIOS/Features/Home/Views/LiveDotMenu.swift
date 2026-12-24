import SwiftUI

// Drawn from shapes: SF Symbols in menu labels take the accent tint and their weight cannot be set.
struct LiveDotsGlyph: View {
  var body: some View {
    VStack(spacing: 2.5) {
      ForEach(0..<3, id: \.self) { _ in
        Circle()
          .fill(Color.primary)
          .frame(width: 4, height: 4)
      }
    }
    .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
    .contentShape(Rectangle())
  }
}

struct LiveDotMenuRowStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .labelStyle(LiveMenuRowLabelStyle())
      .foregroundStyle(
        configuration.role == .destructive ? Color.red : Color.primary
      )
      .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum, alignment: .leading)
      .padding(.horizontal, LiveSpace.regular)
      .background(Color.primary.opacity(configuration.isPressed ? 0.08 : 0))
      .contentShape(Rectangle())
  }
}

// Each action closes the menu itself: a tap caught on the whole menu would also close it under a menu of its own.
struct LiveMenuItemStyle<Look: ButtonStyle>: PrimitiveButtonStyle {
  let look: Look
  @Environment(\.dismiss) private var dismiss

  func makeBody(configuration: Configuration) -> some View {
    Button(role: configuration.role) {
      configuration.trigger()
      dismiss()
    } label: {
      configuration.label
    }
    .buttonStyle(look)
  }
}

private struct LiveMenuRowLabelStyle: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: LiveSpace.small) {
      configuration.icon.frame(width: 28)
      configuration.title
    }
    .font(.body)
  }
}

// A button and a popover, not Menu: a Menu closed mid-scroll leaves its label frozen on screen.
struct LiveDotMenu<Content: View>: View {
  @State private var ownPresentation = false
  @State private var opensUpward = true
  @State private var anchorFrame: CGRect?
  private let external: Binding<Bool>?
  private let risesFromBottom: Bool
  private let content: Content

  init(isPresented: Binding<Bool>? = nil, risesFromBottom: Bool = true, @ViewBuilder content: () -> Content) {
    external = isPresented
    self.risesFromBottom = risesFromBottom
    self.content = content()
  }

  private var isPresented: Binding<Bool> {
    external ?? $ownPresentation
  }

  var body: some View {
    Button {
      if let frame = anchorFrame {
        opensUpward = frame.midY > UIScreen.main.bounds.height / 2
      }
      isPresented.wrappedValue = true
    } label: {
      LiveDotsGlyph()
    }
    .onGeometryChange(for: CGRect.self) { proxy in
      proxy.frame(in: .global)
    } action: { frame in
      anchorFrame = frame
    }
    .modifier(
      LiveMenuPresentation(isPresented: isPresented, risesFromBottom: risesFromBottom, opensUpward: opensUpward) {
        content
      }
    )
  }
}

// A long menu rises from the bottom on iPhone, under the thumb and never cut; a short one stays at its button.
struct LiveMenuPresentation<Items: View>: ViewModifier {
  @Binding var isPresented: Bool
  var risesFromBottom = true
  var opensUpward = false
  @ViewBuilder let items: Items
  @State private var height: CGFloat = 420

  func body(content: Content) -> some View {
    content.popover(
      isPresented: $isPresented,
      attachmentAnchor: .point(.init(x: 0.5, y: 0.0)),
      arrowEdge: opensUpward ? .bottom : .top
    ) {
      sheet
    }
  }

  private var sheet: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        items
      }
      .padding(.top, risesFromBottom ? LiveSpace.wide : LiveSpace.tight)
      .padding(.bottom, LiveSpace.tight)
      .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
    }
    .scrollBounceBehavior(.basedOnSize)
    .buttonStyle(LiveMenuItemStyle(look: LiveDotMenuRowStyle()))
    .frame(minWidth: risesFromBottom ? 320 : 260, idealHeight: height)
    .presentationDetents([.height(height)])
    .presentationDragIndicator(.visible)
    .presentationCompactAdaptation(risesFromBottom ? .sheet : .popover)
  }
}

struct LiveQuickActionsMenuKey: EnvironmentKey {
  static let defaultValue: AnyView? = nil
}
