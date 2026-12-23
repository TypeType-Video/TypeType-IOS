import SwiftUI

enum LiveOptionIcon {
  case system(String)
  case service(VideoService)

  var image: Image {
    switch self {
    case let .system(name): Image(systemName: name)
    case let .service(service): service.logo
    }
  }
}

struct LiveOptionMenu<Option: Hashable>: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let title: String
  @Binding var selection: Option
  let options: [(value: Option, label: String, icon: LiveOptionIcon?)]
  var help: LocalizedStringKey?
  var disabledReason: LocalizedStringKey?
  var opensList = false

  init(
    _ title: String,
    selection: Binding<Option>,
    options: [(Option, String)],
    help: LocalizedStringKey? = nil,
    disabledReason: LocalizedStringKey? = nil,
    opensList: Bool = false
  ) {
    self.title = title
    self._selection = selection
    self.options = options.map { (value: $0.0, label: $0.1, icon: nil) }
    self.help = help
    self.disabledReason = disabledReason
    self.opensList = opensList
  }

  init(
    _ title: String,
    selection: Binding<Option>,
    options: [(Option, String, LiveOptionIcon)],
    help: LocalizedStringKey? = nil,
    disabledReason: LocalizedStringKey? = nil
  ) {
    self.title = title
    self._selection = selection
    self.options = options.map { (value: $0.0, label: $0.1, icon: $0.2) }
    self.help = help
    self.disabledReason = disabledReason
  }

  var body: some View {
    row
      .disabled(disabledReason != nil)
  }

  @ViewBuilder
  private var row: some View {
    if opensList {
      NavigationLink {
        LiveOptionListPage(title: title, selection: $selection, options: options)
      } label: {
        LiveValueRow {
          LiveSettingText(title: LocalizedStringKey(title), detail: disabledReason ?? help)
        } value: {
          Text(currentLabel).foregroundStyle(.secondary)
        }
      }
    } else {
      LiveValueRow {
        LiveSettingText(title: LocalizedStringKey(title), detail: disabledReason ?? help)
      } value: {
        Menu {
          Picker(selection: $selection) {
            ForEach(options.indices, id: \.self) { index in
              LiveOptionMenu.label(options[index]).tag(options[index].value)
            }
          } label: {
            EmptyView()
          }
          .pickerStyle(.inline)
        } label: {
          currentValue
        }
        .tint(.secondary)
        .accessibilityLabel(Text(LocalizedStringKey(title)))
        .accessibilityValue(Text(currentLabel))
      }
    }
  }

  private var currentValue: some View {
    HStack(spacing: LiveSpace.hair) {
      switch options.first(where: { $0.value == selection })?.icon {
      case let .system(name): Image(systemName: name)
      case let .service(service): LiveServiceLogo(service: service, size: 20)
      case nil: EmptyView()
      }
      Text(currentLabel)
      Image(systemName: "chevron.up.chevron.down")
        .liveText(.detail).fontWeight(.semibold)
    }
    .fixedSize(horizontal: !dynamicTypeSize.isAccessibilitySize, vertical: true)
    .multilineTextAlignment(.leading)
  }

  @ViewBuilder
  static func label(_ option: (value: Option, label: String, icon: LiveOptionIcon?)) -> some View {
    if let icon = option.icon {
      Label { Text(localized(option.label)) } icon: { icon.image }
    } else {
      Text(localized(option.label))
    }
  }

  private var currentLabel: String {
    Self.localized(options.first { $0.value == selection }?.label ?? "")
  }

  static func localized(_ key: String) -> String {
    Bundle.main.localizedString(forKey: key, value: nil, table: nil)
  }
}

struct LiveSettingText: View {
  let title: LocalizedStringKey
  var detail: LocalizedStringKey?

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(title)
      if let detail {
        Text(detail)
          .liveText(.detail)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

struct LiveOptionListPage<Option: Hashable>: View {
  let title: String
  @Binding var selection: Option
  let options: [(value: Option, label: String, icon: LiveOptionIcon?)]
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    List {
      LiveSection {
        ForEach(options.indices, id: \.self) { index in
          Button {
            selection = options[index].value
            dismiss()
          } label: {
            HStack {
              LiveOptionMenu<Option>.label(options[index])
                .foregroundStyle(Color.primary)
              Spacer()
              if options[index].value == selection {
                Image(systemName: "checkmark")
              }
            }
          }
          .accessibilityAddTraits(options[index].value == selection ? .isSelected : [])
        }
      }
    }
    .liveGroupedList()
    .navigationTitle(LocalizedStringKey(title))
    .navigationBarTitleDisplayMode(.inline)
  }
}
