import SwiftUI

struct LiveAdminAccessUserRow: View {
  let user: LiveAdminAllowListUser

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      VStack(alignment: .leading, spacing: 2) {
        Text(user.name)
          .liveText(.strong)
          .foregroundStyle(.primary)
        Text(user.email)
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
      Spacer()
      Text(
        user.accessMode == "allow_list"
          ? "Restricted"
          : "Unrestricted"
      )
      .liveText(.detail).fontWeight(.semibold)
      .foregroundStyle(.secondary)
    }
    .contentShape(Rectangle())
  }
}
