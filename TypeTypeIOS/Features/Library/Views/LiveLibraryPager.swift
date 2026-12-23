import SwiftUI

// Where the pages stand between two sections, followed by the strip alone: the pages themselves must not redraw.
@MainActor
final class LivePagerPosition: ObservableObject {
  @Published var value: CGFloat = 0
}

struct LiveLibraryPager<Page: View>: View {
  let sections: [LiveLibrarySection]
  @Binding var section: LiveLibrarySection
  let count: (LiveLibrarySection) -> Int?
  @ViewBuilder let page: (LiveLibrarySection) -> Page
  @StateObject private var position = LivePagerPosition()
  @State private var shown: LiveLibrarySection?
  @State private var visited: Set<LiveLibrarySection> = []
  @State private var rest: Task<Void, Never>?

  var body: some View {
    GeometryReader { proxy in
      let bottom = proxy.safeAreaInsets.bottom
      VStack(spacing: 0) {
        LiveLibraryStrip(sections: sections, section: section, position: position, count: count) { chosen in
          withAnimation(LiveMotion.natural.current) { section = chosen }
        }
        ScrollView(.horizontal) {
          HStack(spacing: 0) {
            ForEach(sections, id: \.self) { item in
              slot(item)
                .safeAreaPadding(.bottom, bottom)
                .frame(width: proxy.size.width)
                .accessibilityHidden(item != section)
            }
          }
          .scrollTargetLayout()
          .onGeometryChange(for: CGFloat.self) {
            -$0.frame(in: .scrollView(axis: .horizontal)).minX / max(proxy.size.width, 1)
          } action: { follow($0) }
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $shown)
        // Pages of a new width leave the scroll between two of them: the open one is asked for again.
        .onChange(of: proxy.size.width) {
          shown = nil
          Task { shown = section }
        }
        .ignoresSafeArea(.container, edges: .bottom)
      }
    }
    .id(sections)
    .onAppear {
      visited.insert(section)
      shown = section
    }
    .onChange(of: section) { _, new in
      visited.insert(new)
      guard shown != new else { return }
      withAnimation(LiveMotion.natural.current) { shown = new }
    }
    .onChange(of: shown) { _, new in if let new, new != section { section = new } }
  }

  @ViewBuilder private func slot(_ item: LiveLibrarySection) -> some View {
    if visited.contains(item) { page(item) } else { Color.clear }
  }

  // A page is made when its edge comes in sight, not before: it asks the server when it appears.
  // Swiped past the last page, the scroll reports the one before it and never corrects itself: where it rests decides.
  private func follow(_ place: CGFloat) {
    position.value = place
    for index in [Int(place.rounded(.down)), Int(place.rounded(.up))] where sections.indices.contains(index) {
      if !visited.contains(sections[index]) { visited.insert(sections[index]) }
    }
    rest?.cancel()
    guard abs(place - place.rounded()) < 0.01, sections.indices.contains(Int(place.rounded())) else { return }
    let page = sections[Int(place.rounded())]
    guard page != section else { return }
    rest = Task {
      try? await Task.sleep(for: .milliseconds(250))
      if !Task.isCancelled { section = page }
    }
  }
}
