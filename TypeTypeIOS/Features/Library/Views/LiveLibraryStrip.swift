import SwiftUI

struct LiveLibraryStrip: View {
  let sections: [LiveLibrarySection]
  let section: LiveLibrarySection
  let position: LivePagerPosition
  let count: (LiveLibrarySection) -> Int?
  let onSelect: (LiveLibrarySection) -> Void
  @State private var names: CGFloat = 0
  @State private var room: CGFloat = 0
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ScrollViewReader { reader in
      ScrollView(.horizontal) {
        HStack(spacing: LiveSpace.hair) {
          ForEach(sections, id: \.self) { item in
            chip(item)
              .anchorPreference(key: LiveChipFrames.self, value: .bounds) { [item: $0] }
          }
        }
        .backgroundPreferenceValue(LiveChipFrames.self) { frames in
          GeometryReader { proxy in
            LiveStripLight(position: position, sections: sections, frames: frames.mapValues { proxy[$0] })
          }
        }
        .padding(.horizontal, LiveSpace.regular)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { names = $0 }
      }
      .scrollIndicators(.hidden)
      .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { room = $0 }
      // The counts arrive after the names and push the last ones out of sight, sometimes while this already moves.
      .task(id: Place(section: section, names: names, room: room)) {
        // Asked while the strip still moves, a scroll is sometimes dropped: the second one is for that.
        for wait in [Duration.zero, .milliseconds(450)] {
          try? await Task.sleep(for: wait)
          guard !Task.isCancelled else { return }
          withAnimation(LiveMotion.natural.animation(reduced: reduceMotion)) { reader.scrollTo(section, anchor: .center) }
        }
      }
    }
    .padding(.vertical, LiveSpace.hair)
    .accessibilityIdentifier("live.library.strip")
  }

  private struct Place: Hashable {
    let section: LiveLibrarySection
    let names: CGFloat
    let room: CGFloat
  }

  private func chip(_ item: LiveLibrarySection) -> some View {
    let isSelected = item == section
    return Button { onSelect(item) } label: {
      HStack(spacing: LiveSpace.tight) {
        Image(systemName: item.systemImage)
          .symbolVariant(isSelected ? .fill : .none)
          .foregroundStyle(item.tint)
        Text(item.title).foregroundStyle(isSelected ? .primary : .secondary)
        if let count = count(item) {
          Text(count, format: .number).monospacedDigit().foregroundStyle(.secondary).fontWeight(.regular)
        }
      }
      .liveText(.strong)
      .lineLimit(1)
      .padding(.horizontal, LiveSpace.small)
      .frame(minHeight: LiveTarget.minimum)
      .contentShape(Capsule())
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(item.title)
    .accessibilityValue(item.spoken(count(item)))
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction(.default) { onSelect(item) }
    .accessibilityIdentifier("live.library.strip.\(item.rawValue)")
  }
}

private struct LiveChipFrames: PreferenceKey {
  static let defaultValue: [LiveLibrarySection: Anchor<CGRect>] = [:]

  static func reduce(value: inout [LiveLibrarySection: Anchor<CGRect>], nextValue: () -> [LiveLibrarySection: Anchor<CGRect>]) {
    value.merge(nextValue()) { _, new in new }
  }
}

// Slides and changes colour under the finger, at the pace of the pages.
private struct LiveStripLight: View {
  @ObservedObject var position: LivePagerPosition
  let sections: [LiveLibrarySection]
  let frames: [LiveLibrarySection: CGRect]

  var body: some View {
    let place = min(max(position.value, 0), CGFloat(max(sections.count - 1, 0)))
    let from = Int(place.rounded(.down)), to = min(from + 1, sections.count - 1), part = place - CGFloat(from)
    if sections.indices.contains(from), let start = frames[sections[from]], let end = frames[sections[to]] {
      ZStack {
        Capsule().fill(sections[from].tint.opacity(0.2 * (1 - part)))
        Capsule().fill(sections[to].tint.opacity(0.2 * part))
      }
      .frame(width: start.width + (end.width - start.width) * part, height: start.height)
      .offset(x: start.minX + (end.minX - start.minX) * part, y: start.minY)
    }
  }
}
