import SwiftUI

// A row of chips in place of a segmented control, as the web and TV clients switch sections: the chosen one is solid
// primary, the others flat grey. 44 pt high so every chip is a full touch target.
struct LiveChipPicker<Value: Hashable & Identifiable, Label: View>: View {
  let values: [Value]
  @Binding var selection: Value
  @ViewBuilder let label: (Value) -> Label
  @Environment(\.themePalette) private var palette

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        ForEach(values) { value in
          let isOn = value == selection
          Button {
            selection = value
          } label: {
            label(value)
              .font(.subheadline.weight(.semibold))
              .lineLimit(1)
              .foregroundStyle(isOn ? palette.background : Color.primary)
              .padding(.horizontal, 18)
              .frame(minHeight: 44)
              .background(isOn ? Color.primary : palette.groupedSurface, in: Capsule(style: .continuous))
              .contentShape(Capsule(style: .continuous))
          }
          .buttonStyle(.plain)
          .accessibilityAddTraits(isOn ? .isSelected : [])
        }
      }
    }
    .scrollClipDisabled()
    .sensoryFeedback(.selection, trigger: selection)
  }
}
