import SwiftUI

extension View {
  // On the content of a horizontal scroll view: says which sides have more to show.
  func liveReportsHiddenEdges(_ hidden: Binding<LiveHiddenEdges>) -> some View {
    background {
      GeometryReader { proxy in
        let bounds = proxy.bounds(of: .scrollView(axis: .horizontal)) ?? CGRect(origin: .zero, size: proxy.size)
        let edges = LiveHiddenEdges(leading: bounds.minX > 1, trailing: bounds.maxX < proxy.size.width - 1)
        Color.clear.onChange(of: edges, initial: true) { _, new in hidden.wrappedValue = new }
      }
    }
  }

  func liveFades(_ hidden: LiveHiddenEdges) -> some View {
    mask {
      HStack(spacing: 0) {
        LinearGradient(colors: [hidden.leading ? .clear : .black, .black], startPoint: .leading, endPoint: .trailing)
          .frame(width: LiveSpace.section)
        Rectangle()
        LinearGradient(colors: [.black, hidden.trailing ? .clear : .black], startPoint: .leading, endPoint: .trailing)
          .frame(width: LiveSpace.section)
      }
      .animation(LiveMotion.quick.current, value: hidden)
    }
  }
}

struct LiveHiddenEdges: Equatable {
  var leading = false
  var trailing = false
}
