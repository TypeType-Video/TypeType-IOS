import SwiftUI

// A page with nothing to list keeps its title, for the choices behind it may be the way out.
struct LiveHeadedNotice<Heading: View, Notice: View>: View {
  let refresh: () async -> Void
  @ViewBuilder let heading: () -> Heading
  @ViewBuilder let notice: () -> Notice

  var body: some View {
    GeometryReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: 0) {
          heading()
          Spacer(minLength: LiveSpace.regular)
          notice().fixedSize(horizontal: false, vertical: true)
          Spacer(minLength: LiveSpace.regular)
        }
        .padding(.horizontal, LiveSpace.regular)
        .frame(minHeight: proxy.size.height)
      }
      .refreshable { await refresh() }
    }
    .background(LiveThemeBackground().ignoresSafeArea())
  }
}
