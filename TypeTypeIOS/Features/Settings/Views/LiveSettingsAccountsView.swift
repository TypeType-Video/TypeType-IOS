import SwiftUI

struct LiveSettingsAccountsView: View {
  @ObservedObject var coordinator: RootCoordinator
  @State private var confirmsSignOut = false

  var body: some View {
    List {
      if let user, isSignedIn {
        LiveSection {
          NavigationLink { LiveProfileView(coordinator: coordinator, user: user) } label: {
            LiveSettingText(title: "Profile", detail: "Your picture, your name and your email.")
          }
          .accessibilityIdentifier("live.account.profile")
          if coordinator.dependencies.accountProfileService != nil {
            NavigationLink { LiveAccountProfilesView(coordinator: coordinator) } label: {
              LiveSettingText(title: "People on this account", detail: "Everyone keeps their own history, subscriptions and library.")
            }
          }
        }
      }
      accounts
      servers
      signOut
    }
    .liveGroupedList()
    .navigationTitle("Account and servers")
    .navigationBarTitleDisplayMode(.inline)
  }

  private var user: AuthUser? { coordinator.currentUser }
  private var isSignedIn: Bool { user.map { !$0.id.hasPrefix("guest:") } == true }

  @ViewBuilder private var accounts: some View {
    if coordinator.currentUser.map({ !$0.id.hasPrefix("guest:") }) == true {
      LiveSavedAccountsSection(coordinator: coordinator)
      if let service = coordinator.dependencies.deviceLinkService {
        LiveSection {
          NavigationLink {
            LiveDeviceLinkView(service: service)
          } label: {
            LiveSettingText(title: "Sign in another device", detail: "Enter the code shown on a TV or another device.")
          }
        }
      }
      if coordinator.instance?.youtubeRemoteLoginEnabled == true,
        let service = coordinator.dependencies.youtubeSessionService {
        LiveSection {
          NavigationLink {
            LiveYouTubeSessionView(coordinator: coordinator, service: service)
          } label: {
            LiveSettingText(title: "YouTube sign-in", detail: "For videos that need a signed-in YouTube session.")
          }
        }
      }
    }

    LiveSettingsLinkedAccountsRow(coordinator: coordinator)
  }

  private var servers: some View {
    LiveSection {
      ForEach(coordinator.servers) { server in
        Button {
          Task { await coordinator.selectServer(server) }
        } label: {
          HStack {
            VStack(alignment: .leading, spacing: 2) {
              Text(server.name)
                .foregroundStyle(.primary)
              Text(server.baseURL?.host() ?? server.baseURLString)
                .liveText(.detail)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if coordinator.selectedServer?.id == server.id {
              Image(systemName: "checkmark")
                .accessibilityHidden(true)
            }
          }
        }
        .tint(Color.primary)
        .accessibilityAddTraits(coordinator.selectedServer?.id == server.id ? .isSelected : [])
      }

      Button("Add a server") {
        coordinator.showServerSetup()
      }
    } header: {
      Text("Servers").liveSectionHeader()
    }
  }

  @ViewBuilder private var signOut: some View {
    if user != nil {
      LiveSection {
        Button { confirmsSignOut = true } label: {
          Text("Sign out")
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
        }
        .accessibilityIdentifier("live.account.sign-out")
        .liveConfirmPopover(
          isPresented: $confirmsSignOut,
          title: "Sign out of this server?",
          message: "You can sign back in any time.",
          confirmTitle: "Sign out"
        ) {
          Task { await coordinator.signOut() }
        }
      }
    }
  }
}
