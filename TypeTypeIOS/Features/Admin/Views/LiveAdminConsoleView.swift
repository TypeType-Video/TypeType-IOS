import SwiftUI

struct LiveAdminConsoleView: View {
  let dependencies: AppDependencies
  let currentUserID: String

  var body: some View {
    List {
      LiveSection {
        NavigationLink {
          LiveAdminSettingsView(service: dependencies.adminService)
        } label: {
          sign("Server settings", "server.rack", .gray)
        }
        NavigationLink {
          LiveAdminSessionsView(service: dependencies.adminService)
        } label: {
          sign("Active sessions", "dot.radiowaves.left.and.right", .green)
        }
        if let extras = dependencies.adminExtrasService {
          NavigationLink { LiveAdminNoticeView(service: extras) } label: {
            sign("Server notice", "megaphone", .orange)
          }
          if dependencies.recommenderEnabled {
            NavigationLink { LiveAdminRecommenderView(service: extras) } label: {
              sign("Algorithm", "slider.horizontal.3", .purple)
            }
          }
          if dependencies.rssEnabled {
            NavigationLink { LiveAdminRssView(service: extras) } label: {
              sign("RSS feeds", "dot.radiowaves.up.forward", .orange)
            }
          }
        }
      } header: { Text("Server").liveSectionHeader() }

      LiveSection {
        NavigationLink {
          LiveAdminAllowListView(
            admin: dependencies.adminService,
            access: dependencies.adminAccessService,
            controls: dependencies.contentControlsService
          )
        } label: {
          sign("Allow list", "checklist.checked", .blue)
        }
        NavigationLink {
          LiveAdminUsersView(
            service: dependencies.adminService,
            accessService: dependencies.adminAccessService,
            currentUserID: currentUserID
          )
        } label: {
          sign("Users", "person.2.fill", .indigo)
        }
      } header: { Text("People and access").liveSectionHeader() }

      LiveSection {
        NavigationLink {
          LiveAdminBugReportsView(
            service: dependencies.bugReportsService,
            canCreateGitHubIssue: true
          )
        } label: {
          sign("Bug reports", "ladybug", .red)
        }
      } header: { Text("Support").liveSectionHeader() }
    }
    .liveGroupedList()
    .navigationTitle("Administration")
    .navigationBarTitleDisplayMode(.inline)
    .accessibilityIdentifier("live.admin.screen")
  }

  private func sign(_ title: LocalizedStringKey, _ icon: String, _ tint: Color) -> some View {
    HStack(spacing: LiveSpace.small) {
      LiveSettingsIconTile(icon: icon, tint: tint)
      Text(title)
    }
  }
}
