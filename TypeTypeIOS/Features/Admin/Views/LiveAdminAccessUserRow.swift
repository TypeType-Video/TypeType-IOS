import SwiftUI

struct LiveAdminAccessUserRow: View {
  let user: LiveAdminAllowListUser

  var body: some View {
    LiveValueRow {
      VStack(alignment: .leading, spacing: 2) {
        Text(user.name)
          .liveText(.strong)
          .foregroundStyle(.primary)
        Text(user.email)
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
    } value: {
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
