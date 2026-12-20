// The live on the large card: one from a followed channel, or else the most popular one.
struct LiveTwitchSpotlight: Equatable {
  let stream: LiveTwitchStream?
  let others: [LiveTwitchStream]
  let isWaiting: Bool

  // Nothing is chosen before the followed channels have answered: the card would change under the finger.
  init(followed: [LiveTwitchStream], followedAnswered: Bool, popular: [LiveTwitchStream], popularAnswered: Bool) {
    stream = followed.first ?? (followedAnswered ? popular.first : nil)
    others = Array(followed.dropFirst())
    isWaiting = stream == nil && !(followedAnswered && popularAnswered)
  }
}
