import SwiftUI

struct LiveLibraryTile: View {
  let section: LiveLibrarySection
  let count: Int?
  let action: () -> Void
  @Environment(\.themePalette) private var palette

  var body: some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: 12) {
        HStack(alignment: .top) {
          LiveSettingsIconTile(icon: section.systemImage, tint: section.tint)
          Spacer(minLength: 8)
          if let count {
            Text(count, format: .number)
              .font(.title2.weight(.heavy))
              .fontDesign(.rounded)
              .monospacedDigit()
              .foregroundStyle(section.tint)
              .lineLimit(1)
          }
        }
        Text(section.title)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.primary)
          .multilineTextAlignment(.leading)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .padding(14)
      .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
      .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(section.title)
      .accessibilityValue(spokenCount)
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("live.library.tile.\(section.rawValue)")
  }

  private var spokenCount: Text {
    guard let count else { return Text(verbatim: "") }
    return section == .history ? Text("\(count) plays") : Text(count, format: .number)
  }
}
