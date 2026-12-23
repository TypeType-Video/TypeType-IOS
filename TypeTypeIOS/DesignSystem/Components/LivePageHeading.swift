import SwiftUI

// The large title of a page that keeps its choices behind the title itself.
struct LivePageHeading<Choices: View>: View {
  let title: LocalizedStringKey
  var value: Text?
  let hasChoices: Bool
  @Binding var isPast: Bool
  @ViewBuilder let choices: () -> Choices

  var body: some View {
    Group {
      if hasChoices {
        Menu(content: choices) { label }
          .buttonStyle(.plain)
          .accessibilityLabel(Text(title))
          .accessibilityValue(value ?? Text(verbatim: ""))
          .accessibilityHint("Shows the choices for this page.")
      } else {
        Text(title).livePageTitle()
      }
    }
    .accessibilityAddTraits(.isHeader)
    .onGeometryChange(for: Bool.self) {
      $0.frame(in: .scrollView(axis: .vertical)).maxY < LiveSpace.tight
    } action: { isPast = $0 }
  }

  private var label: some View {
    HStack(alignment: .firstTextBaseline, spacing: LiveSpace.tight) {
      Text(title).liveText(.page).lineLimit(1).minimumScaleFactor(0.8)
      Image(systemName: "chevron.down")
        .liveText(.title)
        .foregroundStyle(.secondary)
    }
    .foregroundStyle(Color.primary)
    .frame(minHeight: LiveTarget.minimum)
    .contentShape(Rectangle())
  }
}

extension View {
  // The bar repeats the title only once the large one has gone under it.
  func livePageBar(_ title: LocalizedStringKey, showsTitle: Bool) -> some View {
    livePageBar(Text(title), showsTitle: showsTitle)
  }

  func liveAlbumBar(_ title: String, showsTitle: Bool) -> some View {
    livePageBar(Text(verbatim: title), showsTitle: showsTitle)
      .toolbarBackground(showsTitle ? .automatic : .hidden, for: .navigationBar)
  }

  private func livePageBar(_ title: Text, showsTitle: Bool) -> some View {
    modifier(LivePageBar(title: title, showsTitle: showsTitle))
  }
}

private struct LivePageBar: ViewModifier {
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  let title: Text
  let showsTitle: Bool

  // The tabs of an iPad stand in the middle of the bar: a title there would open a second, empty line under them.
  private var sharesTheBar: Bool {
    if #available(iOS 18.0, *) { return horizontalSizeClass == .regular }
    return false
  }

  func body(content: Content) -> some View {
    content
      .navigationTitle(title)
      .navigationBarTitleDisplayMode(.inline)
      .modifier(LiveBarTitleRemoval(isActive: sharesTheBar))
      .toolbar {
        if !sharesTheBar { ToolbarItem(placement: .principal) { heading } }
      }
  }

  private var heading: some View {
    title
      .lineLimit(1)
      .liveText(.title)
      .opacity(showsTitle ? 1 : 0)
      .liveMotion(.quick, value: showsTitle)
      .accessibilityHidden(!showsTitle)
  }
}

private struct LiveBarTitleRemoval: ViewModifier {
  let isActive: Bool

  func body(content: Content) -> some View {
    if #available(iOS 18.0, *) {
      content.toolbar(removing: isActive ? .title : nil)
    } else {
      content
    }
  }
}
