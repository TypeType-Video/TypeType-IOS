import SwiftUI

// One choice among a short scale, on a single track: the lit part slides under the new value.
struct LiveDial<Value: Hashable>: View {
  let values: [Value]
  let selection: Value
  let title: (Value) -> Text
  let onSelect: (Value) -> Void
  @Namespace private var space
  @State private var hidden = LiveHiddenEdges()
  @Environment(\.themePalette) private var palette

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 0) {
          ForEach(values, id: \.self) { value in
            let isOn = value == selection
            Button { withAnimation(LiveMotion.quick.current) { onSelect(value) } } label: {
              title(value)
                .liveText(.strong)
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(isOn ? palette.background : .primary)
                .padding(.horizontal, LiveSpace.regular)
                .frame(minWidth: 56, minHeight: LiveTarget.minimum)
                .background {
                  if isOn { Capsule().fill(.primary).matchedGeometryEffect(id: "lit", in: space) }
                }
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isOn ? .isSelected : [])
            .id(value)
          }
        }
        .liveReportsHiddenEdges($hidden)
      }
      .liveFades(hidden)
      .background(.primary.opacity(0.08), in: Capsule())
      .clipShape(Capsule())
      .onAppear { proxy.scrollTo(selection, anchor: .center) }
      .onChange(of: selection) { _, value in withAnimation(LiveMotion.quick.current) { proxy.scrollTo(value, anchor: .center) } }
    }
    .accessibilityElement(children: .contain)
  }
}
