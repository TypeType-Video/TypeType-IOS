import SwiftUI

struct LiveSettingsDestination: View {
  let page: LiveSettingsPage
  @ObservedObject var coordinator: RootCoordinator
  @ObservedObject var viewModel: LiveSettingsViewModel
  @ObservedObject var preferences: LiveAppPreferencesStore

  var body: some View {
    let dependencies = coordinator.dependencies
    switch page {
    case .accounts:
      LiveSettingsAccountsView(coordinator: coordinator)
    case .appearance:
      LiveSettingsAppearanceView(viewModel: viewModel, preferences: preferences)
    case .player:
      LiveSettingsPlayerView(
        viewModel: viewModel,
        preferences: preferences,
        profileService: dependencies.profileService,
        canUploadIcon: coordinator.currentUser.map { !$0.id.hasPrefix("guest:") } ?? false,
        sponsorBlock: dependencies.accountSponsorBlockService
      )
    case .notifications:
      LiveNotificationSettingsView(dependencies: dependencies)
    case .content:
      LiveSettingsContentView(dependencies: dependencies, viewModel: viewModel)
    case .algorithm:
      if let recommender = dependencies.recommenderService {
        LiveAlgorithmView(service: recommender, feedback: dependencies.recommenderFeedbackService)
      }
    case .focus:
      if let focus = dependencies.focusService {
        LiveFocusSettingsView(service: focus, subscriptions: dependencies.subscriptionsService)
      }
    case .rss:
      if let feeds = dependencies.rssFeedService {
        LiveRssFeedsView(feedService: feeds, subscriptionsService: dependencies.subscriptionsService)
      }
    case .downloads:
      LiveDownloadsView(
        dependencies: dependencies,
        center: dependencies.downloadCenter
      )
      .navigationTitle("Downloads")
      .navigationBarTitleDisplayMode(.inline)
    case .data:
      LivePortabilityView(service: dependencies.portabilityService, importService: dependencies.importService)
    case .privacy:
      LiveSettingsPrivacyView(dependencies: dependencies, viewModel: viewModel)
    case .blocked:
      LiveContentControlsView(
        service: dependencies.contentControlsService,
        canCreateGlobal: coordinator.currentUser?.role != .user,
        hiddenVideos: dependencies.hiddenVideos
      )
    case .plugins:
      LiveAccountPluginsView(model: dependencies.accountPlugins)
    case .api:
      if let presence = dependencies.presenceService { LivePresenceKeysView(service: presence) }
    case .diagnostics:
      LiveDiagnosticsView(
        store: dependencies.diagnosticsStore,
        crashReports: dependencies.crashReports,
        scopeProvider: { dependencies.diagnosticScope() }
      )
    case .about:
      LiveAboutView(coordinator: coordinator, versionService: dependencies.versionService)
    case .report:
      LiveReportIssueView(service: dependencies.bugReportsService)
    case .admin:
      if let user = coordinator.currentUser {
        LiveAdminConsoleView(dependencies: dependencies, currentUserID: user.id)
      }
    case .reports:
      LiveAdminBugReportsView(
        service: dependencies.bugReportsService, canCreateGitHubIssue: coordinator.currentUser?.role == .admin
      )
    }
  }
}

struct LiveSettingsPageLabel: View {
  let page: LiveSettingsPage
  @ObservedObject var downloads: LiveDownloadCenter

  var body: some View {
    LiveSettingsRowLabel(
      title: page.title,
      subtitle: page.subtitle,
      icon: page.icon,
      value: page == .downloads && downloads.storageUsage > 0
        ? ByteCountFormatter.string(fromByteCount: downloads.storageUsage, countStyle: .file)
        : nil,
      badge: page == .downloads ? downloads.activeCount : 0,
      tint: page.tint
    )
  }
}

extension LiveSettingsPage {
  // The server answers a guest with a refusal on these.
  var needsAccount: Bool {
    switch self {
    case .notifications, .algorithm, .focus, .rss, .data, .plugins, .api, .report, .admin, .reports: true
    default: false
    }
  }

  // One fixed colour per page so rows are found by colour, as in the system Settings app. Not theme driven on purpose:
  // the tile carries a white glyph, so it needs a saturated fill in every theme.
  var tint: Color {
    switch self {
    case .accounts: Color(red: 0.47, green: 0.52, blue: 0.58)
    case .appearance: Color(red: 0.69, green: 0.38, blue: 0.95)
    case .player: Color(red: 0.18, green: 0.56, blue: 0.82)
    case .notifications: Color(red: 0.94, green: 0.36, blue: 0.18)
    case .content: Color(red: 0.49, green: 0.42, blue: 0.95)
    case .algorithm: Color(red: 0.80, green: 0.50, blue: 0.02)
    case .focus: Color(red: 0.05, green: 0.60, blue: 0.66)
    case .rss: Color(red: 0.90, green: 0.42, blue: 0.08)
    case .downloads: Color(red: 0.10, green: 0.62, blue: 0.43)
    case .data: Color(red: 0.36, green: 0.45, blue: 0.85)
    case .privacy: Color(red: 0.25, green: 0.47, blue: 0.95)
    case .blocked: Color(red: 0.95, green: 0.28, blue: 0.31)
    case .plugins: Color(red: 0.78, green: 0.30, blue: 0.62)
    case .api: Color(red: 0.55, green: 0.55, blue: 0.60)
    case .diagnostics: Color(red: 0.34, green: 0.62, blue: 0.20)
    case .about: Color(red: 0.55, green: 0.58, blue: 0.62)
    case .report: Color(red: 0.95, green: 0.28, blue: 0.31)
    case .admin: Color(red: 0.25, green: 0.47, blue: 0.95)
    case .reports: Color(red: 0.80, green: 0.50, blue: 0.02)
    }
  }
}

extension RootCoordinator {
  var settingsGroups: [LiveSettingsPage.Group] {
    let signedIn = currentUser.map { !$0.id.hasPrefix("guest:") } == true
    let role = signedIn ? currentUser?.role : nil
    return LiveSettingsPage.groups.compactMap { group in
      let pages = group.pages.filter { page in
        guard signedIn || !page.needsAccount else { return false }
        return switch page {
        case .rss: dependencies.rssEnabled && dependencies.rssFeedService != nil
        case .focus: dependencies.focusService != nil
        case .algorithm: dependencies.recommenderEnabled && dependencies.recommenderService != nil
        case .plugins: !dependencies.accountPlugins.plugins.isEmpty
        case .api: dependencies.presenceService != nil
        case .admin: role == .admin
        case .reports: role == .admin || role == .moderator
        default: true
        }
      }
      return pages.isEmpty ? nil : LiveSettingsPage.Group(title: group.title, pages: pages)
    }
  }
}
