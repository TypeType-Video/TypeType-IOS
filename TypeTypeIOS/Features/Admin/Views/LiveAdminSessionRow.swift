import SwiftUI

struct LiveAdminSessionRow: View {
  let session: LiveAdminSession

  var body: some View {
    HStack(alignment: .top, spacing: LiveSpace.small) {
      if let playing = session.nowPlaying {
        LiveRemoteImage(url: playing.thumbnail.flatMap(URL.init(string:)))
          .frame(width: 96, height: 54)
          .clipShape(RoundedRectangle(cornerRadius: LiveSpace.tight, style: .continuous))
          .accessibilityHidden(true)
      } else {
        Image(systemName: deviceSymbol)
          .font(.title3)
          .foregroundStyle(.secondary)
          .frame(width: 96, height: 54)
          .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: LiveSpace.tight, style: .continuous))
          .accessibilityHidden(true)
      }
      VStack(alignment: .leading, spacing: 2) {
        HStack(alignment: .firstTextBaseline) {
          Text(session.username ?? String(localized: "Anonymous")).liveText(.strong)
          Spacer(minLength: LiveSpace.tight)
          Text(activityDate.formatted(.relative(presentation: .named)))
            .liveText(.detail)
            .foregroundStyle(.secondary)
        }
        if let playing = session.nowPlaying {
          Text("\(Image(systemName: playing.paused ? "pause.fill" : "play.fill")) \(playing.title)")
            .liveText(.detail)
            .lineLimit(2)
            .accessibilityLabel(playing.paused ? Text("Paused: \(playing.title)") : Text("Playing: \(playing.title)"))
        }
        Text(verbatim: details)
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("live.admin.session")
  }

  private var details: String {
    [session.deviceName, [session.clientName, session.clientVersion].compactMap { $0 }.joined(separator: " "), session.remoteAddress]
      .compactMap { $0 }
      .filter { !$0.isEmpty }
      .joined(separator: " · ")
  }

  private var activityDate: Date {
    let value = session.lastActivityAt > 10_000_000_000
      ? TimeInterval(session.lastActivityAt) / 1_000
      : TimeInterval(session.lastActivityAt)
    return Date(timeIntervalSince1970: value)
  }

  private var deviceSymbol: String {
    switch session.deviceType?.lowercased() {
    case "mobile", "phone": return "iphone"
    case "tablet": return "ipad"
    case "tv": return "tv"
    default: return "desktopcomputer"
    }
  }
}
