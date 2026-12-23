import SwiftUI

struct LivePlaybackQueueView: View {
  @Environment(\.themePalette) private var palette
  @ObservedObject var coordinator: LivePlaybackCoordinator
  let deArrowStore: LiveDeArrowStore
  @State private var presentsQueue = false

  var body: some View {
    if coordinator.queue.isActive {
      Button {
        presentsQueue = true
      } label: {
        HStack(spacing: LiveSpace.small) {
          Image(systemName: "text.line.first.and.arrowtriangle.forward")
            .font(.title3)
            .foregroundStyle(.secondary)
            .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          VStack(alignment: .leading, spacing: 3) {
            Text(
              coordinator.queue.title.isEmpty
                ? String(localized: "Playback queue")
                : coordinator.queue.title
            )
            .liveText(.title)
            .lineLimit(1)
            Text("\(coordinator.queue.currentIndex + 1) of \(coordinator.queue.videos.count)")
            .liveText(.detail)
            .foregroundStyle(.secondary)
          }
          Spacer()
          Image(systemName: "chevron.right")
            .liveText(.detail).fontWeight(.semibold)
            .foregroundStyle(.secondary)
        }
        .foregroundStyle(.primary)
        .padding(LiveSpace.small)
        .background(
          palette.surface,
          in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous)
        )
      }
      .buttonStyle(.plain)
      .sheet(isPresented: $presentsQueue) {
        LivePlaybackQueueSheet(coordinator: coordinator, deArrowStore: deArrowStore)
      }
      .accessibilityIdentifier("live.playback.queue")
    }
  }
}
