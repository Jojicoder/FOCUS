import AudioToolbox
import UIKit

enum AlarmSound: Int, CaseIterable, Identifiable {
    case chime       = 1013
    case ping        = 1001
    case bell        = 1005
    case alert       = 1016
    case fanfare     = 1025
    case anticipate  = 1020
    case bloom       = 1021
    case calypso     = 1022
    case chord       = 1023
    case descent     = 1024
    case ladder      = 1026
    case minuet      = 1027
    case newsFlash   = 1028
    case noir        = 1029
    case sherwood    = 1030
    case spell       = 1031
    case suspense    = 1032
    case telegraph   = 1033
    case tiptoes     = 1034
    case typewriters = 1035
    case update      = 1036

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .chime:       return "Chime"
        case .ping:        return "Ping"
        case .bell:        return "Bell"
        case .alert:       return "Alert"
        case .fanfare:     return "Fanfare"
        case .anticipate:  return "Anticipate"
        case .bloom:       return "Bloom"
        case .calypso:     return "Calypso"
        case .chord:       return "Chord"
        case .descent:     return "Descent"
        case .ladder:      return "Ladder"
        case .minuet:      return "Minuet"
        case .newsFlash:   return "News Flash"
        case .noir:        return "Noir"
        case .sherwood:    return "Sherwood"
        case .spell:       return "Spell"
        case .suspense:    return "Suspense"
        case .telegraph:   return "Telegraph"
        case .tiptoes:     return "Tiptoes"
        case .typewriters: return "Typewriters"
        case .update:      return "Update"
        }
    }

    var soundID: SystemSoundID { SystemSoundID(rawValue) }
}

enum VibrationLevel: Int, CaseIterable, Identifiable {
    case off    = 0
    case light  = 1
    case strong = 2
    case max    = 3

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .off:    return "Off"
        case .light:  return "Light"
        case .strong: return "Strong"
        case .max:    return "Max"
        }
    }
}

@MainActor
protocol SoundManaging {
    func playNotification(soundID: SystemSoundID)
    func vibrate(level: VibrationLevel)
}

@MainActor
final class SoundManager: SoundManaging {
    static let shared = SoundManager()
    private let notificationHaptic = UINotificationFeedbackGenerator()
    private let impactHaptic = UIImpactFeedbackGenerator(style: .heavy)

    private init() {
        notificationHaptic.prepare()
        impactHaptic.prepare()
    }

    func playNotification(soundID: SystemSoundID) {
        AudioServicesPlaySystemSound(soundID)
    }

    func vibrate(level: VibrationLevel) {
        switch level {
        case .off:
            break
        case .light:
            notificationHaptic.notificationOccurred(.success)
            notificationHaptic.prepare()
        case .strong:
            impactHaptic.impactOccurred(intensity: 1.0)
            notificationHaptic.notificationOccurred(.success)
            impactHaptic.prepare()
            notificationHaptic.prepare()
        case .max:
            // 着信と同等の強いバイブレーション
            AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
            impactHaptic.impactOccurred(intensity: 1.0)
            impactHaptic.prepare()
        }
    }
}
