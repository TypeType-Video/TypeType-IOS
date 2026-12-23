import SwiftUI

extension LiveAuthenticatedAppView {
  // The player lies over the tabs, never above them in another window: it can shrink, grow and wait there without
  // changing place.
  var shell: some View {
    ZStack {
      Color.black.ignoresSafeArea()
      tabs
        .liveStage(stage) { LiveStageBackstage(pose: $0) }
        .accessibilityHidden(playbackCoordinator.presentation == .expanded)
      LivePlayerStageView(
        coordinator: playbackCoordinator, stage: stage, dependencies: coordinator.dependencies, tabBar: tabBarHeight
      )
    }
    // Bars, menus and closing buttons stay neutral: the accent is for the main action and for what is on.
    .tint(.primary)
    .environment(\.liveRouting, coordinator.dependencies)
    .environment(\.liveOpenTab) { coordinator.selectedTab = $0 }
    .environment(\.liveIsOffline, connectivityMonitor.status == .offline)
    .environment(\.liveThumbnailAnchors, coordinator.dependencies.thumbnailAnchors)
    .environment(\.liveMiniPlayerInset, playbackCoordinator.showsMiniPlayer ? LiveStageGeometry.barHeight + LiveStageGeometry.barInset : 0)
    .sheet(item: orphanRoute) { route in
      NavigationStack {
        LiveRouteView(route: route, dependencies: coordinator.dependencies)
          .toolbar {
            ToolbarItem(placement: .topBarLeading) {
              Button("Close", systemImage: "xmark") { orphanRoute.wrappedValue = nil }
            }
          }
      }
    }
    .fullScreenCover(isPresented: $presentsOfflineDownloads) { offlineDownloads }
    .onChange(of: playbackCoordinator.presentation) { _, shown in
      guard shown == .expanded else { return }
      // The player opens under a sheet: whatever covers it goes.
      presentsOfflineDownloads = false
      orphanRoute.wrappedValue = nil
    }
  }

  private var orphanRoute: Binding<LiveRoute?> {
    let router = coordinator.dependencies.linkRouter
    return Binding(get: { router.orphan }, set: { router.orphan = $0 })
  }

  private var offlineDownloads: some View {
    NavigationStack {
      LiveDownloadsView(
        dependencies: coordinator.dependencies,
        center: downloadCenter
      )
      .navigationTitle("Downloads")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Close", systemImage: "xmark") {
            presentsOfflineDownloads = false
          }
        }
      }
    }
  }
}
