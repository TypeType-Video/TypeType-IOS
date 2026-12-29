import SwiftUI

struct LiveRemoteControllerView: View {
  @Environment(\.themePalette) private var palette
  @StateObject private var model: LiveRemoteControlModel
  @AppStorage("live.remote.pad-style") private var padStyle = LiveRemotePadStyle.buttons.rawValue
  @State private var search = ""
  @State private var renaming = false
  @State private var draftName = ""

  init(device: LiveRemoteState, service: LiveRemoteServiceProtocol, streams: LiveRemoteStreams) {
    _model = StateObject(wrappedValue: LiveRemoteControlModel(device: device, service: service, streams: streams))
  }

  var body: some View {
    ScrollView {
      VStack(spacing: LiveSpace.wide) {
        if let problem = model.problem { LiveRemoteProblemBanner(problem: problem) { model.dismissProblem() } }
        screenLine
        if model.state.screen == .player, let video = model.state.video {
          LiveRemoteNowPlaying(model: model, video: video)
        }
        pad
        navigationRow
        searchField
        volumeRow
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.vertical, LiveSpace.regular)
      .frame(maxWidth: 520)
      .frame(maxWidth: .infinity)
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .navigationTitle(Text(verbatim: model.state.name))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button { draftName = model.state.name; renaming = true } label: { Image(systemName: "pencil") }
          .accessibilityLabel(Text("Rename the TV"))
      }
    }
    .alert("Rename the TV", isPresented: $renaming) {
      TextField("TV name", text: $draftName)
      Button("Save") {
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { model.send(.rename(String(name.prefix(40)))) }
      }
      Button("Cancel", role: .cancel) {}
    }
    .sensoryFeedback(.impact(weight: .light), trigger: model.presses)
    .task { await model.follow() }
    .accessibilityIdentifier("live.remote.controller")
  }

  private var screenLine: some View {
    Label { Text(Self.screenTitle(model.state.screen)) } icon: {
      Image(systemName: model.isAppleTV ? "appletv" : "tv")
    }
    .liveText(.strong)
    .foregroundStyle(.secondary)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  @ViewBuilder
  private var pad: some View {
    if model.takesArrows {
      VStack(spacing: LiveSpace.small) {
        Picker("Pad", selection: $padStyle) {
          Text("Buttons").tag(LiveRemotePadStyle.buttons.rawValue)
          Text("Touch").tag(LiveRemotePadStyle.touch.rawValue)
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 260)
        LiveRemotePad(style: LiveRemotePadStyle(rawValue: padStyle) ?? .buttons) { model.send(.key($0)) }
      }
    } else {
      Label {
        Text("To move through the Apple TV menus, use the Apple TV Remote in Control Center. Here you can search, open a video and control playback.")
      } icon: {
        Image(systemName: "appletv.fill")
      }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .padding(LiveSpace.regular)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(palette.rowBackground, in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
      .accessibilityIdentifier("live.remote.appletv-note")
    }
  }

  private var navigationRow: some View {
    HStack(spacing: LiveSpace.small) {
      wideButton("chevron.backward", Text("Back"), key: .back)
      wideButton("house", Text("Home"), key: .home)
    }
  }

  private var searchField: some View {
    HStack(spacing: LiveSpace.small) {
      Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
      TextField("Search or paste a link", text: $search)
        .submitLabel(.search)
        .onSubmit {
          let text = search.trimmingCharacters(in: .whitespacesAndNewlines)
          guard !text.isEmpty else { return }
          model.send(.text(String(text.prefix(200))))
          if text.contains("://") { search = "" }
        }
        .accessibilityIdentifier("live.remote.search")
    }
    .padding(LiveSpace.small)
    .background(palette.rowBackground, in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
  }

  private var volumeRow: some View {
    HStack(spacing: LiveSpace.small) {
      wideButton("speaker.minus", Text("Volume down"), key: .volumeDown, compact: true)
      wideButton("speaker.slash", Text("Mute"), key: .mute, compact: true)
      wideButton("speaker.plus", Text("Volume up"), key: .volumeUp, compact: true)
    }
  }

  private func wideButton(_ symbol: String, _ label: Text, key: LiveRemoteKey, compact: Bool = false) -> some View {
    Button { model.send(.key(key)) } label: {
      Group {
        if compact {
          Image(systemName: symbol)
        } else {
          ViewThatFits(in: .horizontal) {
            Label { label } icon: { Image(systemName: symbol) }
            VStack(spacing: LiveSpace.hair) {
              Image(systemName: symbol)
              label.liveText(.detail).fontWeight(.semibold)
            }
          }
        }
      }
      .font(.body.weight(.semibold))
      .lineLimit(1)
      .minimumScaleFactor(0.6)
      .padding(.horizontal, LiveSpace.tight)
      .padding(.vertical, LiveSpace.tight)
      .frame(maxWidth: .infinity, minHeight: 50)
      .background(palette.rowBackground, in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
    .accessibilityIdentifier("live.remote.key.\(key.rawValue)")
  }

  static func screenTitle(_ screen: LiveRemoteScreen) -> LocalizedStringKey {
    switch screen {
    case .home: "On Home"
    case .browse: "Browsing"
    case .search: "On Search"
    case .detail: "On a video page"
    case .player: "Playing"
    case .settings: "In Settings"
    case .screensaver: "Screensaver"
    case .standby: "Closed, will open by itself"
    }
  }
}
