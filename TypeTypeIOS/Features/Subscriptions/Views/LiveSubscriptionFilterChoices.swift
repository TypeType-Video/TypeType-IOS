import SwiftUI

struct LiveSubscriptionFilterChoices: View {
  @ObservedObject var viewModel: LiveSubscriptionsViewModel

  var body: some View {
    Picker("Subscription filter", selection: Binding(get: { viewModel.filter }, set: { filter in
      Task { await viewModel.selectFilter(filter) }
    })) {
      Label("All subscriptions", systemImage: "square.grid.2x2").tag(LiveSubscriptionFilter.all)
      Label("Shorts", systemImage: "play.rectangle.on.rectangle").tag(LiveSubscriptionFilter.shorts)
      ForEach(viewModel.groups) { group in
        Label(group.name, systemImage: "folder").tag(LiveSubscriptionFilter.group(id: group.id, name: group.name))
      }
      if !viewModel.groups.isEmpty {
        Label("Ungrouped", systemImage: "tray").tag(LiveSubscriptionFilter.ungrouped)
      }
    }
    .pickerStyle(.inline)
    .labelsHidden()
  }
}
