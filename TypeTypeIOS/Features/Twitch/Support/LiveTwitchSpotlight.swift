// The live on the large card, always from a followed channel.
struct LiveTwitchSpotlight: Equatable {
  let stream: LiveTwitchStream?
  let others: [LiveTwitchStream]

  init(followed: [LiveTwitchStream]) {
    stream = followed.first
    others = Array(followed.dropFirst())
  }
}
