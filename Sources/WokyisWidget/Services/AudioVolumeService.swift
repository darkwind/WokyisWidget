import AudioToolbox
import CoreAudio
import Foundation
import Observation

@MainActor
@Observable
final class AudioVolumeService {
    var volume: Double = 0.5 // 0.0 ... 1.0
    var isMuted: Bool = false
    var outputDeviceName: String = "출력 장치"
    var isAdjustable: Bool = true
    var showHUD: Bool = false

    private var currentDeviceID: AudioDeviceID = kAudioObjectUnknown
    private var defaultDeviceListenerBlock: AudioObjectPropertyListenerBlock?
    private var volumeListenerBlock: AudioObjectPropertyListenerBlock?
    private var muteListenerBlock: AudioObjectPropertyListenerBlock?
    private var hudDismissTask: Task<Void, Never>?
    private var syncTask: Task<Void, Never>?

    var percentage: Int {
        Int((volume * 100.0).rounded())
    }

    var symbolName: String {
        if isMuted || volume <= 0.001 {
            return "speaker.slash.fill"
        } else if volume < 0.34 {
            return "speaker.wave.1.fill"
        } else if volume < 0.67 {
            return "speaker.wave.2.fill"
        } else {
            return "speaker.wave.3.fill"
        }
    }

    func start() {
        refreshAll()
        registerDefaultDeviceListener()
        registerDevicePropertyListeners()

        // Gentle fallback poll in case a virtual device skips CoreAudio notifications
        guard syncTask == nil else { return }
        syncTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                guard let self else { break }
                self.refreshAll()
            }
        }
    }

    func stop() {
        syncTask?.cancel()
        syncTask = nil
        hudDismissTask?.cancel()
        hudDismissTask = nil
        unregisterDevicePropertyListeners()
        unregisterDefaultDeviceListener()
    }

    func refreshAll() {
        let deviceID = Self.getDefaultOutputDeviceID()
        if deviceID != currentDeviceID {
            unregisterDevicePropertyListeners()
            currentDeviceID = deviceID
            registerDevicePropertyListeners()
        }

        guard deviceID != kAudioObjectUnknown else {
            outputDeviceName = "출력 장치 없음"
            isAdjustable = false
            return
        }

        outputDeviceName = Self.getDeviceName(deviceID) ?? "스피커"

        if let vol = Self.getVolume(deviceID: deviceID) {
            volume = Double(vol)
            isAdjustable = Self.canSetVolume(deviceID: deviceID)
        } else {
            isAdjustable = false
        }

        if let muted = Self.getMute(deviceID: deviceID) {
            isMuted = muted
        } else {
            isMuted = (volume <= 0.001)
        }
    }

    func setVolume(_ newValue: Double, showToast: Bool = false) {
        let clamped = min(1.0, max(0.0, newValue))
        guard currentDeviceID != kAudioObjectUnknown else { return }

        if Self.setVolume(deviceID: currentDeviceID, value: Float32(clamped)) {
            volume = clamped
            if clamped > 0.001 && isMuted {
                _ = Self.setMute(deviceID: currentDeviceID, muted: false)
                isMuted = false
            } else if clamped <= 0.001 && !isMuted {
                _ = Self.setMute(deviceID: currentDeviceID, muted: true)
                isMuted = true
            }
            if showToast {
                triggerHUD()
            }
        }
    }

    func adjustVolume(by delta: Double, showToast: Bool = true) {
        let base = isMuted && delta > 0 ? 0.0 : volume
        setVolume(base + delta, showToast: showToast)
    }

    func toggleMute(showToast: Bool = true) {
        guard currentDeviceID != kAudioObjectUnknown else { return }
        let targetMute = !isMuted
        if Self.setMute(deviceID: currentDeviceID, muted: targetMute) {
            isMuted = targetMute
            if !targetMute && volume <= 0.01 {
                _ = Self.setVolume(deviceID: currentDeviceID, value: 0.1)
                volume = 0.1
            }
        } else {
            // Fallback for devices without explicit mute property
            if targetMute {
                _ = Self.setVolume(deviceID: currentDeviceID, value: 0.0)
                volume = 0.0
                isMuted = true
            } else {
                _ = Self.setVolume(deviceID: currentDeviceID, value: 0.3)
                volume = 0.3
                isMuted = false
            }
        }
        if showToast {
            triggerHUD()
        }
    }

    func triggerHUD() {
        showHUD = true
        hudDismissTask?.cancel()
        hudDismissTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(1600))
            guard !Task.isCancelled, let self else { return }
            self.showHUD = false
        }
    }

    // MARK: - CoreAudio Listeners

    private func registerDefaultDeviceListener() {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor in
                self?.refreshAll()
            }
        }
        defaultDeviceListenerBlock = block
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            DispatchQueue.main,
            block
        )
    }

    private func unregisterDefaultDeviceListener() {
        guard let block = defaultDeviceListenerBlock else { return }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            DispatchQueue.main,
            block
        )
        defaultDeviceListenerBlock = nil
    }

    private func registerDevicePropertyListeners() {
        guard currentDeviceID != kAudioObjectUnknown else { return }

        var volAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let volBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor in
                self?.refreshAll()
            }
        }
        volumeListenerBlock = volBlock
        AudioObjectAddPropertyListenerBlock(currentDeviceID, &volAddr, DispatchQueue.main, volBlock)

        var muteAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let muteBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor in
                self?.refreshAll()
            }
        }
        muteListenerBlock = muteBlock
        AudioObjectAddPropertyListenerBlock(currentDeviceID, &muteAddr, DispatchQueue.main, muteBlock)
    }

    private func unregisterDevicePropertyListeners() {
        guard currentDeviceID != kAudioObjectUnknown else { return }

        if let volBlock = volumeListenerBlock {
            var volAddr = AudioObjectPropertyAddress(
                mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(currentDeviceID, &volAddr, DispatchQueue.main, volBlock)
            volumeListenerBlock = nil
        }

        if let muteBlock = muteListenerBlock {
            var muteAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(currentDeviceID, &muteAddr, DispatchQueue.main, muteBlock)
            muteListenerBlock = nil
        }
    }

    // MARK: - CoreAudio Static Helpers

    private static func getDefaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = kAudioObjectUnknown
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        return status == noErr ? deviceID : kAudioObjectUnknown
    }

    private static func getDeviceName(_ deviceID: AudioDeviceID) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var cfName: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &cfName)
        guard status == noErr, let str = cfName?.takeRetainedValue() else { return nil }
        return str as String
    }

    private static func getVolume(deviceID: AudioDeviceID) -> Float32? {
        // 1. Preferred: VirtualMainVolume (unified stereo/multi-channel control)
        var virtualAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &virtualAddr) {
            var vol: Float32 = 0
            var size = UInt32(MemoryLayout<Float32>.size)
            if AudioObjectGetPropertyData(deviceID, &virtualAddr, 0, nil, &size, &vol) == noErr {
                return vol
            }
        }

        // 2. Fallback: Scalar volume on main (0) or channel 1
        for ch: UInt32 in [0, 1, 2] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: ch
            )
            if AudioObjectHasProperty(deviceID, &addr) {
                var vol: Float32 = 0
                var size = UInt32(MemoryLayout<Float32>.size)
                if AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &vol) == noErr {
                    return vol
                }
            }
        }
        return nil
    }

    private static func canSetVolume(deviceID: AudioDeviceID) -> Bool {
        var virtualAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &virtualAddr) {
            var settable: DarwinBoolean = false
            if AudioObjectIsPropertySettable(deviceID, &virtualAddr, &settable) == noErr, settable.boolValue {
                return true
            }
        }
        for ch: UInt32 in [0, 1] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: ch
            )
            if AudioObjectHasProperty(deviceID, &addr) {
                var settable: DarwinBoolean = false
                if AudioObjectIsPropertySettable(deviceID, &addr, &settable) == noErr, settable.boolValue {
                    return true
                }
            }
        }
        return false
    }

    @discardableResult
    private static func setVolume(deviceID: AudioDeviceID, value: Float32) -> Bool {
        var vol = min(1.0, max(0.0, value))
        let size = UInt32(MemoryLayout<Float32>.size)

        var virtualAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &virtualAddr) {
            var settable: DarwinBoolean = false
            if AudioObjectIsPropertySettable(deviceID, &virtualAddr, &settable) == noErr, settable.boolValue {
                if AudioObjectSetPropertyData(deviceID, &virtualAddr, 0, nil, size, &vol) == noErr {
                    return true
                }
            }
        }

        // Fallback to channels 0, or 1 & 2
        var setAny = false
        for ch: UInt32 in [0, 1, 2] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: ch
            )
            var settable: DarwinBoolean = false
            if AudioObjectHasProperty(deviceID, &addr),
               AudioObjectIsPropertySettable(deviceID, &addr, &settable) == noErr,
               settable.boolValue {
                if AudioObjectSetPropertyData(deviceID, &addr, 0, nil, size, &vol) == noErr {
                    setAny = true
                    if ch == 0 { break }
                }
            }
        }
        return setAny
    }

    private static func getMute(deviceID: AudioDeviceID) -> Bool? {
        for ch: UInt32 in [0, 1] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: ch
            )
            if AudioObjectHasProperty(deviceID, &addr) {
                var muted: UInt32 = 0
                var size = UInt32(MemoryLayout<UInt32>.size)
                if AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &muted) == noErr {
                    return muted != 0
                }
            }
        }
        return nil
    }

    @discardableResult
    private static func setMute(deviceID: AudioDeviceID, muted: Bool) -> Bool {
        var val: UInt32 = muted ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        var setAny = false
        for ch: UInt32 in [0, 1, 2] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: ch
            )
            var settable: DarwinBoolean = false
            if AudioObjectHasProperty(deviceID, &addr),
               AudioObjectIsPropertySettable(deviceID, &addr, &settable) == noErr,
               settable.boolValue {
                if AudioObjectSetPropertyData(deviceID, &addr, 0, nil, size, &val) == noErr {
                    setAny = true
                    if ch == 0 { break }
                }
            }
        }
        return setAny
    }
}
