import SwiftUI

struct LiveValueRow<Title: View, Value: View>: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @ViewBuilder let title: Title
  @ViewBuilder let value: Value

  var body: some View {
    let layout = dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: LiveSpace.tight))
      : AnyLayout(HStackLayout(spacing: LiveSpace.small))
    layout {
      title.frame(maxWidth: .infinity, alignment: .leading)
      value
    }
  }
}
