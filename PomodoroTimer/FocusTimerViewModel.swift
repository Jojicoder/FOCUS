import Combine
import Foundation
import SwiftUI

// ==========================================
// 状態管理・ロジック (ViewModel)
// ==========================================
@MainActor
final class FocusTimerViewModel: ObservableObject {
    // --- ユーザー設定（didSet で自動保存）---
    @Published var workMinutes: Int = 25 {
        didSet { defaults.set(workMinutes, forKey: "workMinutes") }
    }
    @Published var breakMinutes: Int = 5 {
        didSet { defaults.set(breakMinutes, forKey: "breakMinutes") }
    }
    @Published var longBreakMinutes: Int = 20 {
        didSet { defaults.set(longBreakMinutes, forKey: "longBreakMinutes") }
    }
    @Published var longBreakInterval: Int = 4 {
        didSet { defaults.set(longBreakInterval, forKey: "longBreakInterval") }
    }
    @Published var targetSets: Int = 4 {
        didSet { defaults.set(targetSets, forKey: "targetSets") }
    }
    @Published var isSensorMode: Bool = true {
        didSet { defaults.set(isSensorMode, forKey: "isSensorMode") }
    }
    @Published var alarmEnabled: Bool = true {
        didSet { defaults.set(alarmEnabled, forKey: "alarmEnabled") }
    }
    @Published var alarmSound: AlarmSound = .chime {
        didSet { defaults.set(alarmSound.rawValue, forKey: "alarmSound") }
    }
    @Published var vibrationLevel: VibrationLevel = .strong {
        didSet { defaults.set(vibrationLevel.rawValue, forKey: "vibrationLevel") }
    }

    // --- タイマー状態 ---
    @Published private(set) var timeRemaining: Int = TimerFormatting.seconds(fromMinutes: 25)
    @Published private(set) var timerActive = false
    @Published private(set) var isWorkTime = true
    @Published private(set) var currentSet: Int = 1
    @Published private(set) var isFinished = false
    @Published private(set) var completedSetsToday = 0
    @Published private(set) var missedFocusSeconds = 0

    private let soundManager: any SoundManaging
    private let defaults: UserDefaults
    private let historyStore: SessionHistoryStore
    private var currentHistoryKey: String
    private var lastTickDate: Date?

    init(
        soundManager: (any SoundManaging)? = nil,
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current
    ) {
        self.soundManager = soundManager ?? SoundManager.shared
        self.defaults = defaults
        let historyStore = SessionHistoryStore(defaults: defaults, calendar: calendar)
        self.historyStore = historyStore
        self.currentHistoryKey = historyStore.dayKey(for: Date())
        self.completedSetsToday = historyStore.completedSets(forDayKey: currentHistoryKey)

        // 保存済み設定を読み込む
        if let v = defaults.object(forKey: "workMinutes") as? Int       { workMinutes = v }
        if let v = defaults.object(forKey: "breakMinutes") as? Int      { breakMinutes = v }
        if let v = defaults.object(forKey: "longBreakMinutes") as? Int  { longBreakMinutes = v }
        if let v = defaults.object(forKey: "longBreakInterval") as? Int { longBreakInterval = v }
        if let v = defaults.object(forKey: "targetSets") as? Int        { targetSets = v }
        if let v = defaults.object(forKey: "isSensorMode") as? Bool     { isSensorMode = v }
        if let v = defaults.object(forKey: "alarmEnabled") as? Bool     { alarmEnabled = v }
        if let v = defaults.object(forKey: "alarmSound") as? Int,
           let s = AlarmSound(rawValue: v)                               { alarmSound = s }
        if let v = defaults.object(forKey: "vibrationLevel") as? Int,
           let l = VibrationLevel(rawValue: v)                           { vibrationLevel = l }

        timeRemaining = TimerFormatting.seconds(fromMinutes: workMinutes)
    }

    // --- 操作アクション ---
    func start(now: Date = Date()) {
        guard !isFinished, !timerActive else { return }
        soundManager.vibrate(level: vibrationLevel)
        timerActive = true
        lastTickDate = now
    }

    func pause() {
        timerActive = false
        lastTickDate = nil
    }

    func resetCurrentSession() {
        pause()
        isWorkTime = true
        timeRemaining = TimerFormatting.seconds(fromMinutes: workMinutes)
    }

    func resetAll() {
        pause()
        isFinished = false
        isWorkTime = true
        currentSet = 1
        missedFocusSeconds = 0
        timeRemaining = TimerFormatting.seconds(fromMinutes: workMinutes)
    }

    // --- 設定変更時の即時反映 ---
    func updateWorkMinutes(_ value: Int) {
        workMinutes = value
        if !timerActive, isWorkTime { timeRemaining = TimerFormatting.seconds(fromMinutes: workMinutes) }
    }

    func updateBreakMinutes(_ value: Int) {
        breakMinutes = value
        if !timerActive, !isWorkTime, !isLongBreak { timeRemaining = TimerFormatting.seconds(fromMinutes: breakMinutes) }
    }

    func updateLongBreakMinutes(_ value: Int) {
        longBreakMinutes = value
        if !timerActive, !isWorkTime, isLongBreak { timeRemaining = TimerFormatting.seconds(fromMinutes: longBreakMinutes) }
    }

    func updateLongBreakInterval(_ value: Int) {
        longBreakInterval = value
        if !timerActive, !isWorkTime { timeRemaining = TimerFormatting.seconds(fromMinutes: currentBreakMinutes) }
    }

    // --- 時間の進行ロジック ---
    func tick(canProgress: Bool) {
        advance(seconds: 1, canProgress: canProgress)
    }

    func tickFromNow(canProgress: Bool, now: Date = Date()) {
        guard timerActive, !isFinished else {
            lastTickDate = nil
            return
        }

        guard let lastTickDate else {
            self.lastTickDate = now
            return
        }

        let elapsedSeconds = Int(now.timeIntervalSince(lastTickDate))
        guard elapsedSeconds > 0 else { return }

        advance(seconds: elapsedSeconds, canProgress: canProgress)
        self.lastTickDate = now
    }

    func advance(seconds: Int, canProgress: Bool) {
        guard timerActive, !isFinished else { return }
        guard seconds > 0 else { return }
        refreshHistoryIfNeeded()

        var secondsLeft = seconds
        while secondsLeft > 0, timerActive, !isFinished {
            if isWorkTime, !canProgress {
                missedFocusSeconds += secondsLeft
                return
            }

            let consumedSeconds = min(timeRemaining, secondsLeft)
            timeRemaining -= consumedSeconds
            secondsLeft -= consumedSeconds

            if timeRemaining == 0 {
                switchMode()
            }
        }
    }

    private func switchMode() {
        soundManager.vibrate(level: vibrationLevel)
        if alarmEnabled {
            soundManager.playNotification(soundID: alarmSound.soundID)
        }

        if isWorkTime {
            recordCompletedSet()
            isWorkTime = false
            timeRemaining = TimerFormatting.seconds(fromMinutes: currentBreakMinutes)
        } else if currentSet < targetSets {
            currentSet += 1
            isWorkTime = true
            timeRemaining = TimerFormatting.seconds(fromMinutes: workMinutes)
        } else {
            isFinished = true
            timerActive = false
        }
    }

    // ゲージの進捗割合 (0.0 〜 1.0)
    var progressFraction: CGFloat {
        let total = CGFloat(currentSessionTotalSeconds)
        guard total > 0 else { return 0 }
        return min(max(CGFloat(timeRemaining) / total, 0), 1)
    }

    var currentSessionTotalSeconds: Int {
        TimerFormatting.seconds(fromMinutes: isWorkTime ? workMinutes : currentBreakMinutes)
    }

    var timeRemainingText: String {
        TimerFormatting.clock(timeRemaining)
    }

    var isLongBreak: Bool {
        !isWorkTime && currentSet % longBreakInterval == 0
    }

    // MARK: - Stats

    var currentStreak: Int {
        historyStore.streak(upTo: Date())
    }

    func chartData(days: Int) -> [DayData] {
        historyStore.data(endingAt: Date(), days: days)
    }

    var completedSetsText: String {
        "Today: \(completedSetsToday) sets"
    }

    var missedFocusText: String {
        "Paused by sensor: \(TimerFormatting.clock(missedFocusSeconds))"
    }

    private var currentBreakMinutes: Int {
        isLongBreak ? longBreakMinutes : breakMinutes
    }

    private func recordCompletedSet() {
        refreshHistoryIfNeeded()
        completedSetsToday += 1
        historyStore.setCompletedSets(completedSetsToday, forDayKey: currentHistoryKey)
        historyStore.addFocusMinutes(workMinutes, forDayKey: currentHistoryKey)
    }

    private func refreshHistoryIfNeeded() {
        let newKey = historyStore.dayKey(for: Date())
        guard newKey != currentHistoryKey else { return }
        currentHistoryKey = newKey
        completedSetsToday = historyStore.completedSets(forDayKey: currentHistoryKey)
    }
}
