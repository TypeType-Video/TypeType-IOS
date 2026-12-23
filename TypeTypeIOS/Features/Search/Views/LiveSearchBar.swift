import SwiftUI

struct LiveSearchBar: View {
  @Environment(\.themePalette) private var palette
  @ObservedObject var viewModel: LiveSearchViewModel
  var isFocused: FocusState<Bool>.Binding
  let onSubmit: () -> Void

  var body: some View {
    HStack(spacing: LiveSpace.tight) {
      LiveSearchField(prompt: "Videos, channels, playlists", text: $viewModel.query, focus: isFocused, onSubmit: onSubmit)
      if viewModel.services.count > 1 { serviceMenu }
      // The keyboard covers the tabs: there has to be a way out of it.
      if isFocused.wrappedValue {
        Button("Cancel") { isFocused.wrappedValue = false }
          .liveText(.body)
          .frame(minHeight: LiveTarget.minimum)
          .transition(.opacity.combined(with: .move(edge: .trailing)))
          .accessibilityIdentifier("live.search.cancel")
      }
      if offersFilters {
        LiveSearchFilterMenu(viewModel: viewModel)
          .transition(.opacity.combined(with: .scale(scale: 0.8)))
      }
    }
    .padding(.horizontal, LiveSpace.regular)
    .padding(.vertical, LiveSpace.tight)
    .liveMotion(.quick, value: offersFilters)
    .liveMotion(.quick, value: isFocused.wrappedValue)
  }

  private var offersFilters: Bool {
    guard !viewModel.submittedQuery.isEmpty, !isFocused.wrappedValue else { return false }
    return viewModel.state == .loaded || viewModel.state == .empty
  }

  private var serviceMenu: some View {
    Menu {
      Picker("Service", selection: Binding(
        get: { viewModel.selectedServiceID },
        set: { id in Task { await viewModel.selectService(id) } }
      )) {
        ForEach(viewModel.services) { service in
          Label { Text(verbatim: service.name) } icon: { service.logo }
            .tag(service.id)
        }
      }
      .pickerStyle(.inline)
    } label: {
      Group {
        if let selectedService { LiveServiceLogo(service: selectedService) }
      }
      .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
      .background(palette.groupedSurface, in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
    }
    .accessibilityLabel(Text("Service"))
    .accessibilityValue(Text(verbatim: selectedService?.name ?? ""))
    .accessibilityIdentifier("live.search.service")
  }

  private var selectedService: VideoService? {
    viewModel.services.first { $0.id == viewModel.selectedServiceID } ?? viewModel.services.first
  }
}
