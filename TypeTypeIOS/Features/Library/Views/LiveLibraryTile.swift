import SwiftUI

struct LiveLibraryTile: View {
  let section: LiveLibrarySection
  let count: Int?
  let action: () -> Void
  @Environment(\.themePalette) private var palette

  var body: some View {
    Button(action: action) {
      HStack(spacing: LiveSpace.hair) {
        Image(systemName: section.systemImage)
          .symbolVariant(.fill)
          .liveText(.title)
          .foregroundStyle(section.tint)
          .frame(minWidth: LiveSpace.wide)
        VStack(alignment: .leading, spacing: 0) {
          Text(section.title)
            .liveText(.strong)
            .foregroundStyle(.primary)
            .lineLimit(isOneWord ? 1 : 2)
            .minimumScaleFactor(0.75)
            .multilineTextAlignment(.leading)
          if let count {
            Text(count, format: .number)
              .liveText(.detail)
              .monospacedDigit()
              .foregroundStyle(.secondary)
              .contentTransition(.numericText())
          }
        }
        Spacer(minLength: 0)
      }
      .padding(.horizontal, LiveSpace.tight)
      .frame(maxWidth: .infinity, minHeight: 60, maxHeight: .infinity)
      .background(palette.surface, in: shape)
      .contentShape(shape)
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(section.title)
    .accessibilityValue(section.spoken(count))
    .accessibilityAddTraits(.isButton)
    .accessibilityAction(.default, action)
    .accessibilityIdentifier("live.library.tile.\(section.rawValue)")
  }

  // A long single word shrinks: over two lines it would be cut in the middle.
  private var isOneWord: Bool { !String(localized: section.title).contains(" ") }

  private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous) }
}

extension LiveLibrarySection {
  func spoken(_ count: Int?) -> Text {
    guard let count else { return Text(verbatim: "") }
    return self == .history ? Text("\(count) plays") : Text(count, format: .number)
  }
}
