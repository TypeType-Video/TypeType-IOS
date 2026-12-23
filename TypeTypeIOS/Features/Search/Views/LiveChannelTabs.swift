import SwiftUI

struct LiveChannelTabs: View {
  @ObservedObject var viewModel: LiveChannelViewModel

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      LiveTextTabs(
        values: tabs, selection: viewModel.selectedTab, title: { LocalizedStringKey($0.title) },
        identifier: { "live.channel.tab.\($0.rawValue)" }
      ) { tab in
        Task { await viewModel.selectTab(tab) }
      }
      .padding(gutter)
      .mask { edges }
      .padding(gutter.negated)
      if showsSort { sortMenu }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(Text("Channel section"))
    .accessibilityIdentifier("live.channel.tabs")
  }

  private var showsSort: Bool { viewModel.selectedTab == .videos && viewModel.submittedQuery.isEmpty }

  // The words slide to the edge of the screen, but never under the order button.
  private var gutter: EdgeInsets {
    EdgeInsets(top: 0, leading: LiveSpace.regular, bottom: 0, trailing: showsSort ? 0 : LiveSpace.regular)
  }

  private var edges: some View {
    HStack(spacing: 0) {
      Rectangle()
      if showsSort {
        LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
          .frame(width: LiveSpace.wide)
      }
    }
  }

  private var sortMenu: some View {
    Menu {
      Picker("Video order", selection: Binding(
        get: { viewModel.sort },
        set: { sort in Task { await viewModel.selectSort(sort) } }
      )) {
        ForEach(LiveChannelSort.allCases) { sort in
          Text(LocalizedStringKey(sort.title)).tag(sort)
        }
      }
      .pickerStyle(.inline)
    } label: {
      Image(systemName: "arrow.up.arrow.down")
        .font(.body.weight(.medium))
        .foregroundStyle(Color.primary)
        .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .accessibilityLabel(Text("Video order"))
    .accessibilityValue(Text(LocalizedStringKey(viewModel.sort.title)))
    .accessibilityIdentifier("live.channel.sort")
  }

  private var tabs: [LiveChannelTab] {
    let isYouTube = LiveChannelRequestURLBuilder.isYouTube(viewModel.channelURL)
    return LiveChannelTab.allCases.filter { tab in
      switch tab {
      case .about: true
      case .courses: isYouTube && viewModel.channel?.hasCourses == true
      default: isYouTube
      }
    }
  }
}

private extension EdgeInsets {
  var negated: EdgeInsets { EdgeInsets(top: -top, leading: -leading, bottom: -bottom, trailing: -trailing) }
}
