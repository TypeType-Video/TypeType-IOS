import Foundation

protocol LiveRemoteTransport: Sendable {
  func openRemoteCommands(deviceID: String, name: String) async throws -> AsyncThrowingStream<UInt8, Error>
  func openRemoteEvents(deviceID: String) async throws -> AsyncThrowingStream<UInt8, Error>
}

enum LiveRemoteLinkStatus: Equatable {
  case connecting
  case connected
  case unsupported
  case refused
}

enum LiveRemoteLinkEvent: Equatable {
  case status(LiveRemoteLinkStatus)
  case command(LiveRemoteCommand)
}

enum LiveRemoteWatchEvent: Equatable {
  case state(LiveRemoteState)
  case gone
}

// Both streams reconnect after 1, 2, 4… up to 30 seconds, and stop for good on a 404: a server without the hub.
// A TV refused because the account already has its eight TVs tries again after a minute.
struct LiveRemoteStreams: Sendable {
  static let longestRetry: Duration = .seconds(30)
  static let refusedRetry: Duration = .seconds(60)

  let transport: LiveRemoteTransport
  var pause: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

  func commands(deviceID: String, name: @escaping @Sendable () async -> String) -> AsyncStream<LiveRemoteLinkEvent> {
    AsyncStream(bufferingPolicy: .bufferingNewest(64)) { continuation in
      let task = Task {
        var attempt = 0
        while !Task.isCancelled {
          continuation.yield(.status(.connecting))
          var wait = Self.backoff(attempt)
          do {
            let bytes = try await transport.openRemoteCommands(deviceID: deviceID, name: await name())
            var parser = LiveSSEParser()
            for try await byte in bytes {
              guard let event = parser.feed(byte) else { continue }
              if event.name == "hello" {
                attempt = 0
                continuation.yield(.status(.connected))
              } else if event.name == "command",
                let command = try? JSONDecoder().decode(LiveRemoteCommand.self, from: Data(event.data.utf8)) {
                continuation.yield(.command(command))
              }
            }
          } catch is CancellationError {
            break
          } catch let refusal as LiveChatRefused where refusal.status == 404 {
            continuation.yield(.status(.unsupported))
            break
          } catch let refusal as LiveChatRefused where refusal.status == 409 {
            continuation.yield(.status(.refused))
            wait = Self.refusedRetry
          } catch {}
          guard !Task.isCancelled else { break }
          attempt += 1
          guard (try? await pause(wait)) != nil else { break }
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }

  func watch(deviceID: String) -> AsyncStream<LiveRemoteWatchEvent> {
    AsyncStream(bufferingPolicy: .bufferingNewest(16)) { continuation in
      let task = Task {
        var attempt = 0
        while !Task.isCancelled {
          let isGone = await listen(to: deviceID) { state in
            attempt = 0
            continuation.yield(.state(state))
          }
          guard !Task.isCancelled else { break }
          if isGone {
            continuation.yield(.gone)
            break
          }
          let wait = Self.backoff(attempt)
          attempt += 1
          guard (try? await pause(wait)) != nil else { break }
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }

  // One line, without another try: it ends when the TV leaves or when the network drops.
  func states(deviceID: String) -> AsyncStream<LiveRemoteState> {
    AsyncStream(bufferingPolicy: .bufferingNewest(16)) { continuation in
      let task = Task {
        _ = await listen(to: deviceID) { continuation.yield($0) }
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }

  private func listen(to deviceID: String, onState: (LiveRemoteState) -> Void) async -> Bool {
    do {
      let bytes = try await transport.openRemoteEvents(deviceID: deviceID)
      var parser = LiveSSEParser()
      for try await byte in bytes {
        guard let event = parser.feed(byte) else { continue }
        if event.name == "gone" { return true }
        if event.name == "state", let state = try? JSONDecoder().decode(LiveRemoteState.self, from: Data(event.data.utf8)) {
          onState(state)
        }
      }
    } catch let refusal as LiveChatRefused {
      return refusal.status == 404
    } catch {}
    return false
  }

  static func backoff(_ attempt: Int) -> Duration {
    min(Duration.seconds(1 << min(attempt, 5)), longestRetry)
  }
}
