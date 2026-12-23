import SwiftUI

struct LiveTwitchLinkCard: View {
  let title: LocalizedStringKey
  let message: LocalizedStringKey
  var systemImage = "person.crop.circle.badge.plus"
  var tint = Color.primary

  var body: some View {
    NavigationLink(value: LiveTwitchRoute.linkAccount) {
      HStack(spacing: LiveSpace.small) {
        Image(systemName: systemImage)
          .font(.title2)
          .foregroundStyle(tint)
          .frame(width: 44, height: 44)
          .background(tint.opacity(0.1), in: Circle())
        VStack(alignment: .leading, spacing: 2) {
          Text(title).liveText(.strong)
          Text(message)
            .liveText(.detail)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
        }
        Spacer(minLength: 0)
        Image(systemName: "chevron.right").liveText(.detail).fontWeight(.semibold).foregroundStyle(.tertiary)
      }
      .padding(LiveSpace.small)
      .background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .combine)
    .accessibilityHint(Text("Opens Linked accounts."))
  }
}
