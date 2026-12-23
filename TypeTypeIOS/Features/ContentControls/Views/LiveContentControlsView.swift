import SwiftUI

struct LiveContentControlsView: View {
  let service: LiveContentControlsServiceProtocol
  let canCreateGlobal: Bool
  var hiddenVideos: LiveHiddenVideos?

  var body: some View {
    List {
      LiveSection {
        ForEach(LiveContentControlKind.allCases) { kind in
          NavigationLink {
            if kind == .blockedKeywords {
              LiveBlockedKeywordsView(service: service)
                .navigationTitle("Blocked keywords")
                .navigationBarTitleDisplayMode(.inline)
            } else {
              LiveContentControlListView(
                kind: kind,
                service: service,
                canCreateGlobal: canCreateGlobal,
                hiddenVideos: hiddenVideos
              )
            }
          } label: {
            LiveSettingsRowLabel(title: kind.title, subtitle: kind.summary, icon: kind.icon)
          }
        }
      }
    }
    .liveGroupedList()
    .navigationTitle("Blocked")
    .navigationBarTitleDisplayMode(.inline)
  }
}

struct LiveContentControlListView: View {
  let kind: LiveContentControlKind
  let canCreateGlobal: Bool
  @StateObject private var viewModel: LiveContentControlsViewModel
  @State private var addsItem = false
  @Environment(\.themePalette) private var palette

  init(
    kind: LiveContentControlKind,
    service: LiveContentControlsServiceProtocol,
    canCreateGlobal: Bool,
    hiddenVideos: LiveHiddenVideos? = nil
  ) {
    self.kind = kind
    self.canCreateGlobal = canCreateGlobal
    _viewModel = StateObject(
      wrappedValue: LiveContentControlsViewModel(service: service, kind: kind, hiddenVideos: hiddenVideos)
    )
  }

  var body: some View {
    content
      .navigationTitle(LocalizedStringKey(kind.title))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("Add", systemImage: "plus") { addsItem = true }
        }
      }
      .task { await viewModel.prepare() }
      .sheet(isPresented: $addsItem) {
        LiveContentControlEditor(kind: kind, canCreateGlobal: canCreateGlobal, onSave: viewModel.add)
      }
      .alert("Blocked", isPresented: errorBinding) {
        Button("OK") { viewModel.dismissError() }
      } message: {
        Text(viewModel.errorMessage ?? "")
      }
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonGroupedList(leading: skeletonLeading)
    case let .failed(message):
      LivePageNotice.failure("Content controls unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded where viewModel.items.isEmpty:
      LivePageNotice(
        .empty, title: LocalizedStringKey(kind.emptyTitle), message: Text(LocalizedStringKey(kind.summary)),
        actionTitle: LocalizedStringKey(kind.addTitle)
      ) { addsItem = true }
    case .loaded:
      List {
        LiveSection {
          ForEach(viewModel.items) { item in
            row(item)
              .swipeActions {
                Button("Remove", role: .destructive) {
                  Task { await viewModel.remove(item) }
                }
              }
          }
        }
      }
      .liveGroupedList()
      .refreshable { await viewModel.reload() }
    }
  }

  private var skeletonLeading: TypeTypeSkeletonRows.Leading {
    kind == .blockedVideos ? .rectangle(width: 72, height: 44) : .circle(diameter: 44)
  }

  private func row(_ item: LiveContentControlItem) -> some View {
    HStack(spacing: LiveSpace.small) {
      LiveRemoteImage(url: item.thumbnailURL.flatMap(URL.init(string:)))
        .frame(width: kind == .blockedVideos ? 72 : 44, height: 44)
        .clipShape(kind == .blockedVideos
          ? AnyShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
          : AnyShape(Circle()))
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text(item.name ?? item.serviceName)
          .liveText(.title)
          .lineLimit(2)
        HStack(spacing: LiveSpace.tight) {
          Text(item.serviceName)
          if item.global == true {
            Text("Global")
              .fontWeight(.semibold)
              .foregroundStyle(palette.accent)
          }
        }
        .liveText(.text)
        .foregroundStyle(.secondary)
      }
    }
    .padding(.vertical, LiveSpace.hair)
    .accessibilityElement(children: .combine)
  }

  private var errorBinding: Binding<Bool> {
    Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
  }
}
