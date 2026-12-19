import SwiftUI

struct LiveWatchSectionPlaceholder: View {
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      ForEach(0..<3, id: \.self) { _ in
        HStack(alignment: .top, spacing: 12) {
          TypeTypeSkeleton(cornerRadius: 10).frame(width: 148, height: 148 * 9 / 16)
          VStack(alignment: .leading, spacing: 6) {
            TypeTypeSkeleton(cornerRadius: 4).frame(height: 12)
            TypeTypeSkeleton(cornerRadius: 4).frame(width: 120, height: 10)
          }
        }
      }
    }
    .accessibilityLabel("Loading related videos")
  }
}
