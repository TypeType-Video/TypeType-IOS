import SwiftUI

struct LiveRemoteImage: View {
  let url: URL?
  let contentMode: ContentMode
  @State private var loaded: Loaded?
  @State private var failedURL: URL?
  @Environment(\.displayScale) private var displayScale
  @Environment(\.imagePipeline) private var pipeline

  init(url: URL?, contentMode: ContentMode = .fill) {
    self.url = url
    self.contentMode = contentMode
  }

  var body: some View {
    GeometryReader { proxy in
      let pixels = max(proxy.size.width, proxy.size.height) * displayScale
      ZStack {
        if let image = shownImage(pixels) {
          Image(uiImage: image)
            .resizable()
            .aspectRatio(contentMode: contentMode)
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .transition(.opacity)
        } else if url == nil || failedURL == url {
          LiveMissingImage(size: proxy.size)
        } else {
          TypeTypeSkeleton()
        }
      }
      .task(id: LoadKey(url: url, pixels: pixels)) {
        await load(pixels)
      }
    }
  }

  private struct LoadKey: Hashable {
    let url: URL?
    let pixels: CGFloat
  }

  private struct Loaded {
    let url: URL?
    let image: UIImage
  }

  // Never another URL's picture: a reused view would show the previous channel until the new one arrives.
  private func shownImage(_ pixels: CGFloat) -> UIImage? {
    if let loaded, loaded.url == url { return loaded.image }
    return cached(pixels) ?? LiveImageURLResolver.resolve(url).flatMap(pipeline.standIn)
  }

  private func cached(_ pixels: CGFloat) -> UIImage? {
    guard let url = LiveImageURLResolver.resolve(url), pixels > 0 else { return nil }
    return pipeline.cachedImage(for: url, maxPixelSize: pixels)
  }

  // A layout change (an expanding description) resizes the view and restarts this task: a zero size is not a
  // failure, and a superseded load must not overwrite what a newer one showed.
  private func load(_ pixels: CGFloat) async {
    let requested = url
    guard pixels > 0 else { return }
    guard let resolved = LiveImageURLResolver.resolve(requested) else {
      failedURL = requested
      return
    }
    // Held here as well: the shared cache drops pictures under pressure while they are still on screen.
    if let image = cached(pixels) {
      show(image, for: requested, animated: false)
      return
    }
    for delay in [.zero] + LiveImageRetry.delays {
      if delay > .zero { try? await Task.sleep(for: delay) }
      guard !Task.isCancelled else { return }
      for candidate in LiveImageCandidates.all(for: resolved) {
        let image = await pipeline.image(for: candidate, maxPixelSize: pixels)
        guard !Task.isCancelled, requested == url else { return }
        if let image {
          show(image, for: requested, animated: true)
          return
        }
      }
      if loaded?.url != requested { failedURL = requested }
    }
  }

  private func show(_ image: UIImage, for requested: URL?, animated: Bool) {
    withAnimation(animated ? .easeOut(duration: 0.2) : nil) {
      loaded = Loaded(url: requested, image: image)
      failedURL = nil
    }
  }
}

private struct LiveMissingImage: View {
  let size: CGSize
  @Environment(\.themePalette) private var palette

  // Only channels and people come in a square.
  private var isAvatar: Bool { abs(size.width - size.height) <= size.height * 0.1 }

  var body: some View {
    ZStack {
      palette.groupedSurface
      Image(systemName: isAvatar ? "person.fill" : "play.tv")
        .font(.system(size: min(size.width, size.height) * 0.34, weight: .regular))
        .foregroundStyle(.tertiary)
    }
    .accessibilityHidden(true)
  }
}
