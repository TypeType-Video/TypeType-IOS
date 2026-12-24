import SwiftUI

// The logo and the name of the app, which VoiceOver reads as one word.
struct LiveBrand: View {
  enum Place {
    case page
    case bar
  }

  let place: Place
  @ScaledMetric(relativeTo: .largeTitle) private var pageMark: CGFloat = 40
  @ScaledMetric(relativeTo: .headline) private var barMark: CGFloat = 26

  // The drawing leaves an empty eighth on each side of the television.
  private var mark: CGFloat { place == .page ? pageMark : barMark }
  private var margin: CGFloat { mark * 24 / 256 }

  var body: some View {
    HStack(spacing: place == .page ? LiveSpace.tight : LiveSpace.hair) {
      Image("TypeTypeLogo")
        .resizable()
        .scaledToFit()
        .frame(width: mark, height: mark)
        .padding(.horizontal, -margin)
        .offset(y: -mark / 32)
      Text(verbatim: "TypeType")
        .liveText(place == .page ? .page : .title)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: "TypeType"))
    .accessibilityAddTraits(.isHeader)
  }
}

// The app signs the top of its first page. The choices of the page stand beside the name, or under it when the text is
// too large for one line.
struct LiveBrandHeading<Choices: View>: View {
  let value: String
  let hasChoices: Bool
  @Binding var isPast: Bool
  @ViewBuilder let choices: () -> Choices

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: LiveSpace.small) { parts }
      VStack(alignment: .leading, spacing: 0) { parts }
    }
    // Beside a list that takes all the height, the name would shrink instead of keeping its size.
    .fixedSize(horizontal: false, vertical: true)
    .frame(minHeight: LiveTarget.minimum)
    .frame(maxWidth: .infinity, alignment: .leading)
    .livePassesUnderBar($isPast)
  }

  // Once under the bar the name is read there: both at once would say it twice.
  @ViewBuilder private var parts: some View {
    LiveBrand(place: .page).accessibilityHidden(isPast)
    if hasChoices {
      Menu(content: choices) { label }
        .buttonStyle(.plain)
        .accessibilityLabel("Video service")
        .accessibilityValue(Text(verbatim: value))
        .accessibilityHint("Shows the choices for this page.")
        .accessibilityIdentifier("live.home.service")
    }
  }

  private var label: some View {
    HStack(spacing: LiveSpace.hair) {
      Text(verbatim: value).lineLimit(1)
      Image(systemName: "chevron.down").imageScale(.small)
    }
    .liveText(.title)
    .foregroundStyle(.secondary)
    .frame(minHeight: LiveTarget.minimum)
    .contentShape(Rectangle())
  }
}
