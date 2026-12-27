import SwiftUI

// Sections of one page as plain words: the chosen one is bright, no pill, no underline.
struct LiveTextTabs<Value: Hashable>: View {
  let values: [Value]
  let selection: Value
  let title: (Value) -> LocalizedStringKey
  var style = LiveTextStyle.section
  let identifier: (Value) -> String
  let onSelect: (Value) -> Void
  @State private var centered: Value?

  var body: some View {
    ScrollView(.horizontal) {
      HStack(spacing: LiveSpace.regular) {
        ForEach(values, id: \.self) { value in
          Button { onSelect(value) } label: {
            Text(title(value))
              .liveText(style)
              .foregroundStyle(value == selection ? .primary : .tertiary)
              .frame(minHeight: LiveTarget.minimum)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityAddTraits(value == selection ? .isSelected : [])
          .accessibilityIdentifier(identifier(value))
        }
      }
      .scrollTargetLayout()
    }
    .scrollIndicators(.hidden)
    .scrollClipDisabled()
    .scrollPosition(id: $centered, anchor: .center)
    .liveMotion(.quick, value: selection)
    .onChange(of: selection) { _, new in withAnimation(LiveMotion.natural.current) { centered = new } }
  }
}
