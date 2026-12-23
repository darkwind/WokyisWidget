import Foundation
import Observation

@MainActor
@Observable
final class ClockService {
    var now: Date = Date()

    private var timerTask: Task<Void, Never>?

    func start() {
        guard timerTask == nil else { return }
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                let current = Date()
                self.now = current
                let fraction = current.timeIntervalSince1970.truncatingRemainder(dividingBy: 1.0)
                let delayMs = max(50, Int(((1.0 - fraction) * 1000.0).rounded()))
                try? await Task.sleep(for: .milliseconds(delayMs))
            }
        }
    }

    func stop() {
        timerTask?.cancel()
        timerTask = nil
    }

    func hourMinuteString(use24Hour: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = use24Hour ? "HH:mm" : "h:mm"
        return formatter.string(from: now)
    }

    func hourString(use24Hour: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = use24Hour ? "HH" : "hh"
        return formatter.string(from: now)
    }

    func minuteString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "mm"
        return formatter.string(from: now)
    }

    func secondString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "ss"
        return formatter.string(from: now)
    }

    func amPmString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "a"
        return formatter.string(from: now)
    }

    func koreanDateString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 EEEE"
        return formatter.string(from: now)
    }

    func fullDateString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy.MM.dd (E)"
        return formatter.string(from: now)
    }

    func englishDateString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "EEE, MMM d"
        return formatter.string(from: now)
    }
}
