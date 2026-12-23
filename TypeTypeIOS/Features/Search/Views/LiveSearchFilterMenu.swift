import SwiftUI

struct LiveSearchFilterMenu: View {
  @Environment(\.themePalette) private var palette
  @ObservedObject var viewModel: LiveSearchViewModel

  var body: some View {
    if !viewModel.visibleContentFilters.isEmpty || !viewModel.filters.sortFilters.isEmpty {
      Menu {
        if !viewModel.visibleContentFilters.isEmpty { content }
        ForEach(sortGroups, id: \.name) { group in
          Menu(group.name.isEmpty ? String(localized: "Order") : group.name) { order(group.options) }
        }
        if isActive {
          Button("Default order", systemImage: "arrow.uturn.backward") {
            Task {
              await viewModel.selectSortFilter(nil)
              await viewModel.selectContentFilter(nil)
            }
          }
        }
      } label: {
        Image(systemName: "line.3.horizontal.decrease")
          .font(.body.weight(.semibold))
          .foregroundStyle(isActive ? palette.accent : .primary)
          .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          .background(palette.groupedSurface, in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
      }
      .accessibilityLabel(Text("Filters"))
      .accessibilityValue(isActive ? Text("On") : Text("Off"))
      .accessibilityIdentifier("live.search.filters")
    }
  }

  private var isActive: Bool { viewModel.selectedContentFilter != nil || viewModel.selectedSortFilter != nil }

  private var content: some View {
    Picker("Content", selection: Binding(
      get: { viewModel.selectedContentFilter },
      set: { value in Task { await viewModel.selectContentFilter(value) } }
    )) {
      Text("All content").tag(String?.none)
      ForEach(viewModel.visibleContentFilters, id: \.value) { filter in
        Text(verbatim: filter.displayName).tag(Optional(filter.value))
      }
    }
    .pickerStyle(.inline)
  }

  private func order(_ options: [LiveSearchFilterOption]) -> some View {
    Picker("Order", selection: Binding(
      get: { viewModel.selectedSortFilter },
      set: { value in Task { await viewModel.selectSortFilter(value) } }
    )) {
      ForEach(options, id: \.value) { filter in
        Text(verbatim: filter.displayName).tag(Optional(filter.value))
      }
    }
    .pickerStyle(.inline)
  }

  private var sortGroups: [(name: String, options: [LiveSearchFilterOption])] {
    var groups: [(name: String, options: [LiveSearchFilterOption])] = []
    for filter in viewModel.filters.sortFilters where filter.displayName.lowercased() != "all" {
      let name = filter.groupName ?? ""
      if let index = groups.firstIndex(where: { $0.name == name }) {
        groups[index].options.append(filter)
      } else {
        groups.append((name, [filter]))
      }
    }
    return groups
  }
}
