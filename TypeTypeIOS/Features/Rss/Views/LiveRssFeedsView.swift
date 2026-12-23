import SwiftUI

struct LiveRssFeedsView: View {
  @StateObject private var viewModel: LiveRssFeedsViewModel
  @State private var presentsEditor = false

  init(
    feedService: LiveRssFeedServiceProtocol,
    subscriptionsService: LiveSubscriptionsServiceProtocol
  ) {
    _viewModel = StateObject(
      wrappedValue: LiveRssFeedsViewModel(
        feedService: feedService,
        subscriptionsService: subscriptionsService
      )
    )
  }

  var body: some View {
    Group {
      switch viewModel.state {
      case .idle, .loading:
        TypeTypeSkeletonList(layout: .settings, count: 8)
      case let .failed(message):
        LivePageNotice.failure("RSS unavailable", message: message) { Task { await viewModel.reload() } }
      case .loaded:
        feedList
      }
    }
    .navigationTitle("RSS feeds")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button("New RSS feed", systemImage: "plus", action: create)
        .accessibilityIdentifier("live.rss.add")
      }
    }
    .task { await viewModel.prepare() }
    .refreshable { await viewModel.reload() }
    .sheet(isPresented: $presentsEditor) { editor }
    .alert("RSS feeds", isPresented: errorBinding) {
      Button("OK") { viewModel.dismissError() }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
    .accessibilityIdentifier("live.rss.screen")
  }

  private func create() {
    viewModel.startCreate()
    presentsEditor = true
  }

  @ViewBuilder private var feedList: some View {
    if viewModel.feeds.isEmpty {
      LivePageNotice(.empty, title: "No RSS feeds", message: Text("Create a private feed for your subscriptions."),
                     actionTitle: "New RSS feed", action: create)
    } else {
      List {
        ForEach(viewModel.feeds) { feed in
          row(feed)
        }
      }
        .liveGroupedList()
    }
  }

  private func row(_ feed: LiveRssFeed) -> some View {
    HStack(spacing: LiveSpace.small) {
      VStack(alignment: .leading, spacing: 2) {
        Text(verbatim: feed.name)
        Text(feed.scope == "channels" ? "Selected channels" : "All subscriptions")
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
      .opacity(feed.enabled ? 1 : 0.6)
      Spacer(minLength: 0)
      Menu {
        actions(feed)
      } label: {
        Image(systemName: "ellipsis")
          .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .tint(.primary)
      .accessibilityLabel("More actions")
      Toggle(feed.name, isOn: enabledBinding(feed)).labelsHidden()
        .disabled(viewModel.busyFeedIDs.contains(feed.id))
    }
    .contextMenu { actions(feed) }
    .swipeActions {
      Button("Delete", systemImage: "trash", role: .destructive) { Task { await viewModel.delete(feed) } }
    }
  }

  @ViewBuilder private func actions(_ feed: LiveRssFeed) -> some View {
    Button("Copy URL", systemImage: "link") { UIPasteboard.general.string = viewModel.shareURL?.absoluteString }
      .disabled(viewModel.shareURL == nil)
    Button("Edit", systemImage: "pencil") {
      viewModel.startEdit(feed)
      presentsEditor = true
    }
    Button("Regenerate", systemImage: "arrow.clockwise") { Task { await viewModel.regenerate(feed) } }
    Button("Delete", systemImage: "trash", role: .destructive) { Task { await viewModel.delete(feed) } }
  }

  @ViewBuilder private var editor: some View {
    NavigationStack {
      Form {
        LiveSection {
          TextField("Feed name", text: $viewModel.draftName)
          Toggle("Only selected channels", isOn: $viewModel.draftIncludesChannels)
        } header: { Text("Feed").liveSectionHeader() }
        if viewModel.draftIncludesChannels {
          LiveSection {
            ForEach(viewModel.subscriptions) { subscription in
              Button {
                viewModel.toggleDraftChannel(subscription)
              } label: {
                HStack {
                  Text(subscription.name)
                  Spacer()
                  if viewModel.draftSelectedChannels.contains(subscription.channelURL) {
                    Image(systemName: "checkmark")
                  }
                }
              }
            }
          } header: { Text("Channels").liveSectionHeader() }
        }
        LiveSection {
          Toggle("Shorts", isOn: $viewModel.draftIncludeShorts)
          Toggle("Live", isOn: $viewModel.draftIncludeLive)
          Toggle("Upcoming", isOn: $viewModel.draftIncludeUpcoming)
        } header: { Text("Content").liveSectionHeader() }
      }
        .liveGroupedList()
      .navigationTitle("RSS feed")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { presentsEditor = false }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            Task {
              await viewModel.save()
              if viewModel.errorMessage == nil {
                presentsEditor = false
              }
            }
          }
        }
      }
    }
  }

  private func enabledBinding(_ feed: LiveRssFeed) -> Binding<Bool> {
    Binding(
      get: { feed.enabled },
      set: { enabled in
        Task { await viewModel.setEnabled(enabled, for: feed) }
      }
    )
  }

  private var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.dismissError() } }
    )
  }
}
