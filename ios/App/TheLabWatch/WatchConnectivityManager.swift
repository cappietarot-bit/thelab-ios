import Foundation
import WatchConnectivity
import Combine

/// Watch side of the bridge. Receives the phone's player snapshot as an
/// application context (always the latest value, which is exactly what we
/// want for a workout-in-progress), and sends taps back as plain messages
/// for WatchBridgePlugin.swift on the phone to relay into core.js.
final class WatchConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {
    @Published var state: PlayerState = .idle
    @Published var reachable: Bool = false

    override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func send(action: String, seconds: Int? = nil) {
        guard WCSession.default.activationState == .activated else { return }
        var payload: [String: Any] = ["action": action]
        if let seconds { payload["seconds"] = seconds }
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        } else {
            WCSession.default.transferUserInfo(payload)
        }
    }

    private func apply(_ context: [String: Any]) {
        guard let json = context["state"] as? String,
              let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(PlayerState.self, from: data) else { return }
        DispatchQueue.main.async {
            self.state = decoded
        }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async { self.reachable = session.isReachable }
        apply(session.receivedApplicationContext)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        apply(applicationContext)
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        DispatchQueue.main.async { self.reachable = session.isReachable }
    }
}
