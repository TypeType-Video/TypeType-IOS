import SwiftUI

struct LiveAppearancePreview: View {
  @Environment(\.themePalette) private var palette

  var body: some View {
    VStack(spacing: 0) {
      videoCard
        .padding(14)
      Spacer(minLength: 0)
      tabBar
    }
    .frame(height: 252)
    .dynamicTypeSize(.large)
    .background(palette.background)
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 26, style: .continuous)
        .strokeBorder(palette.separator, lineWidth: 1)
    }
    .liveMotion(.natural, value: palette)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("Preview of the selected appearance"))
    .accessibilityIdentifier("live.settings.appearance.preview")
  }

  private var videoCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      ZStack(alignment: .bottomLeading) {
        lake
          .overlay {
            Image(systemName: "play.fill")
              .font(.title2)
              .foregroundStyle(.white)
          }
          .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
        ProgressView(value: 0.42)
          .tint(palette.accent)
          .padding(10)
      }
      .frame(height: 112)

      HStack(alignment: .top, spacing: 10) {
        Circle()
          .fill(palette.elevatedSurface)
          .frame(width: 30, height: 30)
        VStack(alignment: .leading, spacing: 3) {
          Text("A calm evening by the lake")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.textPrimary)
            .lineLimit(1)
          Text("TypeType · 12K views")
            .font(.caption)
            .foregroundStyle(palette.textSecondary)
            .lineLimit(1)
        }
      }
    }
    .padding(10)
    .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
  }

  // The video of the preview keeps its own colours, as real ones do.
  private var lake: some View {
    VStack(spacing: 0) {
      LinearGradient(
        colors: [Color(red: 0.19, green: 0.18, blue: 0.40), Color(red: 0.72, green: 0.36, blue: 0.45), Color(red: 0.97, green: 0.66, blue: 0.42)],
        startPoint: .top, endPoint: .bottom
      )
      .overlay(alignment: .bottomTrailing) {
        Circle().fill(Color(red: 1, green: 0.87, blue: 0.66)).frame(width: 44, height: 44).offset(x: -52, y: 20)
      }
      .clipped()
      .frame(maxHeight: .infinity)
      LinearGradient(
        colors: [Color(red: 0.60, green: 0.34, blue: 0.44), Color(red: 0.12, green: 0.13, blue: 0.29)], startPoint: .top, endPoint: .bottom
      )
      .frame(height: 38)
    }
  }

  private var tabBar: some View {
    HStack {
      ForEach(Array(Self.tabs.enumerated()), id: \.offset) { index, symbol in
        Image(systemName: symbol)
          .font(.system(size: 17, weight: .semibold))
          .foregroundStyle(index == 0 ? palette.accent : palette.textSecondary)
          .frame(maxWidth: .infinity)
      }
    }
    .padding(.vertical, 12)
    .background(palette.elevatedSurface)
  }

  private static let tabs = ["house.fill", "play.square.stack", "dot.radiowaves.left.and.right", "rectangle.stack.badge.play", "magnifyingglass"]
}
