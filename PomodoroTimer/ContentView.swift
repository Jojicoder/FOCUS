import SwiftUI

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var motion = MotionManager()
    @StateObject private var viewModel = FocusTimerViewModel()
    @State private var showSettings = false
    @State private var showStats = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                backgroundGradient.ignoresSafeArea()

                if geo.size.width > geo.size.height {
                    landscapeLayout
                } else {
                    portraitLayout
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $showStats) {
            StatsView(viewModel: viewModel)
        }
        .onAppear { motion.start(active: viewModel.timerActive) }
        .onDisappear { motion.stop() }
        .onChange(of: viewModel.timerActive) { _, active in motion.start(active: active) }
        .onChange(of: motion.isFaceDown) { _, faceDown in
            guard viewModel.isSensorMode, faceDown,
                  !viewModel.timerActive, !viewModel.isFinished else { return }
            viewModel.start()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                viewModel.tickFromNow(canProgress: canTimerProgress)
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                viewModel.tickFromNow(canProgress: canTimerProgress)
            }
        }
    }

    // MARK: - Layouts

    private var portraitLayout: some View {
        VStack(spacing: 0) {
            HStack {
                modeHeader
                Spacer()
                gearButton
            }
            .padding(.top, 12)
            .padding(.horizontal, 24)

            Spacer()
            timerCircle.padding(.horizontal, 20)
            Spacer()

            controls
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
        }
    }

    private var landscapeLayout: some View {
        HStack(spacing: 0) {
            timerCircle
                .padding(16)

            VStack(spacing: 0) {
                HStack {
                    modeHeader
                    Spacer()
                    gearButton
                }
                .padding(.top, 12)

                Spacer()

                controls
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Top Bar Components

    private var modeHeader: some View {
        Group {
            if viewModel.isFinished {
                Text("ALL DONE!")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.orange)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(modeTitle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(accentColor)

                    HStack(spacing: 5) {
                        ForEach(1...viewModel.targetSets, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(i < viewModel.currentSet ? accentColor : accentColor.opacity(0.2))
                                .frame(width: 16, height: 4)
                        }
                    }
                }
            }
        }
    }

    private var gearButton: some View {
        HStack(spacing: 8) {
            Button {
                showStats = true
            } label: {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color(UIColor.secondaryLabel))
                    .padding(10)
                    .background(Color(UIColor.secondarySystemBackground).opacity(0.7))
                    .clipShape(Circle())
            }

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color(UIColor.secondaryLabel))
                    .padding(10)
                    .background(Color(UIColor.secondarySystemBackground).opacity(0.7))
                    .clipShape(Circle())
            }
            .disabled(viewModel.timerActive)
            .opacity(viewModel.timerActive ? 0.4 : 1)
        }
    }

    // MARK: - Timer Circle

    private var timerCircle: some View {
        ZStack {
            Circle()
                .fill(Color(UIColor.systemBackground).opacity(0.7))
                .shadow(color: accentColor.opacity(0.18), radius: 28, x: 0, y: 10)

            Circle()
                .stroke(accentColor.opacity(0.12), lineWidth: 16)

            Circle()
                .trim(from: 0, to: 1.0 - viewModel.progressFraction)
                .stroke(accentColor, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(circleAnimation, value: viewModel.timeRemaining)

            VStack(spacing: 8) {
                if viewModel.isFinished {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(Color.orange)
                        .symbolEffect(.bounce)
                } else {
                    Text(viewModel.timeRemainingText)
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(UIColor.label))
                        .minimumScaleFactor(0.5)
                        .animation(nil, value: viewModel.timeRemaining)

                    Text(statusText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(statusColor)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Controls

    private var controls: some View {
        Group {
            if viewModel.isFinished {
                Button(action: viewModel.resetAll) {
                    Label("New Session", systemImage: "arrow.clockwise")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(Color.orange)
                        .foregroundStyle(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: .orange.opacity(0.4), radius: 12, x: 0, y: 5)
                }

            } else if !viewModel.timerActive {
                Button { viewModel.start() } label: {
                    Text("Start")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(Color.orange)
                        .foregroundStyle(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: .orange.opacity(0.4), radius: 12, x: 0, y: 5)
                }

            } else {
                HStack(spacing: 14) {
                    Button(action: viewModel.pause) {
                        Label("Pause", systemImage: "pause.fill")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.orange)
                            .foregroundStyle(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .shadow(color: .orange.opacity(0.35), radius: 8, x: 0, y: 4)
                    }

                    Button(action: viewModel.resetCurrentSession) {
                        Label("Reset", systemImage: "xmark")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color(red: 0.75, green: 0.18, blue: 0.18))
                            .foregroundStyle(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private var circleAnimation: Animation? {
        viewModel.timeRemaining == viewModel.currentSessionTotalSeconds ? .none : .linear(duration: 1.0)
    }

    private var canTimerProgress: Bool {
        !viewModel.isWorkTime
            || !viewModel.isSensorMode
            || !motion.isDeviceMotionAvailable
            || motion.isFaceDown
    }

    private var accentColor: Color { .orange }

    private var backgroundGradient: some View {
        if viewModel.isWorkTime && viewModel.isSensorMode && motion.isFaceDown {
            return LinearGradient(
                colors: [.black, Color(white: 0.06)],
                startPoint: .top, endPoint: .bottom
            )
        }
        return LinearGradient(
            colors: [Color.orange.opacity(0.07), Color(red: 1, green: 0.95, blue: 0.88)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    private var statusText: String {
        if !viewModel.timerActive { return "Ready" }
        if viewModel.isWorkTime, viewModel.isSensorMode, !motion.isFaceDown { return "⚠️ Please face down" }
        if viewModel.isWorkTime { return "Focusing..." }
        return viewModel.isLongBreak ? "Long break" : "On break"
    }

    private var statusColor: Color {
        (viewModel.isWorkTime && viewModel.isSensorMode && !motion.isFaceDown)
            ? .red
            : Color(UIColor.secondaryLabel)
    }

    private var modeTitle: String {
        if viewModel.isWorkTime { return "FOCUS" }
        return viewModel.isLongBreak ? "LONG BREAK" : "BREAK"
    }
}

// MARK: - Settings Sheet

struct SettingsSheet: View {
    @ObservedObject var viewModel: FocusTimerViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Timer") {
                    row(label: "Focus", value: "\(viewModel.workMinutes) min") {
                        Stepper("", value: Binding(get: { viewModel.workMinutes }, set: { viewModel.updateWorkMinutes($0) }), in: 1...60)
                            .labelsHidden()
                    }
                    row(label: "Break", value: "\(viewModel.breakMinutes) min") {
                        Stepper("", value: Binding(get: { viewModel.breakMinutes }, set: { viewModel.updateBreakMinutes($0) }), in: 1...30)
                            .labelsHidden()
                    }
                    row(label: "Long Break", value: "\(viewModel.longBreakMinutes) min") {
                        Stepper("", value: Binding(get: { viewModel.longBreakMinutes }, set: { viewModel.updateLongBreakMinutes($0) }), in: 10...30)
                            .labelsHidden()
                    }
                }

                Section("Sessions") {
                    row(label: "Long Break Every", value: "\(viewModel.longBreakInterval) sets") {
                        Stepper("", value: Binding(get: { viewModel.longBreakInterval }, set: { viewModel.updateLongBreakInterval($0) }), in: 2...8)
                            .labelsHidden()
                    }
                    row(label: "Target Sets", value: "\(viewModel.targetSets) sets") {
                        Stepper("", value: $viewModel.targetSets, in: 1...10)
                            .labelsHidden()
                    }
                }

                Section("Focus Mode") {
                    Toggle("Sensor Mode (Face Down)", isOn: $viewModel.isSensorMode)
                        .tint(.orange)
                }

                Section("Vibration") {
                    Picker("Strength", selection: $viewModel.vibrationLevel) {
                        ForEach(VibrationLevel.allCases) { level in
                            Text(level.name).tag(level)
                        }
                    }
                    .tint(.orange)
                }

                Section("Alarm") {
                    Toggle("Alarm Sound", isOn: $viewModel.alarmEnabled)
                        .tint(.orange)

                    if viewModel.alarmEnabled {
                        Picker("Sound", selection: $viewModel.alarmSound) {
                            ForEach(AlarmSound.allCases) { sound in
                                Text(sound.name).tag(sound)
                            }
                        }
                        .tint(.orange)

                        Button {
                            SoundManager.shared.playNotification(soundID: viewModel.alarmSound.soundID)
                        } label: {
                            Label("Preview Sound", systemImage: "speaker.wave.2")
                                .foregroundStyle(Color.orange)
                        }
                    }
                }

                if !viewModel.completedSetsText.isEmpty || !viewModel.missedFocusText.isEmpty {
                    Section("Session Stats") {
                        if !viewModel.completedSetsText.isEmpty {
                            Text(viewModel.completedSetsText)
                                .foregroundStyle(Color(UIColor.secondaryLabel))
                                .font(.subheadline)
                        }
                        if !viewModel.missedFocusText.isEmpty {
                            Text(viewModel.missedFocusText)
                                .foregroundStyle(Color.orange)
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.orange)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    @ViewBuilder
    private func row<S: View>(label: String, value: String, stepper: () -> S) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(Color.orange)
                .fontWeight(.semibold)
            stepper()
        }
    }
}

#Preview {
    ContentView()
}
