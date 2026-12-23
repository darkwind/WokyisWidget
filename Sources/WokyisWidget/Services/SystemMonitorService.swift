import Foundation
import Darwin
import Observation

struct VolumeStats: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let usedBytes: Int64
    let totalBytes: Int64
    let isExternal: Bool

    var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }

    var availableBytes: Int64 {
        max(0, totalBytes - usedBytes)
    }

    var formattedSummary: String {
        "\(Self.formatBytes(availableBytes)) 남음 / \(Self.formatBytes(totalBytes))"
    }

    var formattedShort: String {
        "\(Self.formatBytes(usedBytes)) / \(Self.formatBytes(totalBytes))"
    }

    static func formatBytes(_ bytes: Int64) -> String {
        let gb = Double(bytes) / 1_000_000_000.0
        if gb >= 1000 {
            return String(format: "%.1fTB", gb / 1000.0)
        } else if gb >= 10 {
            return String(format: "%.0fGB", gb)
        } else if gb >= 1 {
            return String(format: "%.1fGB", gb)
        } else {
            let mb = max(0, Double(bytes) / 1_000_000.0)
            return String(format: "%.0fMB", mb)
        }
    }
}

enum MemoryPressureLevel: String, Sendable {
    case normal = "정상"
    case warning = "주의"
    case critical = "높음"
}

enum ThermalLevel: String, Sendable {
    case nominal = "쾌적"
    case fair = "양호"
    case serious = "높음"
    case critical = "과열"
}

struct SystemSnapshot: Sendable {
    let cpuTotal: Double
    let cpuUser: Double
    let cpuSystem: Double
    let memoryUsedGB: Double
    let memoryTotalGB: Double
    let memoryFraction: Double
    let memoryPressure: MemoryPressureLevel
    let netDownBytesPerSec: Double
    let netUpBytesPerSec: Double
    let volumes: [VolumeStats]
    let thermal: ThermalLevel
    let uptimeSeconds: TimeInterval
}

private struct RawCPUTicks: Sendable {
    let user: UInt64
    let system: UInt64
    let idle: UInt64
    let nice: UInt64
}

private struct RawNetCounters: Sendable {
    let inBytes: UInt64
    let outBytes: UInt64
    let timestamp: Date
}

@MainActor
@Observable
final class SystemMonitorService {
    var cpuTotal: Double = 0
    var cpuUser: Double = 0
    var cpuSystem: Double = 0
    var cpuHistory: [Double] = Array(repeating: 0, count: 40)

    var memoryUsedGB: Double = 0
    var memoryTotalGB: Double = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824.0
    var memoryFraction: Double = 0
    var memoryPressure: MemoryPressureLevel = .normal
    var memoryHistory: [Double] = Array(repeating: 0, count: 40)

    var netDownBytesPerSec: Double = 0
    var netUpBytesPerSec: Double = 0
    var netDownHistory: [Double] = Array(repeating: 0, count: 40)
    var netUpHistory: [Double] = Array(repeating: 0, count: 40)

    var volumes: [VolumeStats] = []
    var thermal: ThermalLevel = .nominal
    var uptimeSeconds: TimeInterval = 0

    let chipName: String
    let coreCount: Int

    private var previousCPU: RawCPUTicks?
    private var previousNet: RawNetCounters?
    private var pollTask: Task<Void, Never>?
    private var volumeTickCounter = 0

    init() {
        self.chipName = Self.readSysctlString("machdep.cpu.brand_string")
            ?? Self.readSysctlString("hw.model")
            ?? "Apple Silicon"
        self.coreCount = ProcessInfo.processInfo.processorCount
    }

    func start() {
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                self.sampleOnce()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func sampleOnce() {
        // CPU
        if let ticks = Self.readCPUTicks() {
            if let prev = previousCPU {
                let dUser = Double(ticks.user &- prev.user)
                let dSystem = Double(ticks.system &- prev.system)
                let dIdle = Double(ticks.idle &- prev.idle)
                let dNice = Double(ticks.nice &- prev.nice)
                let total = dUser + dSystem + dIdle + dNice
                if total > 0 {
                    let userPct = (dUser + dNice) / total
                    let sysPct = dSystem / total
                    let combined = min(1.0, max(0.0, userPct + sysPct))
                    self.cpuUser = userPct
                    self.cpuSystem = sysPct
                    self.cpuTotal = combined
                    Self.appendHistory(&self.cpuHistory, value: combined)
                }
            }
            previousCPU = ticks
        }

        // Memory
        let mem = Self.readMemoryStats()
        self.memoryUsedGB = mem.usedGB
        self.memoryTotalGB = mem.totalGB
        self.memoryFraction = mem.fraction
        self.memoryPressure = mem.pressure
        Self.appendHistory(&self.memoryHistory, value: mem.fraction)

        // Network
        let net = Self.readNetworkCounters()
        if let prev = previousNet {
            let dt = net.timestamp.timeIntervalSince(prev.timestamp)
            if dt > 0.1 {
                let dIn = net.inBytes >= prev.inBytes ? Double(net.inBytes - prev.inBytes) : 0
                let dOut = net.outBytes >= prev.outBytes ? Double(net.outBytes - prev.outBytes) : 0
                self.netDownBytesPerSec = dIn / dt
                self.netUpBytesPerSec = dOut / dt
                Self.appendHistory(&self.netDownHistory, value: self.netDownBytesPerSec)
                Self.appendHistory(&self.netUpHistory, value: self.netUpBytesPerSec)
            }
        }
        previousNet = net

        // Volumes (every 10 seconds to stay ultra light)
        if volumeTickCounter % 10 == 0 || volumes.isEmpty {
            self.volumes = Self.readVolumes()
        }
        volumeTickCounter += 1

        // Thermal & Uptime
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: self.thermal = .nominal
        case .fair: self.thermal = .fair
        case .serious: self.thermal = .serious
        case .critical: self.thermal = .critical
        @unknown default: self.thermal = .nominal
        }
        self.uptimeSeconds = ProcessInfo.processInfo.systemUptime
    }

    var formattedUptime: String {
        let totalMinutes = Int(uptimeSeconds) / 60
        let days = totalMinutes / (60 * 24)
        let hours = (totalMinutes % (60 * 24)) / 60
        let minutes = totalMinutes % 60
        if days > 0 {
            return "\(days)일 \(hours)시간"
        } else if hours > 0 {
            return "\(hours)시간 \(minutes)분"
        } else {
            return "\(minutes)분"
        }
    }

    static func formatSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_048_576 {
            return String(format: "%.1f MB/s", bytesPerSec / 1_048_576.0)
        } else if bytesPerSec >= 1024 {
            return String(format: "%.0f KB/s", bytesPerSec / 1024.0)
        } else {
            return String(format: "%.0f B/s", bytesPerSec)
        }
    }

    private static func appendHistory(_ array: inout [Double], value: Double, limit: Int = 40) {
        array.append(value)
        if array.count > limit {
            array.removeFirst(array.count - limit)
        }
    }

    private static func readSysctlString(_ name: String) -> String? {
        var size: Int = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    private static func readCPUTicks() -> RawCPUTicks? {
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        var cpuInfo = host_cpu_load_info_data_t()
        let result = withUnsafeMutablePointer(to: &cpuInfo) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return RawCPUTicks(
            user: UInt64(cpuInfo.cpu_ticks.0),
            system: UInt64(cpuInfo.cpu_ticks.1),
            idle: UInt64(cpuInfo.cpu_ticks.2),
            nice: UInt64(cpuInfo.cpu_ticks.3)
        )
    }

    private static func readMemoryStats() -> (usedGB: Double, totalGB: Double, fraction: Double, pressure: MemoryPressureLevel) {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = totalBytes / 1_073_741_824.0

        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &vmStats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else {
            return (0, totalGB, 0, .normal)
        }

        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let ps = Double(pageSize)

        // Activity Monitor style "Memory Used" = App (internal - purgeable) + Wired + Compressed
        let internalPages = Double(vmStats.internal_page_count)
        let purgeablePages = Double(vmStats.purgeable_count)
        let wiredPages = Double(vmStats.wire_count)
        let compressedPages = Double(vmStats.compressor_page_count)
        let usedBytes = max(0, (internalPages - purgeablePages + wiredPages + compressedPages) * ps)
        let usedGB = usedBytes / 1_073_741_824.0
        let fraction = min(1.0, max(0.0, usedBytes / totalBytes))

        let pressure: MemoryPressureLevel
        if fraction >= 0.85 {
            pressure = .critical
        } else if fraction >= 0.70 {
            pressure = .warning
        } else {
            pressure = .normal
        }

        return (usedGB, totalGB, fraction, pressure)
    }

    private static func readNetworkCounters() -> RawNetCounters {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        var totalIn: UInt64 = 0
        var totalOut: UInt64 = 0

        if getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr {
            defer { freeifaddrs(ifaddr) }
            var cursor: UnsafeMutablePointer<ifaddrs>? = firstAddr
            while let current = cursor {
                let flags = Int32(current.pointee.ifa_flags)
                let isUp = (flags & IFF_UP) != 0
                let isLoopback = (flags & IFF_LOOPBACK) != 0
                if isUp && !isLoopback,
                   let addr = current.pointee.ifa_addr,
                   addr.pointee.sa_family == UInt8(AF_LINK),
                   let dataPtr = current.pointee.ifa_data {
                    let name = String(cString: current.pointee.ifa_name)
                    if name.hasPrefix("en") {
                        let ifData = dataPtr.assumingMemoryBound(to: if_data.self).pointee
                        totalIn &+= UInt64(ifData.ifi_ibytes)
                        totalOut &+= UInt64(ifData.ifi_obytes)
                    }
                }
                cursor = current.pointee.ifa_next
            }
        }
        return RawNetCounters(inBytes: totalIn, outBytes: totalOut, timestamp: Date())
    }

    private static func readVolumes() -> [VolumeStats] {
        let keys: [URLResourceKey] = [
            .volumeNameKey,
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey,
            .volumeIsInternalKey,
            .volumeIsLocalKey
        ]
        guard let urls = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: keys,
            options: [.skipHiddenVolumes]
        ) else {
            return []
        }

        var result: [VolumeStats] = []
        var seenNames = Set<String>()

        for url in urls {
            guard let values = try? url.resourceValues(forKeys: Set(keys)),
                  let isLocal = values.volumeIsLocal, isLocal,
                  let name = values.volumeName,
                  let total = values.volumeTotalCapacity, total > 1_000_000_000 else {
                continue
            }
            if name == "Recovery" || name == "Preboot" || name == "VM" || seenNames.contains(name) {
                continue
            }
            seenNames.insert(name)

            // On ExFAT/FAT32 external drives, volumeAvailableCapacityForImportantUsage returns 0
            // even when the drive is empty. Combine with volumeAvailableCapacity and statfs fallback.
            let importantAvail = values.volumeAvailableCapacityForImportantUsage ?? 0
            let basicAvail = values.volumeAvailableCapacity.map { Int64($0) } ?? 0
            var available = max(importantAvail, basicAvail)

            if available == 0 {
                var fsStats = statfs()
                if statfs(url.path, &fsStats) == 0 {
                    available = Int64(fsStats.f_bavail) * Int64(fsStats.f_bsize)
                }
            }

            let total64 = Int64(total)
            let used64 = max(0, min(total64, total64 - available))
            let isExternal = !(values.volumeIsInternal ?? true)

            result.append(VolumeStats(
                id: url.path,
                name: name,
                usedBytes: used64,
                totalBytes: total64,
                isExternal: isExternal
            ))
        }

        // Put root/internal first, then external drives (like Wokyis NVMe / ARK)
        return result.sorted { lhs, rhs in
            if lhs.isExternal != rhs.isExternal {
                return !lhs.isExternal
            }
            return lhs.name < rhs.name
        }
    }
}
