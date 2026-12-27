import SwiftUI

// Lies over the tabs for as long as something plays. The player inside never leaves this place, so its picture and
// sound go on from one size to the next.
struct LivePlayerStageView: View {
  @ObservedObject var coordinator: LivePlaybackCoordinator
  let stage: LivePlayerStage
  let dependencies: AppDependencies
  let tabBar: CGFloat
  @State private var gesture: LiveStageGesture?
  @StateObject private var camera = LiveCameraSide()
  @AppStorage("typetype.player.cinema-mode") private var cinemaMode = true
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.verticalSizeClass) private var verticalSizeClass
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.liveThumbnailAnchors) private var anchors

  var body: some View {
    GeometryReader { proxy in
      let insets = proxy.safeAreaInsets
      let size = CGSize(
        width: proxy.size.width + insets.leading + insets.trailing, height: proxy.size.height + insets.top + insets.bottom
      )
      ZStack(alignment: .topLeading) {
        if let video = coordinator.currentVideo, let controller = coordinator.controller, !coordinator.isSetAside {
          LiveStageScene(
            video: video,
            controller: controller,
            coordinator: coordinator,
            chrome: stage.chrome,
            stage: stage,
            dependencies: dependencies,
            frame: frame(size: size, insets: insets),
            cinemaMode: $cinemaMode
          )
          .id(ObjectIdentifier(controller))
          .transition(.asymmetric(insertion: .identity, removal: .opacity.combined(with: .offset(y: reduceMotion ? 0 : 90))))
        }
      }
      .frame(width: size.width, height: size.height, alignment: .topLeading)
      .ignoresSafeArea()
    }
    .ignoresSafeArea(.keyboard)
    .background { LiveStageTouches(gesture: gesture) }
    .modifier(LiveStageSystemBars(chrome: stage.chrome))
    .animation(LiveMotion.natural.animation(reduced: reduceMotion), value: coordinator.hasActivePlayback)
    .onAppear {
      camera.follow()
      guard gesture == nil else { return }
      let made = LiveStageGesture(stage: stage)
      made.coordinator = coordinator
      gesture = made
      if coordinator.presentation == .expanded { stage.open(from: nil, reduced: true) }
    }
    .onChange(of: LiveStageShown(coordinator)) { old, new in follow(from: old, to: new) }
  }

  private func frame(size: CGSize, insets: EdgeInsets) -> LiveStageGeometry {
    let isWide = horizontalSizeClass == .regular && verticalSizeClass == .regular
    return LiveStageGeometry(
      size: size,
      top: insets.top,
      bottom: insets.bottom,
      side: max(insets.leading, insets.trailing),
      tabBar: tabBar,
      sideColumn: isWide && size.width >= 1_000 ? 380 : 0,
      inset: cinemaMode ? 0 : LiveSpace.regular,
      isWide: isWide,
      cameraLeads: camera.leads
    )
  }

  private func follow(from old: LiveStageShown, to new: LiveStageShown) {
    switch new.presentation {
    case .hidden:
      stage.leave(reduced: reduceMotion)
    case .mini:
      // The gesture already sent the player down with the speed of the finger.
      guard stage.pose.dock != 1 else { return }
      stage.settle(docked: true, reduced: reduceMotion || old.presentation == .hidden)
    case .expanded:
      UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
      let changesVideo = old.url != new.url
      if old.presentation == .expanded { return }
      if coordinator.controller?.pictureInPicture.isEngaged == true || coordinator.controller?.pictureInPicture.isRestoring == true {
        // The system lands its window on the player: a moving one would be missed.
        stage.open(from: nil, reduced: true)
      } else if old.presentation == .hidden || changesVideo {
        stage.open(from: new.url.flatMap { anchors?.frame(for: $0) }, reduced: reduceMotion)
      } else if stage.pose.dock != 0 || stage.pose.flight != 1 {
        stage.settle(docked: false, reduced: reduceMotion)
      }
    }
  }
}

// Asked from the scene itself, the status bar stays hidden once the scene is gone.
private struct LiveStageSystemBars: ViewModifier {
  @ObservedObject var chrome: LiveStageChrome

  func body(content: Content) -> some View {
    content
      .statusBarHidden(chrome.fillsScreen)
      .persistentSystemOverlays(chrome.fillsScreen ? .hidden : .automatic)
  }
}

private struct LiveStageShown: Equatable {
  let presentation: LivePlaybackCoordinator.Presentation
  let url: String?

  @MainActor init(_ coordinator: LivePlaybackCoordinator) {
    presentation = coordinator.presentation
    url = coordinator.currentVideo?.url
  }
}

private struct LiveStageTouches: UIViewRepresentable {
  let gesture: LiveStageGesture?

  func makeUIView(context: Context) -> TouchesView {
    let view = TouchesView()
    view.isUserInteractionEnabled = false
    return view
  }

  func updateUIView(_ view: TouchesView, context: Context) {
    view.gesture = gesture
    view.attach()
  }

  final class TouchesView: UIView {
    var gesture: LiveStageGesture?

    override func didMoveToWindow() {
      super.didMoveToWindow()
      attach()
    }

    func attach() {
      guard let root = window?.rootViewController?.view else {
        gesture?.detach()
        return
      }
      gesture?.attach(to: root)
    }
  }
}
