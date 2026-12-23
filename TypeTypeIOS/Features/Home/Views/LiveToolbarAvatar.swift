import SwiftUI

struct LiveToolbarAvatar: View {
  @Environment(\.themePalette) private var palette
  let user: AuthUser?
  let size: CGFloat

  var body: some View {
    Group {
      if let code = user?.avatarCode,
        user?.avatarType?.lowercased() == "emoji",
        let glyph = LiveAvatar.emoji(fromHexCode: code)
      {
        Text(glyph)
          .font(.system(size: size * 0.5))
      } else if let url = user?.avatarURL {
        LiveRemoteImage(url: url)
          .frame(width: size, height: size)
      } else {
        Image(systemName: "person.fill")
          .font(.system(size: size * 0.45))
          .foregroundStyle(.secondary)
      }
    }
    .frame(width: size, height: size)
    .background(palette.groupedSurface, in: Circle())
    .clipShape(Circle())
  }
}
