import SwiftUI

struct LiveAdminUserRow: View {
  let user: LiveAdminUser

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      LiveToolbarAvatar(user: picture, size: LiveTarget.minimum)
      LiveValueRow {
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: user.name).liveText(.strong)
          Text(verbatim: user.email)
            .liveText(.detail)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      } value: {
        if user.suspended {
          Text("Suspended").foregroundStyle(.red)
        } else if let role {
          Text(role).foregroundStyle(.secondary)
        }
      }
    }
    .liveText(.detail)
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("live.admin.user")
  }

  // Most people are plain users: only the others are worth a word.
  private var role: LocalizedStringKey? {
    switch user.role {
    case "admin": "Admin"
    case "moderator": "Moderator"
    default: nil
    }
  }

  private var picture: AuthUser {
    AuthUser(
      id: user.id, role: .user, publicUsername: user.publicUsername,
      avatarURL: user.avatarURL, avatarType: user.avatarType, avatarCode: user.avatarCode)
  }
}
