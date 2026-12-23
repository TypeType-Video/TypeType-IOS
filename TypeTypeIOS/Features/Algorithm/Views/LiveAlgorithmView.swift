import SwiftUI

struct LiveAlgorithmView: View {
  @StateObject private var model: LiveAlgorithmViewModel

  init(service: LiveRecommenderServiceProtocol, feedback: LiveRecommenderFeedbackServiceProtocol?) {
    _model = StateObject(wrappedValue: LiveAlgorithmViewModel(service: service, feedback: feedback))
  }

  var body: some View {
    List {
      if model.loaded {
        content
      } else if let error = model.error {
        LivePageNotice.failure("Algorithm unavailable", message: error) { Task { await model.load() } }
          .listRowBackground(Color.clear)
      } else {
        ProgressView().frame(maxWidth: .infinity)
      }
    }
    .liveGroupedList()
    .navigationTitle("Algorithm")
    .navigationBarTitleDisplayMode(.inline)
    .task { await model.load() }
    .accessibilityIdentifier("live.algorithm")
  }

  @ViewBuilder
  private var content: some View {
    LiveSection {
      Toggle("Build my home page with an algorithm I choose", isOn: Binding(get: { model.settings.enabled }, set: model.setEnabled))
        .accessibilityIdentifier("live.algorithm.enabled")
    } footer: {
      Text("Experimental. The algorithm decides which videos appear on your home page and in what order. Nothing else changes: search, subscriptions and history stay the same.")
        .liveSettingsFooter()
    }
    if model.settings.enabled {
      LiveSection {
        ForEach(model.algorithms) { choice($0) }
        if let current = model.current, !current.parameters.isEmpty {
          NavigationLink { LiveAlgorithmParametersView(model: model, algorithm: current) } label: {
            Text("\(current.name) settings")
          }
        }
      } header: {
        Text("Home page algorithm").liveSectionHeader()
      }
    }
    LiveSection {
      NavigationLink { LiveAlgorithmDataView(model: model) } label: {
        LiveSettingText(title: "Data used", detail: "Review collected data and choose what the algorithm may use.")
      }
      NavigationLink { LiveAlgorithmTraceView(model: model) } label: {
        LiveSettingText(title: "How the last home page was built", detail: "Why each row is on the home page.")
      }
      NavigationLink { LiveAlgorithmOpinionsView(model: model) } label: {
        LiveSettingText(title: "My opinions", detail: "The opinions you gave on the home page. Nothing else is recorded.")
      }
    } footer: {
      if let error = model.error { Text(verbatim: error).liveSettingsFooter() }
    }
  }

  private func choice(_ algorithm: LiveRecommenderAlgorithm) -> some View {
    let isCurrent = algorithm.id == model.current?.id
    return Button { model.select(algorithm.id) } label: {
      HStack(alignment: .top) {
        VStack(alignment: .leading, spacing: LiveSpace.hair) {
          Text(verbatim: algorithm.name).liveText(.title)
          Text(verbatim: algorithm.description).liveText(.detail).foregroundStyle(.secondary)
          if isCurrent, let guide = algorithm.guide {
            Text(verbatim: [guide.forYouIf, guide.youWillSee, guide.goodToKnow].joined(separator: "\n"))
              .liveText(.detail)
              .padding(.top, LiveSpace.hair)
          }
        }
        Spacer()
        if isCurrent { Image(systemName: "checkmark").fontWeight(.semibold) }
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isCurrent ? .isSelected : [])
  }
}
