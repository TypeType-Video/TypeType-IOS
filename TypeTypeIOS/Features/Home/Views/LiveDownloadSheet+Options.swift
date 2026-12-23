import SwiftUI

extension LiveDownloadSheet {
  var options: some View {
    Group {
      typePicker
        .liveBareRow()
      LiveSection {
        switch viewModel.mode {
        case .video:
          menuRow("Quality", icon: "sparkles.tv", selection: $viewModel.quality,
                  values: viewModel.videoQualities.options.map { ($0.value, $0.name) })
            .accessibilityIdentifier("live.download.quality")
          if viewModel.videoQualities.hidesUnplayableHigherQualities {
            Text("Higher qualities use a video format this device cannot play.")
              .liveText(.detail)
              .foregroundStyle(.secondary)
          }
        case .thumbnail:
          menuRow("Format", icon: "photo", selection: $viewModel.format,
                  values: [("jpg", "JPEG"), ("png", "PNG"), ("webp", "WebP")])
        case .audio:
          LivePlayerOptionLabel("Best audio quality", icon: "waveform")
        }
        if viewModel.mode != .thumbnail {
          LabeledContent {
            if let bytes = estimatedBytes {
              Text("About \(LiveDownloadTexts.size(bytes))")
            } else if stream == nil {
              ProgressView().controlSize(.small)
            } else {
              Text("Unknown")
            }
          } label: {
            LivePlayerOptionLabel("Size", icon: "internaldrive")
          }
          .accessibilityElement(children: .combine)
        }
        if viewModel.mode != .thumbnail {
          Toggle(isOn: $viewModel.includesSubtitles) {
            LivePlayerOptionLabel("Subtitles", icon: "captions.bubble")
          }
          if viewModel.includesSubtitles {
            menuRow("Subtitle language", icon: "globe", selection: $viewModel.subtitleLanguage,
                    values: LiveLanguageOptions.codes.map { ($0, LiveLanguageOptions.nativeName(of: $0)) })
          }
        }
      }
    }
  }

  private var estimatedBytes: Int64? {
    stream.flatMap {
      LiveDownloadSizeEstimate.bytes(
        for: $0,
        mode: viewModel.mode,
        quality: viewModel.quality,
        videoCodecPrefix: viewModel.selectedVideoQuality?.codecPrefix ?? "avc1"
      )
    }
  }

  private var typePicker: some View {
    HStack(spacing: LiveSpace.small) {
      typeTile(.video, title: "Video", icon: "film")
      typeTile(.audio, title: "Audio", icon: "music.note")
      typeTile(.thumbnail, title: "Image", icon: "photo")
    }
    .accessibilityIdentifier("live.download.type")
  }

  private func typeTile(_ mode: LiveDownloadMode, title: LocalizedStringKey, icon: String) -> some View {
    let selected = viewModel.mode == mode
    return Button {
      viewModel.mode = mode
    } label: {
      VStack(spacing: LiveSpace.tight) {
        Image(systemName: icon)
          .font(.title3)
        Text(title)
          .liveText(.strong)
      }
      .foregroundStyle(selected ? palette.background : .primary)
      .lineLimit(1)
      .minimumScaleFactor(0.6)
      .padding(.vertical, LiveSpace.tight)
      .frame(maxWidth: .infinity, minHeight: 72)
      .background(
        selected ? Color.primary : palette.rowBackground,
        in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous)
      )
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(selected ? .isSelected : [])
  }

  private func menuRow(
    _ title: LocalizedStringKey,
    icon: String,
    selection: Binding<String>,
    values: [(String, String)]
  ) -> some View {
    LiveValueRow {
      LivePlayerOptionLabel(title, icon: icon)
    } value: {
      Menu {
        Picker(selection: selection) {
          ForEach(values, id: \.0) { value in
            Text(verbatim: value.1).tag(value.0)
          }
        } label: {
          EmptyView()
        }
        .pickerStyle(.inline)
      } label: {
        HStack(spacing: LiveSpace.hair) {
          Text(verbatim: values.first { $0.0 == selection.wrappedValue }?.1 ?? selection.wrappedValue)
          Image(systemName: "chevron.up.chevron.down")
            .liveText(.detail).fontWeight(.semibold)
        }
        .fixedSize()
      }
      .tint(.secondary)
      .accessibilityLabel(Text(title))
    }
  }
}
