import SwiftUI

struct LiveWatchUpNextHeader: View {
  let controller: LivePlayerController

  var body: some View {
    HStack {
      Text("Up next").livePageSectionTitle()
      Spacer(minLength: 0)
      LiveAutoplayToggle(controller: controller)
    }
  }
}

private struct LiveAutoplayToggle: View {
  @ObservedObject var controller: LivePlayerController

  var body: some View {
    Toggle(isOn: Binding(get: { controller.autoplayEnabled }, set: { controller.setAutoplay($0) })) {
      Label("Autoplay", systemImage: "infinity")
    }
    .toggleStyle(LiveQuietToggleStyle())
    .accessibilityIdentifier("live.video.upnext.autoplay")
  }
}

// Only the sign lights up when on: a filled button would draw the eye away from the picture.
private struct LiveQuietToggleStyle: ToggleStyle {
  @Environment(\.themePalette) private var palette

  func makeBody(configuration: Configuration) -> some View {
    Button { configuration.isOn.toggle() } label: {
      ViewThatFits(in: .horizontal) {
        configuration.label.fixedSize()
        configuration.label.labelStyle(.iconOnly)
      }
      .labelStyle(LiveSignLabelStyle(sign: configuration.isOn ? palette.accent : .secondary))
      .liveText(.strong)
      .foregroundStyle(configuration.isOn ? .primary : .secondary)
      .frame(minHeight: LiveTarget.minimum)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(.isToggle)
    .accessibilityValue(configuration.isOn ? Text("On") : Text("Off"))
  }
}

private struct LiveSignLabelStyle: LabelStyle {
  let sign: Color

  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: LiveSpace.hair) {
      configuration.icon.foregroundStyle(sign)
      configuration.title
    }
  }
}
