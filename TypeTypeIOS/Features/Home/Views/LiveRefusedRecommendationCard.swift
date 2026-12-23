import SwiftUI

struct LiveRefusedRecommendationCard: View {
  let state: LiveRecommendationRefusals.State
  let videoTitle: String
  let onExplain: (LiveRefusalReason) -> Void
  let onUndo: () -> Void
  @Environment(\.themePalette) private var palette

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.regular) {
      header
      if let reason = chosenReason {
        Label {
          Text("Noted: \(Text(reason.title))")
        } icon: {
          Image(systemName: "checkmark.circle.fill")
        }
        .liveText(.detail).fontWeight(.semibold)
        .foregroundStyle(palette.textPrimary)
        .padding(.horizontal, LiveSpace.small)
        .frame(minHeight: LiveTarget.minimum)
        .background(Color.primary.opacity(0.06), in: Capsule())
        .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .leading)))
      } else {
        reasons
          .transition(.opacity)
      }
    }
    .padding(LiveSpace.regular)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(palette.surface, in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
    .liveMotion(.natural, value: state)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.home.refused-card")
  }

  private var header: some View {
    HStack(alignment: .center, spacing: LiveSpace.small) {
      Image(systemName: "hand.thumbsdown.fill")
        .liveText(.strong)
        .foregroundStyle(palette.textSecondary)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text("Removed from your recommendations")
          .liveText(.strong)
          .foregroundStyle(palette.textPrimary)
          .lineLimit(2)
        Text(verbatim: videoTitle)
          .liveText(.detail)
          .foregroundStyle(palette.textSecondary)
          .lineLimit(1)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      undoButton
    }
  }

  @ViewBuilder
  private var undoButton: some View {
    if case .withdrawing = state {
      ProgressView()
        .frame(minWidth: 44, minHeight: LiveTarget.minimum)
    } else {
      Button(action: onUndo) {
        Text("Undo")
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(palette.textPrimary)
          .frame(minWidth: LiveTarget.minimum, minHeight: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .disabled(!isSaved)
      .accessibilityHint("Puts this video back in your recommendations")
    }
  }

  private var reasons: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      Text("Why? (if you wish)")
        .liveText(.detail).fontWeight(.semibold)
        .foregroundStyle(palette.textSecondary)
      let reasons = LiveRefusalReason.allCases
      Grid(horizontalSpacing: LiveSpace.tight, verticalSpacing: LiveSpace.tight) {
        ForEach(Array(stride(from: 0, to: reasons.count, by: 2)), id: \.self) { start in
          GridRow { ForEach(reasons[start..<min(start + 2, reasons.count)], content: answer) }
        }
      }
    }
  }

  private func answer(_ reason: LiveRefusalReason) -> some View {
    Button {
      onExplain(reason)
    } label: {
      Text(reason.title)
        .liveText(.detail).fontWeight(.semibold)
        .foregroundStyle(palette.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .padding(.horizontal, LiveSpace.small)
        .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
        .background(Color.primary.opacity(0.06), in: Capsule())
    }
    .buttonStyle(.plain)
    .disabled(!isSaved)
    .opacity(isSaved ? 1 : 0.5)
  }

  private var chosenReason: LiveRefusalReason? {
    if case let .saved(_, reason) = state { return reason }
    return nil
  }

  private var isSaved: Bool {
    if case .saved = state { return true }
    return false
  }
}
