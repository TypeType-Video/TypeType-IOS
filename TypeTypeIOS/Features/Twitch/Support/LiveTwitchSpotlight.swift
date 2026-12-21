// The live on the large card: only a followed channel. Without one live the card stays away; a popular stranger there
// read as a followed channel, and the popular lives have their own section further down.
struct LiveTwitchSpotlight: Equatable {
  let stream: LiveTwitchStream?
  let others: [LiveTwitchStream]
  let isWaiting: Bool

  // Nothing is chosen before the followed channels have answered: the card would change under the finger.
  init(followed: [LiveTwitchStream], followedAnswered: Bool) {
    stream = followed.first
    others = Array(followed.dropFirst())
    isWaiting = stream == nil && !followedAnswered
  }
}
