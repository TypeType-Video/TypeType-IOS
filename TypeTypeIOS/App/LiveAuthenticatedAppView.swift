import SwiftUI

struct LiveAuthenticatedAppView: View {
  @Environment(\.themePalette) var palette
  @ObservedObject var coordinator: RootCoordinator
  @ObservedObject var serviceSelection: LiveServiceSelection
  @ObservedObject var notificationCenter: LiveNotificationCenter
  @ObservedObject var downloadCenter: LiveDownloadCenter
  @ObservedObject var playbackCoordinator: LivePlaybackCoordinator
  @ObservedObject var connectivityMonitor: LiveConnectivityMonitor
  var selectedTab: Binding<LiveAuthenticatedTab> {
    Binding(
      get: { coordinator.selectedTab },
      set: { newValue in
        // TabView writes the binding even when the active tab is tapped again; that re-tap means back to this tab's
        // input.
        if newValue == coordinator.selectedTab {
          coordinator.handleTabReselection(newValue)
        } else {
          coordinator.selectedTab = newValue
        }
      }
    )
  }
  @State var librarySection: LiveLibrarySection?
  @StateObject var libraryLayout: LiveLibraryLayoutStore
  @State var didApplyDefaultLandingPage = false
  @State var restoredLastPage = false
  @State var stage = LivePlayerStage()
  @State var tabBarHeight: CGFloat = 83
  @ObservedObject var linkRouter: LiveLinkRouter
  @State var lastScenePhase: ScenePhase = .active
  @State var presentsOfflineDownloads = false
  @State var observedConnectivityOutage = false
  @State var returns = 0
  @StateObject var remoteDevices = LiveRemoteDevicesModel()
  @Environment(\.scenePhase) var scenePhase
  @Environment(\.horizontalSizeClass) var horizontalSizeClass

  init(coordinator: RootCoordinator) {
    self.coordinator = coordinator
    _libraryLayout = StateObject(wrappedValue: coordinator.dependencies.makeLibraryLayoutStore())
    serviceSelection = coordinator.dependencies.serviceSelection
    notificationCenter = coordinator.dependencies.notificationCenter
    downloadCenter = coordinator.dependencies.downloadCenter
    playbackCoordinator = coordinator.dependencies.playbackCoordinator
    connectivityMonitor = coordinator.dependencies.connectivityMonitor
    linkRouter = coordinator.dependencies.linkRouter
  }

  var body: some View {
    // Stacked, not inset: a line that comes in above a page already open would cover its title.
    VStack(spacing: 0) { connectivityBanner; shell }
      .liveMotion(.natural, value: showsConnectivityBanner)
      .environment(\.liveReturns, returns)
      .modifier(LiveServerStatusOverlay(
        monitor: coordinator.dependencies.serverStatus, active: scenePhase == .active,
        isCovered: showsConnectivityBanner, onBack: reconnect
      ))
      .onChange(of: scenePhase) { _, phase in handlePictureInPicture(for: phase) }
      .environment(\.livePrewarm) { video in
        coordinator.dependencies.playbackPrewarmer?.prewarm(video)
      }
      .environment(\.liveSettledPrefetch, coordinator.dependencies.playbackPrewarmer?.settledCards)
      .environment(\.liveRemoteDevices, remoteDevices)
      .task(id: "\(coordinator.identityScopeID)|\(scenePhase == .active)") { await followRemoteDevices() }
      .onAppear(perform: restoreLastPage)
      .onChange(of: coordinator.selectedTab) { rememberPage() }
      .onChange(of: librarySection) { rememberPage() }
      .onChange(of: scenePhase) { _, phase in if phase != .active { rememberPage() } }
      .task { await startSession() }
      .onDisappear { notificationCenter.stopPolling() }
      .task(id: coordinator.identityScopeID) { await downloadCenter.activate() }
      .task { await playbackCoordinator.restoreIfNeeded() }
      .task { presentPendingIncomingMediaLink() }
      .task { openDownloadsForDebugLaunch() }
      .onChange(of: coordinator.pendingIncomingURL) { presentPendingIncomingMediaLink() }
      .task { await reportActivityWhileVisible() }
      .onChange(of: scenePhase) { handleScenePhaseChange() }
      .onChange(of: connectivityMonitor.status) { handleConnectivityChange() }
      .alert("Video service", isPresented: serviceErrorBinding) {
        Button("OK") { serviceSelection.dismissError() }
      } message: {
        Text(serviceSelection.errorMessage ?? String(localized: "The default service could not be updated."))
      }
      .modifier(LiveExternalLinks(router: linkRouter, isInFront: playbackCoordinator.presentation != .expanded))
      .modifier(LiveSettingsPresentation(coordinator: coordinator))
      .modifier(LiveLibraryLayoutSync(layout: libraryLayout, section: $librarySection))
      .accessibilityIdentifier("live.authenticated.shell")
  }
}
