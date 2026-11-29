import Foundation
import Capacitor
import WatchConnectivity

/// Bridges the workout player in core.js to the paired Apple Watch app.
/// The watch never runs its own workout logic — it mirrors whatever state
/// the phone sends here, and taps on the watch come back the same way, so
/// weight presets / rest timing / history stay driven by one place: the JS.
@objc(WatchBridgePlugin)
public class WatchBridgePlugin: CAPPlugin, CAPBridgedPlugin, WCSessionDelegate {
    public let identifier = "WatchBridgePlugin"
    public let jsName = "WatchBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "sendState", returnType: CAPPluginReturnPromise)
    ]

    private var session: WCSession?

    override public func load() {
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        s.delegate = self
        s.activate()
        session = s
    }

    /// JS -> watch. Called by core.js's pushWatch() on every player redraw;
    /// updateApplicationContext coalesces to the latest value, which is
    /// exactly right for a snapshot that can fire multiple times a second.
    @objc func sendState(_ call: CAPPluginCall) {
        guard let state = call.getString("state") else {
            call.reject("missing state")
            return
        }
        guard let s = session, s.activationState == .activated else {
            call.resolve()
            return
        }
        do {
            try s.updateApplicationContext(["state": state])
        } catch {
            // The watch app may not be installed, or the pairing is mid
            // handshake — not an error worth surfacing to the player UI.
        }
        call.resolve()
    }

    // watch -> JS. The watch sends a plain command dictionary; forward it
    // straight through as a JS event, core.js owns what each action means.
    public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        DispatchQueue.main.async {
            self.notifyListeners("watchCommand", data: message)
        }
    }

    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    public func sessionDidBecomeInactive(_ session: WCSession) {}
    public func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
