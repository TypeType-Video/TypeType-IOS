import SwiftUI

struct LiveSubscribedChannelsView: View {
  @ObservedObject var viewModel: LiveSubscriptionsViewModel
  let dependencies: AppDependencies
  @State private var query = ""
  @Environment(\.liveOpenTab) private var openTab

  var body: some View {
    content
      .liveThemedPage()
      .liveRoutes()
      .navigationTitle("Channels")
      .navigationBarTitleDisplayMode(.inline)
      .accessibilityIdentifier("live.subscriptions.channels")
  }

  @ViewBuilder private var content: some View {
    if viewModel.channels.isEmpty {
      LivePageNotice(
        .empty, title: "No subscriptions", message: Text("Channels you subscribe to will appear here."),
        actionTitle: "Find a channel"
      ) { openTab?(.search) }
    } else {
      List {
        LiveSection {
          ForEach(shown, content: row)
        } header: {
          Text("\(viewModel.channels.count) channels").liveSectionHeader()
        }
      }
      .liveGroupedList()
      .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search channels")
      .refreshable { await Task { await viewModel.reload() }.value }
    }
  }

  private var shown: [LiveSubscription] {
    let query = query.trimmingCharacters(in: .whitespaces)
    guard !query.isEmpty else { return viewModel.channels }
    return viewModel.channels.filter { $0.name.localizedStandardContains(query) }
  }

  private func row(_ channel: LiveSubscription) -> some View {
    LiveSubscriptionChannelRow(
      channel: channel,
      groupNames: groupNames(for: channel),
      service: dependencies.serviceSelection.service(hosting: channel.channelURL),
      onOpen: { dependencies.openChannel(channel.channelURL) },
      onUnsubscribe: { Task { await viewModel.unsubscribe(channel) } }
    ) {
      groupChoices(for: channel)
    }
  }

  private func groupNames(for channel: LiveSubscription) -> [String] {
    let ids = viewModel.groupIDs(for: channel.channelURL)
    return viewModel.groups.filter { ids.contains($0.id) }.map(\.name)
  }

  private func groupChoices(for channel: LiveSubscription) -> some View {
    Section {
      if viewModel.groups.isEmpty { Text("No groups") }
      ForEach(viewModel.groups) { group in
        let isMember = viewModel.groupIDs(for: channel.channelURL).contains(group.id)
        Button {
          Task { await viewModel.toggleGroupMembership(channel, in: group) }
        } label: {
          Label(
            isMember ? "Remove from \(group.name)" : "Add to \(group.name)",
            systemImage: isMember ? "minus.circle" : "plus.circle"
          )
        }
      }
    } header: { Text("Groups").liveSectionHeader() }
  }
}
