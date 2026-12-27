import SwiftUI

// A chat that never moves under the reader. Going up holds the list as it was; coming back down, or touching the
// button, joins the talk again.
struct LiveChatScroll<Message: Identifiable & Equatable, Row: View>: View {
  let messages: [Message]
  let empty: Text
  @ViewBuilder let row: (Message) -> Row
  @State private var held: [Message]?
  @State private var isAtEnd = true

  private static var end: String { "end" }

  var body: some View {
    let shown = held ?? messages
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: LiveSpace.tight) {
          ForEach(shown) { row($0) }
          Color.clear.frame(height: 1).id(Self.end)
            .onAppear {
              isAtEnd = true
              held = nil
            }
            .onDisappear { isAtEnd = false }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, LiveSpace.regular)
        .padding(.vertical, LiveSpace.tight)
      }
      .defaultScrollAnchor(.bottom)
      .scrollDismissesKeyboard(.interactively)
      .overlay {
        if shown.isEmpty {
          empty
            .liveText(.text)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(LiveSpace.wide)
        }
      }
      .simultaneousGesture(
        DragGesture(minimumDistance: 8)
          .onChanged { _ in if held == nil { held = messages } }
          .onEnded { _ in if isAtEnd { held = nil } }
      )
      .onChange(of: messages.last?.id) {
        if held == nil { proxy.scrollTo(Self.end, anchor: .bottom) }
      }
      // Another width wraps every message anew: the end is somewhere else once that is laid out.
      .onGeometryChange(for: CGSize.self) { $0.size } action: { _ in
        guard held == nil else { return }
        Task { proxy.scrollTo(Self.end, anchor: .bottom) }
      }
      .overlay(alignment: .bottom) {
        if let held, held.last?.id != messages.last?.id {
          Button {
            self.held = nil
            withAnimation(LiveMotion.natural.current) { proxy.scrollTo(Self.end, anchor: .bottom) }
          } label: {
            Label("New messages", systemImage: "arrow.down")
              .liveText(.strong)
              .padding(.horizontal, LiveSpace.regular)
              .frame(minHeight: LiveTarget.minimum)
              .background(.regularMaterial, in: Capsule())
              .contentShape(Capsule())
          }
          .buttonStyle(LivePressStyle())
          .padding(.bottom, LiveSpace.tight)
          .transition(.opacity.combined(with: .offset(y: LiveSpace.regular)))
        }
      }
      .liveMotion(.quick, value: held == nil)
    }
  }
}
