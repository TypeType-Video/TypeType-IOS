import SwiftUI

struct LiveDownloadsView: View {
  let dependencies: AppDependencies
  @ObservedObject var center: LiveDownloadCenter
  @State private var confirmsRemoveAll = false
  @Environment(\.liveToasts) private var toasts
  @Environment(\.liveIsOffline) private var isOffline
  @Environment(\.liveOpenTab) private var openTab

  init(dependencies: AppDependencies, center: LiveDownloadCenter) {
    self.dependencies = dependencies
    self.center = center
  }

  var body: some View {
    Group {
      if center.visibleRecords.isEmpty {
        LivePageNotice(
          .empty, title: "No downloads",
          message: Text("Download a video from its page to watch it without a connection."),
          actionTitle: isOffline || openTab == nil ? nil : "Find a video"
        ) { openTab?(.home) }
      } else {
        list
      }
    }
    .task { await center.activate() }
    .onChange(of: center.message) { _, message in
      guard let message else { return }
      toasts?.show(message, tone: .failure)
      center.message = nil
    }
    .accessibilityIdentifier("live.downloads.screen")
  }

  private var list: some View {
    List {
      LiveStorageSummary(used: center.storageUsage, removesAll: finished.isEmpty ? nil : { confirmsRemoveAll = true })
        .downloadRow()
        .alert("Delete all finished downloads?", isPresented: $confirmsRemoveAll) {
          Button("Cancel", role: .cancel) {}
          Button("Delete all", role: .destructive) { Task { await removeAll() } }
        } message: {
          Text("Downloads in progress are kept.")
        }
      section("In progress", records: inProgress)
      section("Available offline", records: ready)
      section("Not finished", records: stopped)
    }
    .listStyle(.plain)
    .scrollContentBackground(.hidden)
    .liveThemedPage()
    .liveMotion(.natural, value: center.visibleRecords.map(\.id))
    .refreshable { await center.refresh() }
  }

  // The title is a row: a section header of a plain list sticks to the top over the rows.
  @ViewBuilder
  private func section(_ title: LocalizedStringKey, records: [LiveManagedDownload]) -> some View {
    if !records.isEmpty {
      Text(title).livePageSectionTitle().padding(.top, LiveSpace.tight).downloadRow()
      ForEach(records) { record in
        LiveDownloadRow(
          record: record,
          artifactURL: center.artifactURL(for: record),
          progress: center.progress(for: record),
          saved: center.savingProgress[record.id],
          onPlay: { play(record) },
          onCancel: { run { try await center.cancel(id: record.id) } },
          onRetry: { run { try await center.retry(id: record.id) } },
          onRemove: { run { try await center.remove(id: record.id) } }
        )
        .downloadRow()
      }
    }
  }

  private var inProgress: [LiveManagedDownload] { center.visibleRecords.filter(\.state.isActive) }
  private var ready: [LiveManagedDownload] { center.visibleRecords.filter { $0.state == .ready } }
  private var stopped: [LiveManagedDownload] {
    center.visibleRecords.filter { $0.state == .failed || $0.state == .cancelled }
  }
  private var finished: [LiveManagedDownload] { center.visibleRecords.filter { !$0.state.isActive } }

  private func play(_ record: LiveManagedDownload) {
    guard let url = center.artifactURL(for: record) else {
      center.message = String(localized: "The downloaded file is no longer available.")
      return
    }
    dependencies.playbackCoordinator.open(offline: LiveOfflinePlaybackItem(record: record, fileURL: url))
  }

  private func run(_ action: @escaping () async throws -> Void) {
    Task {
      do {
        try await action()
      } catch {
        center.message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
      }
    }
  }

  private func removeAll() async {
    for record in finished {
      do {
        try await center.remove(id: record.id)
      } catch {
        center.message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        return
      }
    }
    toasts?.show(String(localized: "Downloads deleted"))
  }
}

private extension View {
  func downloadRow() -> some View {
    listRowInsets(EdgeInsets(top: LiveSpace.tight, leading: LiveSpace.regular, bottom: LiveSpace.tight, trailing: LiveSpace.regular))
      .listRowBackground(Color.clear)
      .listRowSeparator(.hidden)
  }
}
