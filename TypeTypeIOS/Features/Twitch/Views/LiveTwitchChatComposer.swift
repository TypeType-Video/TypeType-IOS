import SwiftUI

struct LiveTwitchChatComposer: View {
  @ObservedObject var model: LiveTwitchChatViewModel
  // Nothing may stay open over the app once the page is put away.
  let isAway: Bool
  @Binding var coverTop: CGFloat?
  let onLink: () -> Void
  @State private var showsEmotes = false
  @State private var searchesEmotes = false
  @State private var detent = Self.half
  @State private var isWriting = false
  @Environment(\.themePalette) private var palette
  @Environment(\.liveTwitchChatIsBesidePicture) private var isBesidePicture
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.verticalSizeClass) private var verticalSizeClass

  private static let half = PresentationDetent.fraction(0.42)

  var body: some View {
    if model.canWrite {
      HStack(alignment: .bottom, spacing: LiveSpace.tight) {
        field
        send
      }
      .onChange(of: isAway) { _, away in
        guard away else { return }
        showsEmotes = false
        isWriting = false
      }
    } else {
      Button(action: onLink) {
        Label("Link a Twitch account to chat.", systemImage: "person.crop.circle.badge.plus")
          .liveText(.strong)
          .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
          .background(.primary.opacity(0.09), in: Capsule())
      }
      .buttonStyle(.plain)
    }
  }

  private var field: some View {
    HStack(alignment: .bottom, spacing: 0) {
      LiveTwitchDraftField(
        text: $model.draft, isWriting: $isWriting, emote: { [shelf = model.emoteShelf] in shelf.catalogue[$0] },
        onSubmit: { Task { await model.send() } }
      )
      .overlay(alignment: .leading) {
        if model.draft.isEmpty {
          Text("Write in the chat").foregroundStyle(.tertiary).lineLimit(1).allowsHitTesting(false).accessibilityHidden(true)
        }
      }
      .padding(.leading, LiveSpace.regular)
      Button(action: toggleEmotes) {
        Image(systemName: "face.smiling")
          .font(.title3)
          .foregroundStyle(showsEmotes ? AnyShapeStyle(palette.accent) : AnyShapeStyle(.secondary))
          .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel(Text("Emotes"))
      .accessibilityAddTraits(showsEmotes ? .isSelected : [])
      .accessibilityIdentifier("live.twitch.chat.emotes")
    }
    .frame(minHeight: LiveTarget.minimum)
    // Beside the picture the card opens over the picture and leaves the chat in sight.
    .popover(isPresented: $showsEmotes, arrowEdge: isBesidePicture ? .trailing : .bottom) { emotes }
    .background(.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: LiveTarget.minimum / 2, style: .continuous))
    .onChange(of: isWriting) { _, writes in
      guard writes else { return }
      showsEmotes = false
      Task { await model.loadOwnEmotes() }
    }
  }

  private var send: some View {
    let isEmpty = model.draft.trimmingCharacters(in: .whitespaces).isEmpty
    return Button { Task { await model.send() } } label: {
      Image(systemName: "arrow.up")
        .font(.headline)
        .foregroundStyle(isEmpty ? AnyShapeStyle(.secondary) : AnyShapeStyle(palette.onAccent))
        .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
        .background(isEmpty ? AnyShapeStyle(.primary.opacity(0.09)) : AnyShapeStyle(palette.accent), in: Circle())
    }
    .buttonStyle(LivePressStyle())
    .disabled(model.isSending || isEmpty)
    .accessibilityLabel(Text("Send"))
  }

  private var emotes: some View {
    LiveTwitchEmoteSheet(shelf: model.emoteShelf, isSearching: $searchesEmotes) { model.insert($0) }
      .frame(minWidth: 340, idealWidth: 380, minHeight: 260, idealHeight: 420)
      .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { coverTop = isSheet ? $0 : nil }
      .onChange(of: searchesEmotes) { _, searches in detent = searches ? .large : Self.half }
      .onDisappear {
        coverTop = nil
        searchesEmotes = false
      }
      .presentationCompactAdaptation(horizontal: .sheet, vertical: .popover)
      .presentationDetents([Self.half, .large], selection: $detent)
      .presentationDragIndicator(.visible)
      .presentationContentInteraction(.scrolls)
      // The chat above stays in use; a card given this no longer closes when the page around it is touched.
      .presentationBackgroundInteraction(isSheet ? .enabled(upThrough: Self.half) : .automatic)
      .modifier(LiveTwitchEmoteCard(isCard: !isSheet, surface: palette.elevatedSurface))
      // Beside the picture the chat is dark whatever the theme, and its card has to be as well.
      .preferredColorScheme(isBesidePicture ? .dark : nil)
  }

  private var isSheet: Bool { horizontalSizeClass == .compact && verticalSizeClass == .regular }

  private func toggleEmotes() {
    isWriting = false
    showsEmotes.toggle()
    if showsEmotes { Task { await model.openEmotes() } }
  }
}

private struct LiveTwitchEmoteCard: ViewModifier {
  let isCard: Bool
  let surface: Color

  func body(content: Content) -> some View {
    if isCard { content.modifier(LiveTwitchSolidCard(surface: surface)) } else { content }
  }
}
