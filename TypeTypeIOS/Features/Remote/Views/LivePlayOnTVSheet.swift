import SwiftUI

// Offered as soon as the instance has a remote, even without a TV: the sheet says how to make one appear.
struct LivePlayOnTVButton: View {
  let video: LiveVideoItem
  let action: () -> Void
  @Environment(\.liveRemoteDevices) private var devices

  var body: some View {
    if let devices, video.url.hasPrefix("http") {
      LivePlayOnTVButtonContent(model: devices, action: action)
    }
  }
}

private struct LivePlayOnTVButtonContent: View {
  @ObservedObject var model: LiveRemoteDevicesModel
  let action: () -> Void

  var body: some View {
    if model.isListed {
      Button("Play on TV", systemImage: "tv", action: action)
        .accessibilityIdentifier("live.remote.play-on-tv")
    }
  }
}

struct LivePlayOnTVSheet: View {
  let video: LiveVideoItem
  let toasts: LiveToastCenter
  // The player of this video, when one is open: it hands the video over instead of only sending it.
  var player: LivePlayerController?
  var onPlayed: () -> Void = {}
  @Environment(\.liveRemoteDevices) private var devices

  var body: some View {
    if let devices {
      LivePlayOnTVList(model: devices, video: video, toasts: toasts, player: player, onPlayed: onPlayed)
    }
  }
}

private struct LivePlayOnTVList: View {
  static let refreshInterval: Duration = .seconds(5)

  @ObservedObject var model: LiveRemoteDevicesModel
  let video: LiveVideoItem
  let toasts: LiveToastCenter
  let player: LivePlayerController?
  let onPlayed: () -> Void
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      List {
        if !model.devices.isEmpty {
          LiveSection {
            ForEach(model.devices) { row($0) }
          } footer: {
            Text("Is a TV missing? Open TypeType on it, or turn on “Open from another screen” there, in Settings, Phone remote.")
          }
        }
      }
      .liveGroupedList()
      .overlay {
        if model.devices.isEmpty {
          LivePageNotice(
            .empty, title: "No TV found",
            message: Text("Open TypeType on a TV signed in to this account, or turn on “Open from another screen” there, in Settings, Phone remote."),
            actionTitle: "Refresh"
          ) { Task { await model.refresh() } }
        }
      }
      .navigationTitle("Play on TV")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      }
    }
    .presentationDetents([.medium, .large])
    .task {
      while !Task.isCancelled {
        await model.refresh()
        try? await Task.sleep(for: Self.refreshInterval)
      }
    }
    .accessibilityIdentifier("live.remote.choose-tv")
  }

  private func row(_ device: LiveRemoteState) -> some View {
    HStack(spacing: LiveSpace.tight) {
      Button { play(on: device) } label: {
        LiveRemoteDeviceLabel(device: device).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
      }
      .accessibilityIdentifier("live.remote.tv.\(device.deviceID)")
      if device.screen != .standby {
        Menu {
          Button("Play next", systemImage: "text.insert") { send(.playNext, to: device) }
          Button("Add to queue", systemImage: "text.badge.plus") { send(.queue, to: device) }
        } label: {
          Image(systemName: "ellipsis").frame(width: LiveTarget.minimum, height: LiveTarget.minimum).contentShape(Rectangle())
        }
        .accessibilityLabel(Text("More actions for \(device.name)"))
      }
    }
    .buttonStyle(.borderless)
    .tint(.primary)
  }

  private func play(on device: LiveRemoteState) {
    guard let player, let service = model.service, let streams = model.streams else { return send(.play, to: device) }
    dismiss()
    player.handOver(to: device, service: service, streams: streams, toasts: toasts)
  }

  private func send(_ delivery: LiveTVDelivery, to device: LiveRemoteState) {
    dismiss()
    Task {
      switch await model.send(video, as: delivery, to: device) {
      case .success:
        toasts.show(message(for: delivery, on: device), detail: device.name)
        if delivery == .play { onPlayed() }
      case .failure(.offline):
        toasts.show(String(localized: "This TV is no longer online."), detail: device.name, tone: .failure)
      case .failure:
        toasts.show(String(localized: "The TV did not take the video."), detail: device.name, tone: .failure)
      }
    }
  }

  private func message(for delivery: LiveTVDelivery, on device: LiveRemoteState) -> String {
    switch delivery {
    case .play: device.screen == .standby ? String(localized: "Opening on the TV") : String(localized: "Playing on the TV")
    case .playNext: String(localized: "Playing next on the TV")
    case .queue: String(localized: "Added to the TV queue")
    }
  }
}
