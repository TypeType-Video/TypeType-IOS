import SwiftUI

// What the downloads take on this device, next to what is left.
struct LiveStorageSummary: View {
  let used: Int64
  let removesAll: (() -> Void)?
  @State private var free: Int64?
  @Environment(\.themePalette) private var palette

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 0) {
          Text(verbatim: LiveDownloadTexts.size(used))
            .liveText(.section)
            .monospacedDigit()
            .contentTransition(.numericText())
          Text("On this device").liveText(.detail).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        Spacer(minLength: LiveSpace.small)
        if let free { Text("\(LiveDownloadTexts.size(free)) free").liveText(.detail).foregroundStyle(.secondary) }
      }
      if let free {
        GeometryReader { proxy in
          Capsule().fill(palette.elevatedSurface)
          Capsule()
            .fill(palette.accent)
            .frame(width: max(proxy.size.width * CGFloat(Double(used) / Double(max(used + free, 1))), used > 0 ? 6 : 0))
        }
        .frame(height: 6)
        .accessibilityHidden(true)
      }
      if let removesAll {
        Button("Delete all", role: .destructive, action: removesAll)
          .liveText(.strong)
          .buttonStyle(.borderless)
          .frame(minHeight: LiveTarget.minimum)
          .accessibilityIdentifier("live.downloads.delete-all")
      }
    }
    .padding(LiveSpace.regular)
    .background(palette.surface, in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
    .task(id: used) { free = await Self.freeSpace() }
  }

  private static func freeSpace() async -> Int64? {
    await Task.detached {
      do {
        let values = try URL.homeDirectory.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values.volumeAvailableCapacityForImportantUsage
      } catch {
        AppLogger.app.failure("Reading the free space", error)
        return nil
      }
    }.value
  }
}
