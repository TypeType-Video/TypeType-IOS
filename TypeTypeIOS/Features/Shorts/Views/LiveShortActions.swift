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
    VStack(spacing: 18) {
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
    .sensoryFeedback(.selection, trigger: reactions.reactions[short.url])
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
      .font(.system(size: 22, weight: .semibold))
      .frame(width: 48, height: 48)
      .background(.black.opacity(0.35), in: Circle())
      .contentShape(Circle())
  }
}

private struct LiveShortMenu: View {
  @Environment(\.liveQuickActionsMenu) private var menu

  var body: some View {
    if let menu {
      LiveDotMenu { menu }
        .frame(width: 48, height: 48)
        .background(.black.opacity(0.35), in: Circle())
        .accessibilityLabel("More actions")
    }
  }
}

struct LiveShortCommentsSheet: View {
  let onSeek: (Double) -> Void
  let onChannel: (String) -> Void
  @StateObject private var session: LiveCommentsSession
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL

  init(
    short: LiveVideoItem,
    dependencies: AppDependencies,
    onSeek: @escaping (Double) -> Void,
    onChannel: @escaping (String) -> Void
  ) {
    self.onSeek = onSeek
    self.onChannel = onChannel
    _session = StateObject(wrappedValue: LiveCommentsSession(videoURL: short.url, dependencies: dependencies))
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        LiveCommentsSectionView(
          session: session,
          onChannel: onChannel,
          onSeekTimestamp: onSeek,
          onOpenURL: { openURL($0) }
        )
        .equatable()
        .padding(16)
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
