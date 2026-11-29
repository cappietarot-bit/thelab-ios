import SwiftUI

@main
struct TheLabWatchApp: App {
    @StateObject private var connectivity = WatchConnectivityManager()
    @StateObject private var workout = WorkoutSessionManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(connectivity)
                .environmentObject(workout)
                .onReceive(connectivity.$state) { newState in
                    workout.handle(active: newState.active)
                }
        }
    }
}
