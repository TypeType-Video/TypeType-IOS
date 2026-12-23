import SwiftUI

struct LiveSearchSuggestionView: View {
  @Environment(\.themePalette) private var palette
  let query: String
  let suggestion: String
  let isCorrected: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      HStack(spacing: LiveSpace.small) {
        Image(systemName: "text.magnifyingglass")
        VStack(alignment: .leading, spacing: 2) {
          (isCorrected ? Text("Showing corrected results") : Text("Did you mean?"))
            .liveText(.detail)
            .foregroundStyle(.secondary)
          Text(suggestion)
            .liveText(.strong)
            .foregroundStyle(.primary)
          if isCorrected {
            Text("Search instead for “\(query)”")
              .liveText(.detail)
              .foregroundStyle(.secondary)
          }
        }
        Spacer()
        Image(systemName: "chevron.right")
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(.tertiary)
      }
      .padding(LiveSpace.small)
      .background(
        palette.accent.opacity(0.12),
        in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail)
      )
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("live.search.suggestion")
  }
}
