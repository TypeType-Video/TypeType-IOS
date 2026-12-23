import SwiftUI

extension LiveSubscriptionGroupsView {
  @ViewBuilder
  var groupsSection: some View {
    LiveSection {
      if viewModel.isRefreshing, viewModel.groups.isEmpty {
        TypeTypeSkeletonRows(leading: .rectangle(width: 22, height: 22), count: 3)
      } else if viewModel.sortedGroups.isEmpty {
        LivePageNotice(
          .empty, title: "No groups yet", message: Text("Sort your channels by subject, then read one subject at a time."),
          actionTitle: "New group"
        ) { isCreating = true }
      } else {
        ForEach(viewModel.sortedGroups) { group in
          groupRow(group)
        }
      }
    } header: { Text("Groups").liveSectionHeader() }
  }

  @ViewBuilder
  var channelsSection: some View {
    LiveSection {
      ForEach(viewModel.channels) { channel in
        channelRow(channel)
      }
    } header: { Text("Channels").liveSectionHeader() }
  }

  func groupRow(_ group: LiveSubscriptionGroup) -> some View {
    HStack(spacing: LiveSpace.small) {
      HStack(spacing: LiveSpace.small) {
        Image(systemName: "folder.fill")
          .foregroundStyle(.secondary)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          Text(group.name)
            .liveText(.strong)
            .lineLimit(1)
          VStack(alignment: .leading, spacing: 2) {
            Text(
              group.channelCount == 1
                ? "1 channel"
                : "\(group.channelCount) channels"
            )
            if group.hiddenFromAll == true {
              Text("Hidden from All subscriptions")
            }
          }
          .liveText(.detail)
          .foregroundStyle(.secondary)
        }
      }
      .accessibilityElement(children: .combine)
      Spacer()
      Menu {
        Button {
          renameText = group.name
          renamingGroup = group
        } label: {
          Label("Rename", systemImage: "pencil")
        }
        if let hidden = group.hiddenFromAll {
          Toggle(isOn: Binding(
            get: { hidden },
            set: { hides in Task { await viewModel.setGroup(group, hiddenFromAll: hides) } }
          )) {
            Label("Hide from All subscriptions", systemImage: "eye.slash")
          }
        }
        Button(role: .destructive) {
          deletingGroup = group
        } label: {
          Label("Delete", systemImage: "trash")
        }
      } label: {
        Image(systemName: "ellipsis")
          .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .tint(.primary)
      .accessibilityLabel("Group actions for \(group.name)")
    }
    .padding(.vertical, 2)
  }

  func channelRow(_ channel: LiveSubscription) -> some View {
    let memberIDs = viewModel.groupIDs(for: channel)
    return HStack(spacing: LiveSpace.small) {
      LiveRemoteImage(url: URL(string: channel.avatarURL))
        .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
        .clipShape(Circle())
      VStack(alignment: .leading, spacing: 3) {
        Text(channel.name)
          .liveText(.strong)
          .lineLimit(1)
        Text(membershipSummary(memberIDs))
          .liveText(.detail)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }
      Spacer()
      Menu {
        Section {
          ForEach(viewModel.sortedGroups) { group in
            let isMember = memberIDs.contains(group.id)
            Button {
              Task {
                await viewModel.toggleMembership(channel, in: group)
              }
            } label: {
              if isMember {
                Label(
                  "Remove from \(group.name)",
                  systemImage: "minus.circle"
                )
              } else {
                Label(
                  "Add to \(group.name)",
                  systemImage: "plus.circle"
                )
              }
            }
          }
        } header: { Text("Groups") }
      } label: {
        Image(systemName: "folder.badge.plus")
          .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .tint(.primary)
      .accessibilityLabel("Manage groups for \(channel.name)")
      .disabled(viewModel.isMutating || viewModel.groups.isEmpty)
      .opacity(viewModel.groups.isEmpty ? 0 : 1)
    }
    .accessibilityElement(children: .combine)
  }

  func membershipSummary(_ groupIDs: Set<String>) -> String {
    let names = viewModel.sortedGroups
      .filter { groupIDs.contains($0.id) }
      .map(\.name)
    guard !names.isEmpty else { return String(localized: "No groups") }
    return names.joined(separator: ", ")
  }
}
