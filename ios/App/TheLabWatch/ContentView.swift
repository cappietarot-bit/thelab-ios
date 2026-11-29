import SwiftUI

struct ContentView: View {
    @EnvironmentObject var connectivity: WatchConnectivityManager
    @EnvironmentObject var workout: WorkoutSessionManager

    var body: some View {
        Group {
            if connectivity.state.active {
                ActiveWorkoutView()
            } else {
                IdleView()
            }
        }
        .environmentObject(connectivity)
        .environmentObject(workout)
    }
}

private struct IdleView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 34))
                .foregroundStyle(.tint)
            Text("The Lab")
                .font(.headline)
            Text("Start a workout on your phone to begin.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

private struct ActiveWorkoutView: View {
    @EnvironmentObject var connectivity: WatchConnectivityManager
    @EnvironmentObject var workout: WorkoutSessionManager

    private var state: PlayerState { connectivity.state }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ProgressView(value: Double(state.doneCount), total: Double(max(state.totalCount, 1)))
                    .tint(.accentColor)

                Text(state.exercise)
                    .font(.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .multilineTextAlignment(.center)

                Text("Set \(state.setNum) of \(state.setTotal)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if state.resting {
                    restBlock
                } else {
                    workBlock
                }

                vitalsRow

                Button(role: .destructive) {
                    connectivity.send(action: WatchAction.endWorkout)
                } label: {
                    Text("End workout")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 4)
        }
    }

    private var workBlock: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Text(state.weight.trimmed)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("lb")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("×")
                    .foregroundStyle(.secondary)
                Text(state.reps.trimmed)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("reps")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button {
                connectivity.send(action: WatchAction.logSet)
            } label: {
                Text("Log set")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)
        }
    }

    private var restBlock: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.25), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: state.restTotal > 0 ? min(1, Double(state.restLeft) / Double(state.restTotal)) : 0)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(state.restLeft <= 0 ? "Go" : "\(state.restLeft)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    if state.restLeft > 0 {
                        Text("rest")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 80, height: 80)

            HStack(spacing: 8) {
                Button("+20s") {
                    connectivity.send(action: WatchAction.addRest, seconds: 20)
                }
                .buttonStyle(.bordered)
                Button(state.restLeft <= 0 ? "Next" : "Skip") {
                    connectivity.send(action: WatchAction.skipRest)
                }
                .buttonStyle(.bordered)
            }
            .font(.caption2)
        }
    }

    private var vitalsRow: some View {
        HStack(spacing: 12) {
            Label(Int(workout.heartRate.rounded()).description, systemImage: "heart.fill")
                .foregroundStyle(.red)
            Label(Int(workout.activeCalories.rounded()).description, systemImage: "flame.fill")
                .foregroundStyle(.orange)
        }
        .font(.caption2)
        .opacity(workout.isRunning ? 1 : 0.4)
    }
}
