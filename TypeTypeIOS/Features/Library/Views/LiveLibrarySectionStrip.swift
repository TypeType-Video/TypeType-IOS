import SwiftUI

struct LiveLibraryActionGlass: ViewModifier {
  @Environment(\.themePalette) private var palette
  func body(content: Content) -> some View {
    if #available(iOS 26.0, *) {
      content.glassEffect()
    } else {
      content.background(
        palette.groupedSurface,
        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
      )
    }
  }
}

struct LiveLibrarySectionStrip: View {
  @Binding var selection: LiveLibrarySection
  let sections: [LiveLibrarySection]
  let onEdit: () -> Void
  @Environment(\.themePalette) private var palette

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        ForEach(sections) { section in
          Button {
            withAnimation(.easeInOut(duration: 0.28)) {
              selection = section
            }
          } label: {
            let isSelected = section == selection
            HStack(spacing: 6) {
              Image(systemName: section.systemImage)
                .symbolVariant(isSelected ? .fill : .none)
                .foregroundStyle(section.tint)
                .accessibilityHidden(true)
              Text(section.title)
                .foregroundStyle(isSelected ? Color.primary : Color.secondary)
            }
              .font(.subheadline.weight(.semibold))
              .padding(.horizontal, 14)
              .padding(.vertical, 8)
              .frame(minHeight: 36)
              .background(
                isSelected ? section.tint.opacity(0.16) : Color.clear,
                in: Capsule()
              )
              .overlay {
                Capsule().strokeBorder(isSelected ? section.tint.opacity(0.35) : Color.clear, lineWidth: 1)
              }
          }
          .buttonStyle(.plain)
          .id(section)
          .accessibilityAddTraits(
            section == selection ? [.isSelected] : []
          )
        }
        Button(action: onEdit) {
          Image(systemName: "slider.horizontal.3")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.secondary)
            .frame(minWidth: 44, minHeight: 36)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Edit Library sections")
        .accessibilityIdentifier("live.library.edit")
      }
      .padding(.leading, 16)
      .padding(.trailing, 24)
      .scrollTargetLayout()
    }
    .liveLibrarySectionPosition(selection, in: sections, anchor: .center)
    .scrollTargetBehavior(.viewAligned)
    .mask(
      LinearGradient(
        stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.04), .init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
        startPoint: .leading, endPoint: .trailing
      )
    )
    .padding(.vertical, 4)
    .background(palette.background)
  }
}
