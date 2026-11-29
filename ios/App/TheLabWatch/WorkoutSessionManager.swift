import Foundation
import HealthKit

/// Owns the one thing SwiftUI can't: an HKWorkoutSession. Starting and
/// properly ending this is what actually credits Apple's Move and Exercise
/// rings — the phone app never touches HealthKit, this is the only writer.
final class WorkoutSessionManager: NSObject, ObservableObject {
    @Published var heartRate: Double = 0
    @Published var activeCalories: Double = 0
    @Published var isRunning = false

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    private var lastActive = false

    /// Called whenever a fresh PlayerState arrives; starts or ends the
    /// HealthKit session on the active false<->true edge, nothing in between.
    func handle(active: Bool) {
        guard active != lastActive else { return }
        lastActive = active
        active ? start() : end()
    }

    private func start() {
        guard HKHealthStore.isHealthDataAvailable(), session == nil else { return }
        let share: Set = [HKObjectType.workoutType()]
        let read: Set = [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!
        ]
        store.requestAuthorization(toShare: share, read: read) { [weak self] ok, _ in
            guard ok else { return }
            self?.beginSession()
        }
    }

    private func beginSession() {
        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor
        do {
            let session = try HKWorkoutSession(healthStore: store, configuration: config)
            let builder = session.associatedWorkoutBuilder()
            builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: config)
            session.delegate = self
            builder.delegate = self
            self.session = session
            self.builder = builder
            let now = Date()
            session.startActivity(with: now)
            builder.beginCollection(withStart: now) { _, _ in }
            DispatchQueue.main.async { self.isRunning = true }
        } catch {
            // Session failed to start — the watch still mirrors the phone's
            // workout, it just won't credit the Activity rings this time.
        }
    }

    private func end() {
        guard let session else { return }
        session.end()
    }
}

extension WorkoutSessionManager: HKWorkoutSessionDelegate {
    func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState, from fromState: HKWorkoutSessionState, date: Date) {
        guard toState == .ended, let builder else { return }
        builder.endCollection(withEnd: Date()) { [weak self] _, _ in
            builder.finishWorkout { _, _ in
                DispatchQueue.main.async {
                    self?.session = nil
                    self?.builder = nil
                    self?.isRunning = false
                    self?.heartRate = 0
                    self?.activeCalories = 0
                }
            }
        }
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}
}

extension WorkoutSessionManager: HKLiveWorkoutBuilderDelegate {
    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        for type in collectedTypes {
            guard let quantityType = type as? HKQuantityType,
                  let stats = workoutBuilder.statistics(for: quantityType) else { continue }
            DispatchQueue.main.async {
                switch quantityType.identifier {
                case HKQuantityTypeIdentifier.heartRate.rawValue:
                    self.heartRate = stats.mostRecentQuantity()?.doubleValue(for: .count().unitDivided(by: .minute())) ?? self.heartRate
                case HKQuantityTypeIdentifier.activeEnergyBurned.rawValue:
                    self.activeCalories = stats.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? self.activeCalories
                default: break
                }
            }
        }
    }

    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
