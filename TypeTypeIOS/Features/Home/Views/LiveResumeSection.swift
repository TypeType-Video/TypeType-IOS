import SwiftUI

// What was left unfinished: the last video first and large, the others beside or under it.
struct LiveResumeSection: View {
  let items: [LiveHistoryItem]
  let dependencies: AppDependencies
  let onSelect: (LiveHistoryItem) -> Void
  let onChannel: (LiveHistoryItem) -> Void
  let onHide: (LiveHistoryItem) -> Void
  @Environment(\.horizontalSizeClass) private var sizeClass

  var body: some View {
    if let last = items.first {
      let others = Array(items.dropFirst())
      if sizeClass == .regular, !others.isEmpty {
        HStack(alignment: .top, spacing: LiveSpace.wide) {
          resume(last)
          VStack(spacing: LiveSpace.regular) {
            ForEach(others.prefix(3)) { card($0, format: .row) }
          }
        }
      } else {
        VStack(alignment: .leading, spacing: LiveSpace.regular) {
          resume(last)
          if !others.isEmpty { shelf(others) }
        }
      }
    }
  }

  private func resume(_ item: LiveHistoryItem) -> some View {
    LiveResumeCard(item: item, deArrowStore: dependencies.deArrowStore) { onSelect(item) }
      .modifier(actions(item))
      .accessibilityIdentifier("live.home.resume")
  }

  private func shelf(_ items: [LiveHistoryItem]) -> some View {
    ScrollView(.horizontal) {
      LazyHStack(alignment: .top, spacing: LiveSpace.small) {
        ForEach(items) { card($0, format: .small).frame(width: LiveVideoCardMetrics.smallCard) }
      }
      .scrollTargetLayout()
    }
    .scrollTargetBehavior(.viewAligned)
    .scrollIndicators(.hidden)
    .scrollClipDisabled()
    .accessibilityIdentifier("live.home.continue")
  }

  private func card(_ item: LiveHistoryItem, format: LiveVideoCard.Format) -> some View {
    LiveVideoCard(
      video: item.video, format: format, note: item.timeLeft(), progress: item.progressFraction,
      showsDuration: false, deArrowStore: dependencies.deArrowStore, onChannel: { onChannel(item) }, action: { onSelect(item) }
    )
    .modifier(actions(item))
  }

  private func actions(_ item: LiveHistoryItem) -> LiveVideoQuickActionsModifier {
    LiveVideoQuickActionsModifier(
      video: item.video,
      dependencies: dependencies,
      onOpenChannel: { onChannel(item) },
      removal: LiveVideoRemoval(title: "Remove from Continue watching", systemImage: "minus.circle", role: nil) {
        onHide(item)
      },
      onNotInterested: nil
    )
  }
}
