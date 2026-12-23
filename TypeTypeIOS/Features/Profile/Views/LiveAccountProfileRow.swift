import SwiftUI

struct LiveAccountProfileRow: View {
  let profile: AccountProfileItem
  let isSwitching: Bool
  let onSwitch: () -> Void
  let onSetDefault: () -> Void
  let onRename: () -> Void
  let onDelete: () -> Void

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      Button(action: onSwitch) {
        HStack(spacing: LiveSpace.small) {
          LiveToolbarAvatar(user: picture, size: LiveTarget.minimum)
          VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: profile.name).liveText(.strong)
            if profile.isDefault {
              Text("Opens first").liveText(.detail).foregroundStyle(.secondary)
            }
          }
          Spacer(minLength: 0)
          if profile.isActive {
            Image(systemName: "checkmark").fontWeight(.semibold)
          } else if isSwitching {
            ProgressView()
          }
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityElement(children: .combine)
      .accessibilityHint(profile.isActive ? Text("This profile is active.") : Text("Switch to profile"))
      .accessibilityAddTraits(profile.isActive ? .isSelected : [])
      Menu {
        actions
      } label: {
        Image(systemName: "ellipsis")
          .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .tint(.primary)
      .accessibilityLabel("More actions")
    }
    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
      if !profile.isActive {
        Button(role: .destructive) {
          onDelete()
        } label: {
          Label("Delete", systemImage: "trash")
        }
      }
      Button {
        onSetDefault()
      } label: {
        Label("Default", systemImage: "star")
      }
      .tint(.orange)
      Button {
        onRename()
      } label: {
        Label("Rename", systemImage: "pencil")
      }
      .tint(.blue)
    }
    .contextMenu { actions }
  }

  @ViewBuilder private var actions: some View {
    if !profile.isDefault {
      Button(action: onSetDefault) {
        Label("Set as default", systemImage: "star")
      }
    }
    Button {
      onRename()
    } label: {
      Label("Rename", systemImage: "pencil")
    }
    if !profile.isActive {
      Button(role: .destructive) {
        onDelete()
      } label: {
        Label("Delete profile", systemImage: "trash")
      }
    }
  }

  private var picture: AuthUser {
    AuthUser(
      id: profile.id, role: .user, publicUsername: profile.publicUsername,
      avatarURL: profile.avatarURL, avatarType: profile.avatarType, avatarCode: profile.avatarCode)
  }
}
