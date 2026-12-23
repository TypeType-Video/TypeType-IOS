import SwiftUI

struct LiveAccountProfilesView: View {
  @ObservedObject var coordinator: RootCoordinator
  @StateObject private var viewModel: LiveAccountProfilesViewModel
  @State private var renamingProfile: AccountProfileItem?
  @State private var isCreating = false
  @State private var renameText = ""
  @State private var isSwitching = false
  @State private var switchError: String?

  init(coordinator: RootCoordinator) {
    self.coordinator = coordinator
    _viewModel = StateObject(
      wrappedValue: LiveAccountProfilesViewModel(
        service: coordinator.dependencies.accountProfileService!
      )
    )
  }

  var body: some View {
    List {
      if viewModel.isUnavailable {
        LivePageNotice(.empty, title: "Profiles unavailable", message: Text("This server does not offer account profiles."))
        .listRowBackground(Color.clear)
      } else if let profiles = viewModel.profiles {
        LiveSection {
          ForEach(profiles.profiles) { profile in
            LiveAccountProfileRow(
              profile: profile,
              isSwitching: isSwitching,
              onSwitch: { Task { await switchProfile(profile) } },
              onSetDefault: { Task { await viewModel.setDefault(profile) } },
              onRename: {
                renameText = profile.name
                renamingProfile = profile
              },
              onDelete: { Task { await viewModel.delete(profile) } }
            )
          }
        } footer: {
          if let error = viewModel.errorMessage ?? switchError {
            Text(verbatim: error).foregroundStyle(.red).accessibilityIdentifier("account-profiles.error")
          } else {
            Text("Each profile keeps its own history, subscriptions and library.")
          }
        }
      } else if let error = viewModel.errorMessage {
        LivePageNotice.failure("Profiles unavailable", message: error) { Task { await viewModel.load() } }
          .listRowBackground(Color.clear)
      } else {
        ProgressView()
          .frame(maxWidth: .infinity)
          .listRowBackground(Color.clear)
      }

    }
    .liveGroupedList()
    .navigationTitle("People on this account")
    .toolbar {
      if viewModel.profiles != nil {
        ToolbarItem(placement: .topBarTrailing) {
          Button("New profile", systemImage: "plus") { isCreating = true }
            .tint(.primary)
            .disabled(viewModel.isBusy)
        }
      }
    }
    .alert("New profile", isPresented: $isCreating) {
      TextField("Name", text: $viewModel.newName)
        .textInputAutocapitalization(.words)
      Button("Cancel", role: .cancel) { viewModel.newName = "" }
      Button("Create") { Task { await viewModel.create() } }
    } message: {
      Text("Each profile keeps its own history, subscriptions and library.")
    }
    .task {
      await viewModel.load()
    }
    .refreshable {
      await viewModel.load()
    }
    .alert(
      "Rename profile",
      isPresented: Binding(
        get: { renamingProfile != nil },
        set: { visible in
          if !visible { renamingProfile = nil }
        }
      )
    ) {
      TextField("Name", text: $renameText)
      Button("Cancel", role: .cancel) {
        renamingProfile = nil
      }
      Button("Rename") {
        guard let profile = renamingProfile else { return }
        let name = renameText.trimmingCharacters(
          in: .whitespacesAndNewlines
        )
        guard !name.isEmpty else { return }
        Task {
          await viewModel.rename(profile, to: name)
          renamingProfile = nil
        }
      }
    } message: {
      Text("Choose a name between 1 and 40 characters.")
    }
    .accessibilityIdentifier("live.account-profiles.screen")
  }

  private func switchProfile(_ profile: AccountProfileItem) async {
    guard !profile.isActive, !isSwitching else { return }
    isSwitching = true
    switchError = nil
    do {
      try await coordinator.switchAccountProfile(to: profile.id)
    } catch {
      switchError = error.localizedDescription
    }
    await viewModel.load()
    isSwitching = false
  }
}
