import SwiftUI

struct LiveStageScene: View {
  let video: LiveVideoItem
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var coordinator: LivePlaybackCoordinator
  @ObservedObject var chrome: LiveStageChrome
  let stage: LivePlayerStage
  let dependencies: AppDependencies
  let frame: LiveStageGeometry
  @Binding var cinemaMode: Bool
  @StateObject private var scrub = LiveScrub()
  @StateObject private var light = LiveWatchLight()
  @StateObject var twitchChat = LiveTwitchWatchChat()
  @AppStorage(LiveTwitchSideChat.storageKey) var showsSideChat = true
  @State private var litGeometry: LiveStageGeometry?
  @State private var poster: URL?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.verticalSizeClass) private var verticalSizeClass

  var body: some View {
    let geometry = resolvedGeometry
    // The page keeps its upright shape while the picture is alone on screen: its place in the list is not lost.
    let page = geometry.isFullscreen ? litGeometry ?? geometry : geometry
    let isMini = coordinator.presentation == .mini
    ZStack(alignment: .topLeading) {
      LiveRoom(light: light, videoFrame: page.pageVideo, isSplit: page.sideColumn > 0)
      .liveStage(stage) { LiveStageSheetPlacement(pose: $0, geometry: geometry.leaving(stage.origin)) }
      .allowsHitTesting(!isMini)

      LiveWatchPage(
        video: video, dependencies: dependencies, controller: controller, geometry: page, light: light, scrub: scrub,
        twitchChat: twitchChat, isAway: isMini, isCovered: geometry.isFullscreen
      )
      .frame(width: page.size.width, height: page.size.height)
      .liveStage(stage) { LiveStagePagePlacement(pose: $0, geometry: geometry.leaving(stage.origin)) }
      .allowsHitTesting(!isMini && !geometry.isFullscreen)
      .accessibilityHidden(isMini || geometry.isFullscreen)

      Color.black
        .liveStage(stage) { LiveStageDarkness(pose: $0) }
        .allowsHitTesting(false)

      sideChat(in: geometry)

      LiveMiniPlayerBar(
        controller: controller, video: video, geometry: geometry, onExpand: expand, onClose: coordinator.close
      )
      .liveStage(stage) { LiveStageBarPlacement(pose: $0, geometry: geometry.leaving(stage.origin)) }
      .allowsHitTesting(isMini)
      .accessibilityHidden(!isMini)

      LivePlayerView(
        controller: controller,
        coordinator: coordinator,
        scrub: scrub,
        light: light,
        dependencies: dependencies,
        posterURL: poster,
        cinemaMode: $cinemaMode,
        isMini: isMini,
        sideInset: geometry.sideChat > 0 ? 0 : geometry.side,
        isQuiet: chrome.isQuiet || isMini,
        sideChat: sideChatToggle,
        onMinimize: { coordinator.minimize() },
        onOpenLink: { dependencies.linkRouter.open($0) }
      )
      .liveStage(stage) { LiveStageVideoPlacement(pose: $0, geometry: geometry.leaving(stage.origin), stage: stage) }
      .allowsHitTesting(!isMini)
      .accessibilityHidden(isMini)
    }
    .modifier(LiveStageDrop(stage: stage))
    .background {
      if !isMini {
        LiveStageShortcuts(controller: controller, scrub: scrub, isFullscreen: geometry.isFullscreen) { coordinator.minimize() }
      }
    }
    // The system window plays from this same player: it stays mounted, out of sight.
    .opacity(isAway ? 0 : 1)
    .allowsHitTesting(!isAway)
    .accessibilityHidden(isAway)
    .animation(LiveMotion.natural.animation(reduced: reduceMotion), value: controller.pageAspectRatio)
    .animation(LiveMotion.natural.animation(reduced: reduceMotion), value: showsSideChat)
    .task(id: controller.stream?.isLive) {
      await twitchChat.run(
        for: video.resolving(with: controller.stream), isLive: controller.stream?.isLive == true, dependencies: dependencies
      )
    }
    .onChange(of: geometry, initial: true) { _, value in
      stage.geometry = value
      if !value.isFullscreen { litGeometry = value }
    }
    .onChange(of: geometry.isFullscreen) { _, dark in stage.dim(dark, reduced: reduceMotion) }
    .onChange(of: resolvedPoster, initial: true) { _, value in
      // The first picture stays: a signed address of the same one would blink.
      if poster == nil { poster = value }
    }
    .task(id: LiveWatchLight.Source(controller: controller, poster: poster, isLit: !isMini && !geometry.isFullscreen)) {
      await light.follow(controller, poster: poster, isLit: !isMini && !geometry.isFullscreen, still: reduceMotion, pipeline: dependencies.imagePipeline)
    }
    .onChange(of: geometry.isFullscreen, initial: true) { _, full in chrome.fillsScreen = full }
    .onAppear { stage.scrub = scrub }
    .onDisappear { chrome.fillsScreen = false }
    .liveStartupProbe(controller.lastStartupMilliseconds)
    .environment(\.liveWatchExtrasEnabled, controller.extrasReleased)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(isMini ? [] : .isModal)
    .accessibilityAction(.escape) {
      if scrub.showsScenes { scrub.showScenes(false) } else if !isMini { coordinator.minimize() }
    }
  }

  private var isAway: Bool { coordinator.presentation == .mini && !coordinator.showsMiniPlayer }

  private var resolvedGeometry: LiveStageGeometry {
    var geometry = frame
    // Read here, where the player is observed: on an iPad nothing else changes with full screen.
    geometry.isFullscreen = controller.showsFullscreenLayout(verticalSizeClass: verticalSizeClass)
    geometry.sideChat = sideChat(isFullscreen: geometry.isFullscreen)
    geometry.hasTimeline = !video.isTwitchChannel
    let shape = video.twitchLink == nil ? controller.pageAspectRatio : LivePlayerPageAspect.standard
    geometry.aspectRatio = LivePlayerPageAspect.fitted(shape, wide: frame.isWide)
    if video.twitchLink != nil, frame.isWide { geometry.sideColumn = LiveTwitchWatchPage.chatColumnWidth }
    return geometry
  }

  private var resolvedPoster: URL? {
    dependencies.deArrowStore.branding(for: video).thumbnailURL ?? controller.stream.flatMap { URL(string: $0.thumbnailURL) }
  }

  private func expand() {
    coordinator.expand()
  }
}

extension LiveStageGeometry {
  func leaving(_ origin: CGRect?) -> LiveStageGeometry {
    var copy = self
    copy.origin = origin
    return copy
  }
}

private struct LiveStageFollow<Part: LiveStagePart>: ViewModifier {
  @ObservedObject var stage: LivePlayerStage
  let part: (LiveStagePose) -> Part

  func body(content: Content) -> some View {
    content.modifier(part(stage.pose))
  }
}

private struct LiveStageDrop: ViewModifier {
  @ObservedObject var stage: LivePlayerStage

  func body(content: Content) -> some View {
    content
      .offset(y: stage.drop)
      .opacity(Double(1 - (stage.drop / 160).unit) * stage.veil)
  }
}

extension View {
  func liveStage<Part: LiveStagePart>(_ stage: LivePlayerStage, _ part: @escaping (LiveStagePose) -> Part) -> some View {
    modifier(LiveStageFollow(stage: stage, part: part))
  }
}
