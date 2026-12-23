import PhotosUI
import SwiftUI

struct LiveProfileAvatarSection: View {
  @Environment(\.themePalette) private var palette
  let user: AuthUser?
  @Binding var selectedPhoto: PhotosPickerItem?
  let isBusy: Bool
  let onEmoji: (String) -> Void
  let onClear: () -> Void
  @State private var choosesPhoto = false

  private var profileAvatar: some View {
    Group {
      if let glyph = emojiAvatarGlyph {
        Text(glyph)
          .font(.system(size: 52))
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(palette.groupedSurface)
      } else {
        LiveRemoteImage(url: user?.avatarURL)
      }
    }
    .frame(width: 104, height: 104)
    .clipShape(Circle())
  }

  private var emojiAvatarGlyph: String? {
    guard user?.avatarType?.lowercased() == "emoji",
      let code = user?.avatarCode,
      let glyph = LiveAvatar.emoji(fromHexCode: code)
    else { return nil }
    return glyph
  }

  private let emojis = [
    ("😀", "1F600"),
    ("🦊", "1F98A"),
    ("🐱", "1F431"),
    ("🐶", "1F436"),
    ("🚀", "1F680"),
    ("🎬", "1F3AC"),
    ("💻", "1F4BB"),
    ("🌍", "1F30D"),
  ]

  var body: some View {
    Section {
      VStack(spacing: LiveSpace.regular) {
        Menu {
          Button("Choose image", systemImage: "photo") { choosesPhoto = true }
          if hasAvatar {
            Button("Clear avatar", systemImage: "trash", role: .destructive, action: onClear)
          }
        } label: {
          profileAvatar
            .overlay(alignment: .bottomTrailing) {
              Image(systemName: isBusy ? "ellipsis" : "pencil")
                .liveText(.strong)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(palette.background)
                .frame(width: 32, height: 32)
                .background(.primary, in: Circle())
            }
        }
        .tint(.primary)
        .disabled(isBusy)
        .accessibilityLabel(Text("Avatar"))
        .accessibilityHint(Text("Changes or removes your picture."))
        .accessibilityIdentifier("live.profile.avatar")

        ScrollView(.horizontal) {
          HStack(spacing: LiveSpace.tight) {
            ForEach(emojis, id: \.1) { emoji, code in
              Button {
                onEmoji(code)
              } label: {
                Text(emoji)
                  .font(.title2)
                  .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
                  .background(.primary.opacity(code == user?.avatarCode ? 0.2 : 0.08), in: Circle())
              }
              .buttonStyle(LivePressStyle())
              .disabled(isBusy)
              .accessibilityLabel("Use \(emoji) avatar")
              .accessibilityAddTraits(code == user?.avatarCode ? .isSelected : [])
            }
          }
        }
        .scrollIndicators(.hidden)
      }
      .frame(maxWidth: .infinity)
      .liveBareRow()
    }
    .photosPicker(isPresented: $choosesPhoto, selection: $selectedPhoto, matching: .images)
  }

  private var hasAvatar: Bool { user?.avatarURL != nil || emojiAvatarGlyph != nil }
}
