import SwiftUI

// What one comes here for: a value picked in one touch, always first.
extension LivePlayerOptionsSheet {
  @ViewBuilder var qualitySection: some View {
    let sources = LivePlaybackVideoCatalog.resolutionOptions(from: controller.availableVideoSources)
    if !sources.isEmpty, !controller.audioOnly {
      dial("Quality", value: controller.isAutomaticQuality ? controller.videoQualityLabel : nil) {
        LiveDial(
          values: [Int?.none] + sources.reversed().map { Optional($0.effectiveHeight) },
          selection: controller.isAutomaticQuality ? nil : controller.selectedVideoResolution,
          title: { height in
            sources.first { $0.effectiveHeight == height }.map { Text(verbatim: LivePlaybackVideoCatalog.qualityLabel(for: $0)) }
              ?? Text("Automatic")
          },
          onSelect: controller.selectVideoResolution
        )
        .accessibilityLabel(Text("Video quality"))
      }
    }
  }

  // A live plays at its own pace: there is nothing to speed up.
  @ViewBuilder var speedSection: some View {
    if !controller.isLiveStream {
      dial("Speed", value: nil) {
        LiveDial(
          values: Self.playbackRates,
          selection: controller.playbackRate,
          title: { $0 == 1 ? Text("Normal") : Text(verbatim: "\($0.formatted())×") },
          onSelect: controller.setPlaybackRate
        )
        .accessibilityLabel(Text("Speed"))
      }
    }
  }

  private func dial(_ title: LocalizedStringKey, value: String?, @ViewBuilder _ content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      HStack(alignment: .firstTextBaseline) {
        Text(title).liveText(.title)
        Spacer()
        if let value { Text(verbatim: value).liveText(.detail).foregroundStyle(.secondary) }
      }
      content()
    }
    .liveBareRow()
  }

  @ViewBuilder var subtitlesSection: some View {
    let languages = controller.availableSubtitles
    if !controller.isLiveStream {
      dial("Subtitles", value: languages.isEmpty ? String(localized: "None for this video") : nil) {
        LiveDial(
          values: [String?.none, ""] + (languages.count > Self.dialLanguages ? [] : languages.map { Optional($0.languageTag) }),
          selection: subtitleChoice,
          title: { tag in
            guard let tag else { return Text("Off") }
            return languages.first { $0.languageTag == tag }.map { Text(verbatim: $0.displayName) } ?? Text("Automatic")
          },
          onSelect: selectSubtitles
        )
        .accessibilityLabel(Text("Subtitles"))
        if languages.count > Self.dialLanguages {
          Picker("Subtitle language", selection: Binding(get: { subtitleChoice ?? "" }, set: selectSubtitles)) {
            Text("Automatic").tag("")
            ForEach(languages) { Text($0.displayName).tag($0.languageTag) }
          }
          .liveText(.text)
          .frame(minHeight: LiveTarget.minimum)
        }
      }
    }
  }

  // A language the video doesn't have falls back to the automatic choice, and the dial says so.
  private var subtitleChoice: String? {
    guard controller.subtitlesEnabled else { return nil }
    let wanted = controller.selectedSubtitleLanguage
    return controller.availableSubtitles.contains { $0.languageTag == wanted } ? wanted : ""
  }

  private func selectSubtitles(_ tag: String?) {
    if let tag { controller.selectSubtitleLanguage(tag) }
    if controller.subtitlesEnabled != (tag != nil) { controller.setSubtitlesEnabled(tag != nil) }
  }

  private static let dialLanguages = 6
  private static let playbackRates: [Float] = [0.25, 0.5, 0.75, 1, 1.25, 1.5, 2, 3, 4]
}
