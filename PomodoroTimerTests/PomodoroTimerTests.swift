//
//  PomodoroTimerTests.swift
//  PomodoroTimerTests
//
//  Created by Joji Kashimura on 1/29/26.
//

import Testing
import AudioToolbox
import Foundation
@testable import PomodoroTimer

@MainActor
struct PomodoroTimerTests {

    @Test func startPauseAndResetCurrentSession() {
        let viewModel = makeViewModel()

        viewModel.updateWorkMinutes(10)
        viewModel.start()
        viewModel.tick(canProgress: true)
        viewModel.pause()
        viewModel.resetCurrentSession()

        #expect(viewModel.timerActive == false)
        #expect(viewModel.isWorkTime == true)
        #expect(viewModel.timeRemaining == TimerFormatting.seconds(fromMinutes: 10))
        #expect(viewModel.currentSet == 1)
        #expect(viewModel.isFinished == false)
    }

    @Test func startVibratesOnce() {
        let soundManager = SilentSoundManager()
        let viewModel = makeViewModel(soundManager: soundManager)

        viewModel.start()
        viewModel.start()

        #expect(viewModel.timerActive == true)
        #expect(soundManager.vibrationCount == 1)
    }

    @Test func startDoesNotVibrateWhenVibrationIsDisabled() {
        let soundManager = SilentSoundManager()
        let viewModel = makeViewModel(soundManager: soundManager)

        viewModel.vibrationEnabled = false
        viewModel.start()

        #expect(viewModel.timerActive == true)
        #expect(soundManager.vibrationCount == 0)
    }

    @Test func sensorModeIsEnabledByDefault() {
        let viewModel = makeViewModel()

        #expect(viewModel.isSensorMode == true)
    }

    @Test func focusDoesNotProgressWhenSensorGateIsClosed() {
        let viewModel = makeViewModel()

        viewModel.start()
        viewModel.tick(canProgress: false)

        #expect(viewModel.timeRemaining == TimerFormatting.seconds(fromMinutes: 25))
    }

    @Test func focusSwitchesToBreakWhenTimeRunsOut() {
        let soundManager = SilentSoundManager()
        let viewModel = makeViewModel(soundManager: soundManager)

        viewModel.updateWorkMinutes(1)
        viewModel.updateBreakMinutes(1)
        viewModel.start()

        tick(viewModel, seconds: 60)

        #expect(viewModel.isWorkTime == false)
        #expect(viewModel.timerActive == true)
        #expect(viewModel.timeRemaining == 60)
        #expect(soundManager.vibrationCount == 2)
        #expect(soundManager.playedSoundIDs == [AlarmSound.chime.soundID])
    }

    @Test func breakSwitchesToNextSet() {
        let soundManager = SilentSoundManager()
        let viewModel = makeViewModel(soundManager: soundManager)

        viewModel.updateWorkMinutes(1)
        viewModel.updateBreakMinutes(1)
        viewModel.targetSets = 2
        viewModel.start()

        tick(viewModel, seconds: 120)

        #expect(viewModel.isWorkTime == true)
        #expect(viewModel.currentSet == 2)
        #expect(viewModel.timerActive == true)
        #expect(viewModel.timeRemaining == 60)
        #expect(soundManager.vibrationCount == 3)
        #expect(soundManager.playedSoundIDs == [AlarmSound.chime.soundID, AlarmSound.chime.soundID])
    }

    @Test func finalBreakFinishesAllSets() {
        let soundManager = SilentSoundManager()
        let viewModel = makeViewModel(soundManager: soundManager)

        viewModel.updateWorkMinutes(1)
        viewModel.updateBreakMinutes(1)
        viewModel.start()

        tick(viewModel, seconds: 120)

        #expect(viewModel.isFinished == true)
        #expect(viewModel.timerActive == false)
        #expect(soundManager.vibrationCount == 3)
        #expect(soundManager.playedSoundIDs == [AlarmSound.chime.soundID, AlarmSound.chime.soundID])
    }

    @Test func vibrationCanBeDisabled() {
        let soundManager = SilentSoundManager()
        let viewModel = makeViewModel(soundManager: soundManager)

        viewModel.vibrationEnabled = false
        viewModel.updateWorkMinutes(1)
        viewModel.start()

        tick(viewModel, seconds: 60)

        #expect(viewModel.isWorkTime == false)
        #expect(soundManager.vibrationCount == 0)
        #expect(soundManager.playedSoundIDs == [AlarmSound.chime.soundID])
    }

    @Test func fourthSetUsesLongBreak() {
        let viewModel = makeViewModel()

        viewModel.updateWorkMinutes(1)
        viewModel.updateBreakMinutes(1)
        viewModel.updateLongBreakMinutes(15)
        viewModel.targetSets = 4
        viewModel.start()

        tick(viewModel, seconds: 60)
        tick(viewModel, seconds: 60)
        tick(viewModel, seconds: 60)
        tick(viewModel, seconds: 60)
        tick(viewModel, seconds: 60)
        tick(viewModel, seconds: 60)
        tick(viewModel, seconds: 60)

        #expect(viewModel.isWorkTime == false)
        #expect(viewModel.isLongBreak == true)
        #expect(viewModel.timeRemaining == TimerFormatting.seconds(fromMinutes: 15))
    }

    @Test func elapsedTimeAfterResumeIsApplied() {
        let viewModel = makeViewModel()
        let startDate = Date(timeIntervalSince1970: 1_000)

        viewModel.updateWorkMinutes(2)
        viewModel.start(now: startDate)
        viewModel.tickFromNow(canProgress: true, now: startDate.addingTimeInterval(75))

        #expect(viewModel.timeRemaining == 45)
    }

    @Test func blockedSensorTimeIsTrackedWithoutAdvancingFocus() {
        let viewModel = makeViewModel()

        viewModel.start()
        viewModel.advance(seconds: 90, canProgress: false)

        #expect(viewModel.timeRemaining == TimerFormatting.seconds(fromMinutes: 25))
        #expect(viewModel.missedFocusSeconds == 90)
        #expect(viewModel.missedFocusText == "Paused by sensor: 01:30")
    }

    @Test func completedSetsTodayArePersisted() {
        let defaults = makeDefaults()
        let firstViewModel = FocusTimerViewModel(soundManager: SilentSoundManager(), defaults: defaults)

        firstViewModel.updateWorkMinutes(1)
        firstViewModel.start()
        tick(firstViewModel, seconds: 60)

        let secondViewModel = FocusTimerViewModel(soundManager: SilentSoundManager(), defaults: defaults)

        #expect(firstViewModel.completedSetsToday == 1)
        #expect(secondViewModel.completedSetsToday == 1)
    }

    private func tick(_ viewModel: FocusTimerViewModel, seconds: Int) {
        for _ in 0..<seconds {
            viewModel.tick(canProgress: true)
        }
    }

    private func makeViewModel(soundManager: SilentSoundManager? = nil) -> FocusTimerViewModel {
        FocusTimerViewModel(soundManager: soundManager ?? SilentSoundManager(), defaults: makeDefaults())
    }

    private func makeDefaults() -> UserDefaults {
        let suiteName = "PomodoroTimerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

}

@MainActor
private final class SilentSoundManager: SoundManaging {
    private(set) var playedSoundIDs: [SystemSoundID] = []
    private(set) var vibrationCount = 0

    func playNotification(soundID: SystemSoundID) {
        playedSoundIDs.append(soundID)
    }

    func vibrateSuccess() {
        vibrationCount += 1
    }
}
