import Combine
import Foundation

@MainActor
final class ServerSetupViewModel: ObservableObject {
  enum Check: Equatable {
    case idle
    case checking
    case found(InstanceMetadata)
    case silent
  }

  @Published var name = ""
  @Published var url = ""
  @Published private(set) var check = Check.idle
  @Published private(set) var isConnecting = false
  @Published private(set) var errorMessage: String?
  private let settling: Duration

  init(settling: Duration = .milliseconds(900)) {
    self.settling = settling
  }

  private var address: String { url.trimmingCharacters(in: .whitespacesAndNewlines) }

  var canConnect: Bool { !address.isEmpty && !isConnecting }

  // Runs again at each letter: the address is only asked once the typing has stopped.
  func verify(using coordinator: RootCoordinator) async {
    errorMessage = nil
    if !address.isEmpty { coordinator.connectionError = nil }
    check = .idle
    guard address.count > 3, address.contains(".") || address.contains(":") else { return }
    do {
      try await Task.sleep(for: settling)
      guard let server = try? coordinator.dependencies.serverStore.makeServer(name: "", urlInput: address),
        let baseURL = server.baseURL
      else { return }
      check = .checking
      let metadata = try await coordinator.dependencies.serverProbeService.probe(baseURL: baseURL)
      try Task.checkCancellation()
      check = .found(metadata)
    } catch {
      if !Task.isCancelled { check = .silent }
    }
  }

  func connect(using coordinator: RootCoordinator) async {
    guard canConnect else { return }
    isConnecting = true
    errorMessage = nil
    do {
      var known: InstanceMetadata?
      if case let .found(metadata) = check { known = metadata }
      try await coordinator.addServer(name: name, urlInput: url, metadata: known)
      name = ""
      url = ""
    } catch {
      errorMessage = error.localizedDescription
    }
    isConnecting = false
  }
}
