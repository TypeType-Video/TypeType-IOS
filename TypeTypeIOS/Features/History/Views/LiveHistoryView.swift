import SwiftUI

struct LiveHistoryView: View {
  let dependencies: AppDependencies
  @ObservedObject var viewModel: LiveHistoryViewModel
  @State var choosesDate = false
  @Environment(\.liveOpenTab) var openTab
  @Environment(\.themePalette) var palette

  var body: some View {
    content
      .onChange(of: viewModel.query) { viewModel.queryDidChange() }
      .liveRoutes()
      .task { await viewModel.prepare() }
      .sheet(isPresented: $choosesDate) {
        LiveHistoryDateSheet { viewModel.setFilter(.date($0)) }
      }
      .alert("History", isPresented: errorBinding) {
        Button("OK") { viewModel.dismissError() }
      } message: {
        Text(viewModel.errorMessage ?? "")
      }
      .accessibilityIdentifier("live.history.screen")
  }

  private var errorBinding: Binding<Bool> {
    Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
  }
}
