import Darwin
import Foundation

enum SystemTelemetry {
    static func snapshot() -> SystemSnapshot {
        let chip = sysctlString("machdep.cpu.brand_string") ?? "Apple Silicon"
        let cores = ProcessInfo.processInfo.processorCount
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = totalBytes / 1_073_741_824.0
        let usedGB = usedMemoryGB(totalGB: totalGB)

        let thermal: String
        switch ProcessInfo.processInfo.thermalState {
        case .nominal:  thermal = "NOMINAL"
        case .fair:     thermal = "WARM"
        case .serious:  thermal = "ELEVATED"
        case .critical: thermal = "CRITICAL"
        @unknown default: thermal = "NOMINAL"
        }

        return SystemSnapshot(
            chipName: chip,
            cpuCores: cores,
            totalMemoryGB: totalGB,
            usedMemoryGB: usedGB,
            thermalState: thermal
        )
    }

    private static func sysctlString(_ name: String) -> String? {
        var size: Int = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buf = [UInt8](repeating: 0, count: size)
        guard sysctlbyname(name, &buf, &size, nil, 0) == 0 else { return nil }
        let trimmed = buf.prefix { $0 != 0 }
        return String(decoding: trimmed, as: UTF8.self)
    }

    private static func usedMemoryGB(totalGB: Double) -> Double {
        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let hostPort = mach_host_self()
        let result = withUnsafeMutablePointer(to: &vmStats) { ptr -> kern_return_t in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(hostPort, HOST_VM_INFO64, intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return totalGB * 0.35 }

        let pageSize = Double(getpagesize())
        let active = Double(vmStats.active_count) * pageSize
        let wired = Double(vmStats.wire_count) * pageSize
        let compressed = Double(vmStats.compressor_page_count) * pageSize
        let usedBytes = active + wired + compressed
        return min(totalGB, usedBytes / 1_073_741_824.0)
    }
}
