import SwiftUI

struct LiveDownloadRow: View {
  @Environment(\.themePalette) private var palette
  let record: LiveManagedDownload
  let artifactURL: URL?
  var progress: Double?
  var saved: DownloadProgress?
  let onPlay: () -> Void
  let onCancel: () -> Void
  let onRetry: () -> Void
  let onRemove: () -> Void

  var body: some View {
    HStack(alignment: .top, spacing: LiveSpace.small) {
      HStack(alignment: .top, spacing: LiveSpace.small) {
        thumbnail
        VStack(alignment: .leading, spacing: LiveSpace.hair) {
          Text(record.title)
            .liveText(.strong)
            .lineLimit(2)
          if let channel = record.metadata?.uploaderName, !channel.isEmpty {
            Text(channel)
              .liveText(.detail)
              .foregroundStyle(.secondary)
              .lineLimit(1)
          }
          status
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .contentShape(Rectangle())
      .onTapGesture { if canPlay { onPlay() } }
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(canPlay ? .isButton : [])
      .accessibilityHint(canPlay ? (isAudio ? Text("Plays the audio offline") : Text("Plays the video offline")) : Text(""))
      .accessibilityAction(.default) { if canPlay { onPlay() } }

      actionsMenu
    }
    .swipeActions(edge: .trailing) {
      if record.state.canCancel {
        Button("Cancel", systemImage: "xmark", role: .destructive, action: onCancel)
      } else {
        Button("Delete", systemImage: "trash", role: .destructive, action: onRemove)
      }
    }
    .accessibilityIdentifier("live.download.\(record.id)")
  }

  private var thumbnail: some View {
    Color.clear
      .aspectRatio(16 / 9, contentMode: .fit)
      .overlay { LiveRemoteImage(url: record.metadata.flatMap { URL(string: $0.thumbnailURL) }) }
      .overlay { if canPlay { Color.black.opacity(0.25) } }
      .overlay {
        if canPlay {
          Image(systemName: isAudio ? "headphones" : "play.fill")
            .liveText(.title)
            .foregroundStyle(.black)
            .frame(width: 36, height: 36)
            .background(.white, in: Circle())
        }
      }
      .overlay(alignment: .bottomTrailing) {
        if let duration = LiveDownloadTexts.duration(record.metadata?.duration) {
          LiveThumbnailBadge(text: Text(verbatim: duration)).padding(LiveSpace.tight)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
      .frame(width: LiveVideoCardMetrics.rowPicture)
      .accessibilityHidden(true)
  }

  @ViewBuilder private var status: some View {
    switch record.state {
    case .ready:
      Text(LiveDownloadTexts.summary(record))
        .liveText(.detail)
        .foregroundStyle(.secondary)
    case .failed, .cancelled:
      Label(record.failureMessage ?? record.state.title, systemImage: record.state.systemImage)
        .liveText(.detail)
        .foregroundStyle(record.state == .failed ? Color.red : .secondary)
        .lineLimit(2)
    default:
      VStack(alignment: .leading, spacing: LiveSpace.hair) {
        if let progress {
          ProgressView(value: progress).tint(palette.accent)
        } else {
          ProgressView().controlSize(.small)
        }
        Text(LiveDownloadTexts.transfer(record, saved: saved))
          .liveText(.detail)
          .monospacedDigit()
          .foregroundStyle(.secondary)
        if let waiting = record.failureMessage, !waiting.isEmpty {
          Label(waiting, systemImage: "wifi.exclamationmark")
            .liveText(.detail)
            .foregroundStyle(.orange)
            .lineLimit(2)
        }
      }
      .padding(.top, 2)
    }
  }

  private var actionsMenu: some View {
    Menu {
      if canPlay {
        Button(isAudio ? "Listen" : "Watch", systemImage: isAudio ? "headphones" : "play", action: onPlay)
      }
      if let artifactURL {
        ShareLink(item: artifactURL) { Label("Share", systemImage: "square.and.arrow.up") }
      }
      if record.state.canRetry {
        Button("Retry", systemImage: "arrow.clockwise", action: onRetry)
      }
      if record.state.canCancel {
        Button("Cancel download", systemImage: "xmark", role: .destructive, action: onCancel)
      } else {
        Button("Delete", systemImage: "trash", role: .destructive, action: onRemove)
      }
    } label: {
      Image(systemName: "ellipsis")
        .font(.body.weight(.semibold))
        .foregroundStyle(.secondary)
        .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .accessibilityLabel(Text("More actions for \(record.title)"))
  }

  private var canPlay: Bool {
    record.state == .ready && artifactURL != nil && record.options.mode != LiveDownloadMode.thumbnail.rawValue
  }

  private var isAudio: Bool {
    record.options.mode == LiveDownloadMode.audio.rawValue
  }
}
