import SwiftUI

struct LiveShortActions: View {
  let short: LiveVideoItem
  let isCurrent: Bool
  let dependencies: AppDependencies
  let onChannel: () -> Void
  let onComments: (() -> Void)?
  @ObservedObject private var reactions: LiveVideoReactions

  init(
    short: LiveVideoItem,
    isCurrent: Bool,
    dependencies: AppDependencies,
    onChannel: @escaping () -> Void,
    onComments: (() -> Void)?
  ) {
    self.short = short
    self.isCurrent = isCurrent
    self.dependencies = dependencies
    self.onChannel = onChannel
    self.onComments = onComments
    reactions = dependencies.videoReactions
  }

  var body: some View {
    VStack(spacing: LiveSpace.hair) {
      reactionButton(.like, icon: "hand.thumbsup", label: "Like")
      if reactions.offersDislike {
        reactionButton(.dislike, icon: "hand.thumbsdown", label: "Dislike")
      }
      if let onComments {
        Button(action: onComments) { icon("text.bubble") }
          .accessibilityLabel("Comments")
          .accessibilityIdentifier("live.shorts.comments")
      }
      LiveShortMenu()
        .liveVideoQuickActions(video: short, dependencies: dependencies, onOpenChannel: onChannel)
    }
    .buttonStyle(.plain)
    .foregroundStyle(.white)
    .sensoryFeedback(.impact(weight: .light), trigger: reactions.reactions[short.url])
    .task(id: isCurrent) {
      guard isCurrent else { return }
      do {
        try await reactions.load(short.url)
      } catch {
        AppLogger.network.failure("Loading the reaction to a Short", error)
      }
    }
  }

  private func reactionButton(_ reaction: LiveVideoReaction, icon name: String, label: LocalizedStringKey) -> some View {
    let isOn = reactions.reactions[short.url] == reaction
    return Button {
      Task {
        do {
          try await reactions.toggle(reaction, for: short.url)
        } catch {
          dependencies.toasts.show(error.localizedDescription, tone: .failure)
        }
      }
    } label: {
      icon(isOn ? "\(name).fill" : name)
        .contentTransition(.symbolEffect(.replace))
    }
    .accessibilityLabel(label)
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }

  private func icon(_ name: String) -> some View {
    Image(systemName: name)
      .font(.system(size: 26, weight: .semibold))
      .shadow(color: .black.opacity(0.45), radius: 5)
      .frame(width: 56, height: 56)
      .contentShape(Rectangle())
  }
}

private struct LiveShortMenu: View {
  @Environment(\.liveQuickActionsMenu) private var menu

  var body: some View {
    if let menu {
      LiveDotMenu { menu }
        .shadow(color: .black.opacity(0.45), radius: 5)
        .frame(width: 56, height: 56)
        .accessibilityLabel("More actions")
    }
  }
}

struct LiveShortCommentsSheet: View {
  let onSeek: (Double) -> Void
  let onChannel: (String) -> Void
  private let router: LiveLinkRouter
  @StateObject private var session: LiveCommentsSession
  @Environment(\.dismiss) private var dismiss

  init(
    short: LiveVideoItem,
    dependencies: AppDependencies,
    onSeek: @escaping (Double) -> Void,
    onChannel: @escaping (String) -> Void
  ) {
    self.onSeek = onSeek
    self.onChannel = onChannel
    router = dependencies.linkRouter
    _session = StateObject(wrappedValue: LiveCommentsSession(videoURL: short.url, dependencies: dependencies))
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        LiveCommentsSectionView(
          session: session,
          onChannel: onChannel,
          onSeekTimestamp: onSeek,
          onOpenURL: { url in router.open(url) { dismiss() } }
        )
        .equatable()
        .padding(LiveSpace.regular)
      }
      .navigationTitle("Comments")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
    }
    .presentationDetents([.medium, .large])
    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
    .presentationBackground { LiveThemeBackground() }
  }
}
