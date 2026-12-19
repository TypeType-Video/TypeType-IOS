import SwiftUI

struct LiveSponsorBlockEditorView: View {
  @ObservedObject var editor: LiveSponsorBlockEditorViewModel
  let controller: LivePlayerController

  private static let previewLead: TimeInterval = 2
  private static let guidelines = URL(string: "https://wiki.sponsor.ajay.app/w/Guidelines")

  var body: some View {
    Form {
      if editor.hasAcceptedNotice {
        draftSection
      } else {
        noticeSection
      }
      segmentsSection
    }
    .liveGroupedList()
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle("Segments in this video")
    .navigationBarTitleDisplayMode(.inline)
    .sensoryFeedback(.success, trigger: editor.sending) { $1 == .sent }
    .sensoryFeedback(.selection, trigger: editor.votes)
    .accessibilityIdentifier("live.sponsorblock.editor")
  }

  private var noticeSection: some View {
    LiveSection {
      Text("Segments and votes go straight from this device to SponsorBlock, a public project. It sees your IP address and the video. Everything you send is signed with one private ID for your account.")
        .font(.subheadline)
      Button("Understood, continue") { withAnimation { editor.acceptNotice() } }
        .accessibilityIdentifier("live.sponsorblock.accept")
    } header: { Text("Before you send").liveSectionHeader() }
  }

  private var draftSection: some View {
    LiveSection {
      Picker("Category", selection: $editor.category) {
        Text("Choose").tag("")
        ForEach(LiveSponsorBlockDraft.categories, id: \.self) { category in
          Text(LiveSponsorBlockPolicy.title(for: category)).tag(category)
        }
      }
      LiveSponsorBlockTimeRow(title: editor.isHighlight ? "Moment" : "Start", text: $editor.start, now: now)
      if !editor.isHighlight {
        LiveSponsorBlockTimeRow(title: "End", text: $editor.end, now: now)
      }
      Button("Preview", systemImage: "play") { preview() }
        .foregroundStyle(tint(editor.draft != nil))
        .disabled(editor.draft == nil)
        .accessibilityHint("Plays from two seconds before the segment.")
      Button {
        Task { await editor.send() }
      } label: {
        HStack {
          Label("Send", systemImage: "paperplane")
          Spacer()
          if editor.sending == .sending { ProgressView() }
        }
      }
      .foregroundStyle(tint(editor.canSend))
      .disabled(!editor.canSend)
      .accessibilityIdentifier("live.sponsorblock.send")
    } header: {
      Text("Add a segment").liveSectionHeader()
    } footer: {
      footer
    }
  }

  @ViewBuilder
  private var footer: some View {
    switch editor.sending {
    case let .failed(message):
      Text(verbatim: message).liveSettingsFooter()
    case .sent:
      Text("Segment sent. Thank you!").liveSettingsFooter()
    case .idle, .sending:
      if editor.showsTimeHelp {
        Text("Write the times like 1:23, with an end after the start and inside the video.").liveSettingsFooter()
      } else if let guidelines = Self.guidelines {
        Link("SponsorBlock guidelines", destination: guidelines)
          .font(.footnote)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
  }

  private var segmentsSection: some View {
    LiveSection {
      if editor.segments.isEmpty {
        Text("No segments yet.").foregroundStyle(.secondary)
      }
      ForEach(editor.segments) { segment in
        LiveSponsorBlockSegmentRow(
          segment: segment,
          choice: segment.uuid.flatMap { editor.votes[$0] } ?? .none,
          canVote: editor.hasAcceptedNotice && segment.uuid != nil,
          onSeek: { controller.seek(to: segment.startTime / 1_000) },
          onVote: { choice in Task { await editor.vote(choice, on: segment) } }
        )
      }
    } header: {
      Text("Known segments").liveSectionHeader()
    } footer: {
      if let error = editor.voteError { Text(verbatim: error).liveSettingsFooter() }
    }
  }

  private func tint(_ isEnabled: Bool) -> AnyShapeStyle {
    isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary)
  }

  private func now() -> String {
    LiveSponsorBlockTime.text((controller.position * 10).rounded() * 100)
  }

  private func preview() {
    guard let draft = editor.draft else { return }
    controller.seek(to: max(draft.startMS / 1_000 - Self.previewLead, 0))
    if controller.state == .paused { controller.togglePlayback() }
  }
}
