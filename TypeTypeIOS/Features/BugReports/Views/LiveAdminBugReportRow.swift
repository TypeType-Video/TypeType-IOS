import SwiftUI

struct LiveAdminBugReportRow: View {
  let report: LiveAdminBugReport

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.hair) {
      Text(verbatim: report.description)
        .lineLimit(3)
      HStack(spacing: LiveSpace.hair) {
        Text(LiveBugReportWords.status(report.status))
          .fontWeight(.semibold)
          .foregroundStyle(isDone ? .secondary : .primary)
        Text(verbatim: "·")
        Text(LiveBugReportWords.category(report.category))
      }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      Text(verbatim: report.userEmail)
        .liveText(.detail)
        .foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("live.admin.bug-report")
  }

  private var isDone: Bool { ["fixed", "closed"].contains(report.status) }
}
