import Darwin
import Foundation

/// Errors thrown while querying macOS kernel memory statistics.
public enum MemoryMetricsError: Error, LocalizedError, Equatable, Sendable {
    case sysctlFailed(name: String, errnoValue: Int32)
    case hostStatisticsFailed(kernReturn: kern_return_t)
    case invalidTotalMemory

    public var errorDescription: String? {
        switch self {
        case let .sysctlFailed(name, errnoValue):
            "Failed to read sysctl '\(name)' (errno \(errnoValue))."
        case let .hostStatisticsFailed(kernReturn):
            "host_statistics64 failed with code \(kernReturn)."
        case .invalidTotalMemory:
            "System reported zero physical memory."
        }
    }
}

/// Abstraction for capturing point-in-time memory pressure snapshots.
public protocol MemoryMetricsProviding: Sendable {
    func captureSnapshot() throws -> MemoryPressureSnapshot
}

/// Queries live macOS kernel memory pressure, `vm_statistics64`, and swap metrics.
public struct SystemMemoryMetricsProvider: MemoryMetricsProviding {
    public init() {}

    public func captureSnapshot() throws -> MemoryPressureSnapshot {
        let totalBytes: UInt64 = try readSysctl("hw.memsize")
        guard totalBytes > 0 else {
            throw MemoryMetricsError.invalidTotalMemory
        }

        let vmStats = try readVMStatistics()
        let pageSize = try readPageSize()

        let internalPages = UInt64(vmStats.internal_page_count)
        let purgeablePages = UInt64(vmStats.purgeable_count)
        let appPages = internalPages >= purgeablePages ? internalPages - purgeablePages : 0
        let appBytes = appPages * pageSize
        let wiredBytes = UInt64(vmStats.wire_count) * pageSize
        let compressedBytes = UInt64(vmStats.compressor_page_count) * pageSize
        let cachedBytes = (UInt64(vmStats.external_page_count) + purgeablePages) * pageSize
        let freeBytes = UInt64(vmStats.free_count) * pageSize

        let swapUsage: xsw_usage = (try? readSysctl("vm.swapusage")) ?? xsw_usage()
        let breakdown = MemoryBreakdown(
            totalBytes: totalBytes,
            appBytes: appBytes,
            wiredBytes: wiredBytes,
            compressedBytes: compressedBytes,
            cachedBytes: cachedBytes,
            freeBytes: freeBytes,
            swapUsedBytes: swapUsage.xsu_used,
            swapTotalBytes: swapUsage.xsu_total
        )

        // `kern.memorystatus_level` reports available memory headroom (0...100);
        // inverting it yields the system memory pressure percentage.
        let rawAvailable: Int32? = try? readSysctl("kern.memorystatus_level")
        let availablePercentage = rawAvailable.map { min(100, max(0, Int($0))) }
        let exactPercentage = availablePercentage.map { Double(100 - $0) }
            ?? breakdown.fallbackPressurePercentage

        let rawPressureLevel: Int32? = try? readSysctl("kern.memorystatus_vm_pressure_level")
        let level = rawPressureLevel.map(MemoryPressureLevel.init(kernelValue:))
            ?? MemoryPressureLevel(pressurePercentage: exactPercentage)

        return MemoryPressureSnapshot(
            timestamp: Date(),
            level: level,
            exactPercentage: exactPercentage,
            availablePercentage: availablePercentage,
            breakdown: breakdown
        )
    }

    private func readVMStatistics() throws -> vm_statistics64 {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let hostPort = mach_host_self()
        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPointer in
                host_statistics64(hostPort, HOST_VM_INFO64, intPointer, &count)
            }
        }
        guard result == KERN_SUCCESS else {
            throw MemoryMetricsError.hostStatisticsFailed(kernReturn: result)
        }
        return stats
    }

    private func readPageSize() throws -> UInt64 {
        var pageSize: vm_size_t = 0
        let result = host_page_size(mach_host_self(), &pageSize)
        guard result == KERN_SUCCESS, pageSize > 0 else {
            throw MemoryMetricsError.hostStatisticsFailed(kernReturn: result)
        }
        return UInt64(pageSize)
    }

    private func readSysctl<T>(_ name: String) throws -> T {
        var size = MemoryLayout<T>.size
        let buffer = UnsafeMutableRawPointer.allocate(
            byteCount: size,
            alignment: MemoryLayout<T>.alignment
        )
        defer { buffer.deallocate() }
        buffer.initializeMemory(as: UInt8.self, repeating: 0, count: size)

        let status = sysctlbyname(name, buffer, &size, nil, 0)
        guard status == 0 else {
            throw MemoryMetricsError.sysctlFailed(name: name, errnoValue: errno)
        }
        return buffer.load(as: T.self)
    }
}
