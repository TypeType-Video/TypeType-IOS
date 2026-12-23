import SwiftUI

extension LivePlayerOptionsSheet {
  var tilesSection: some View {
    Section {
      LivePlayerTiles(controller: controller, coordinator: coordinator, cinemaMode: $cinemaMode, onPictureInPicture: pictureInPicture)
        .liveBareRow()
    }
  }

  @ViewBuilder var videoSection: some View {
    LiveSection {
      if controller.availableAudioSources.count > 1 {
        Picker(selection: binding(\.selectedAudioSourceID, setter: controller.selectAudioSource)) {
          Text("Default").tag(String?.none)
          ForEach(controller.availableAudioSources) { source in
            Text(Self.named(source.displayName)).tag(Optional(source.id))
          }
        } label: {
          LivePlayerOptionLabel("Audio track", icon: "waveform")
        }
        .tint(.secondary)
      }
      Picker(selection: binding(\.imageMode, setter: controller.setImageMode)) {
        ForEach(LivePlayerImageMode.allCases) { mode in
          Text(LocalizedStringKey(mode.title)).tag(mode)
        }
      } label: {
        LivePlayerOptionLabel("Image mode", icon: "aspectratio")
      }
      .tint(.secondary)
      NavigationLink {
        LivePlayerSponsorBlockOptionsView(controller: controller, editor: sponsorBlockEditor) { detent = .medium }
      } label: {
        LabeledContent {
          Text(LocalizedStringKey(LiveSponsorBlockMode(rawValue: controller.sponsorBlockMode)?.title ?? "Off"))
        } label: {
          LivePlayerOptionLabel("SponsorBlock", icon: "forward.end")
        }
      }
      .accessibilityIdentifier("live.player.options.sponsorblock")
      NavigationLink {
        Form { streamInformation }.liveGroupedList().navigationTitle("Stream information")
      } label: {
        LivePlayerOptionLabel("Stream information", icon: "info.circle")
      }
    }
  }

  private static func named(_ track: String) -> String {
    Bundle.main.localizedString(forKey: track, value: nil, table: nil)
  }

  private var streamInformation: some View {
    LiveSection {
      LabeledContent {
        Text(controller.transportLabel)
      } label: {
        LivePlayerOptionLabel("Delivery", icon: "antenna.radiowaves.left.and.right")
      }
      if let video = controller.preparation?.video {
        LabeledContent {
          Text([Self.named(video.displayName), video.codec].compactMap { $0 }.joined(separator: " · "))
        } label: {
          LivePlayerOptionLabel("Video", icon: "film")
        }
      }
      if let audio = controller.preparation?.audio {
        LabeledContent {
          Text([Self.named(audio.displayName), audio.codec].compactMap { $0 }.joined(separator: " · "))
        } label: {
          LivePlayerOptionLabel("Audio", icon: "speaker.wave.2")
        }
      }
    }
  }

  func binding<Value>(
    _ keyPath: KeyPath<LivePlayerController, Value>,
    setter: @escaping (Value) -> Void
  ) -> Binding<Value> {
    Binding(get: { controller[keyPath: keyPath] }, set: setter)
  }
}
