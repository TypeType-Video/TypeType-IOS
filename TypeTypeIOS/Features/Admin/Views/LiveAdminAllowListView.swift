import SwiftUI

struct LiveAdminAllowListView: View {
  let accessService: LiveAdminAccessServiceProtocol
  @StateObject private var viewModel: LiveAdminAllowListViewModel
  @State private var editor: Editor?
  @State private var selectedUser: LiveAdminAllowListUser?

  init(
    admin: LiveAdminServiceProtocol,
    access: LiveAdminAccessServiceProtocol,
    controls: LiveContentControlsServiceProtocol
  ) {
    accessService = access
    _viewModel = StateObject(
      wrappedValue: LiveAdminAllowListViewModel(
        admin: admin,
        access: access,
        controls: controls
      )
    )
  }

  var body: some View {
    Group {
      switch viewModel.state {
      case .idle, .loading:
        TypeTypeSkeletonList(layout: .settings, count: 6, scrolls: false)
      case let .failed(message):
        LivePageNotice.failure("Access rules unavailable", message: message) { Task { await viewModel.reload() } }
      case .loaded:
        list
      }
    }
    .navigationTitle("Allow list")
    .navigationBarTitleDisplayMode(.inline)
    .navigationDestination(item: $selectedUser) { user in
      LiveAdminUserAccessView(
        userID: user.id,
        service: accessService
      )
    }
    .searchable(
      text: $viewModel.userQuery,
      placement: .navigationBarDrawer(displayMode: .always),
      prompt: "Find a user"
    )
    .onChange(of: viewModel.userQuery) {
      viewModel.userQueryChanged()
    }
    .task { await viewModel.prepare() }
    .sheet(item: $editor) { item in
      LiveAdminAllowedItemEditor(
        title: item == .channel ? String(localized: "Add global channel") : String(localized: "Add global playlist"),
        label: item == .channel ? String(localized: "Channel") : String(localized: "Playlist"),
        onSave: item == .channel
          ? viewModel.addChannel
          : viewModel.addPlaylist
      )
    }
  }

  private var list: some View {
    List {
      LiveSection {
        Toggle(
          "Restrict to allow list",
          isOn: Binding(
            get: { viewModel.settings?.accessMode == "allow_list" },
            set: { value in
              Task { await viewModel.setRestricted(value) }
            }
          )
        )
        .disabled(viewModel.isBusy)
      } header: { Text("Entire server").liveSectionHeader() }

      usersSection

      LiveSection {
        ForEach(viewModel.channels) { item in
          LiveAdminAllowedChannelRow(item: item)
            .swipeActions {
              Button("Remove", role: .destructive) {
                Task { await viewModel.removeChannel(item) }
              }
            }
        }
        Button("Add channel", systemImage: "plus") {
          editor = .channel
        }
      } header: { Text("Global channels").liveSectionHeader() }

      LiveSection {
        ForEach(viewModel.playlists) { item in
          LiveAdminAllowedPlaylistRow(item: item)
            .swipeActions {
              Button("Remove", role: .destructive) {
                Task { await viewModel.removePlaylist(item) }
              }
            }
        }
        Button("Add playlist", systemImage: "plus") {
          editor = .playlist
        }
      } header: { Text("Global playlists").liveSectionHeader() }
    }
      .liveGroupedList()
    .refreshable { await viewModel.reload() }
  }

  @ViewBuilder
  private var usersSection: some View {
    let query = viewModel.userQuery.trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    LiveSection {
      if !query.isEmpty && viewModel.isSearchingUsers {
        HStack(spacing: LiveSpace.small) {
          ProgressView()
          Text("Searching users")
            .foregroundStyle(.secondary)
        }
      } else {
        let users = query.isEmpty
          ? viewModel.managedUsers
          : viewModel.userResults
        if users.isEmpty {
          Text(
            query.isEmpty
              ? "No user-specific access rules"
              : "No matching users"
          )
          .foregroundStyle(.secondary)
        } else {
          ForEach(users) { user in
            LiveAdminLinkRow(action: { selectedUser = user }) { LiveAdminAccessUserRow(user: user) }
          }
        }
        if query.isEmpty {
          LiveIncrementalLoadingTrigger(
            canLoadMore: viewModel.canLoadMoreManagedUsers,
            isLoading: viewModel.isLoadingMoreUsers,
            label: "Loading more managed users",
            identifier: "live.admin.allow-list.loading-more-users"
          ) {
            Task { await viewModel.loadMoreManagedUsers() }
          }
        }
      }
    } header: { Text(query.isEmpty ? "Managed users" : "Matching users").liveSectionHeader() }
  }

  private enum Editor: String, Identifiable {
    case channel, playlist
    var id: String { rawValue }
  }
}
