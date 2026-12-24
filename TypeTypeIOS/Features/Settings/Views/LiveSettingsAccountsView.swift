import SwiftUI

struct LiveSettingsAccountsView: View {
  @ObservedObject var coordinator: RootCoordinator
  @State private var confirmsSignOut = false
  @State private var confirmsSignIn = false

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
    if isSignedIn {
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
      LiveSettingsLinkedAccountsRow(coordinator: coordinator)
    } else {
      signIn
    }
  }

  private var signIn: some View {
    LiveSection {
      Button("Sign in or create an account") { confirmsSignIn = true }
        .accessibilityIdentifier("live.account.sign-in")
        .liveConfirm(
          isPresented: $confirmsSignIn,
          title: "Leave guest mode?",
          message: "What you liked and saved as a guest will not follow you.",
          confirmTitle: "Continue",
          destructive: false
        ) { coordinator.addAccount() }
    } footer: {
      Text("An account keeps your history, subscriptions and playlists.").liveSettingsFooter()
    }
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
    if isSignedIn {
      LiveSection {
        Button { confirmsSignOut = true } label: {
          Text("Sign out")
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
        }
        .accessibilityIdentifier("live.account.sign-out")
        .liveConfirm(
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
