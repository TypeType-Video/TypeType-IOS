import SwiftUI

struct LiveLibraryLayoutSync: ViewModifier {
  @ObservedObject var layout: LiveLibraryLayoutStore
  @Binding var section: LiveLibrarySection?
  @Environment(\.scenePhase) private var scenePhase

  func body(content: Content) -> some View {
    content
      .environmentObject(layout)
      .task(id: scenePhase == .active) {
        if scenePhase == .active { await layout.refresh() }
      }
      .onChange(of: layout.visibleSections) {
        section = section.flatMap(layout.opening)
      }
  }
}
