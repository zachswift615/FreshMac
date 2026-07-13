import Foundation

/// Static facts about the Mac, for display on the dashboard.
public struct SystemInfo: Sendable {
    public let computerName: String
    public let modelIdentifier: String   // e.g. "Mac14,6"
    public let chip: String              // e.g. "Apple M2 Max" / Intel brand string
    public let macOSVersion: String      // e.g. "macOS 15.2 (Sequoia)"
    public let processorCount: Int
    public let memoryBytes: Int64
    public let uptime: TimeInterval

    public var memoryFormatted: String {
        ByteCountFormatter.string(fromByteCount: memoryBytes, countStyle: .memory)
    }

    public var uptimeFormatted: String {
        let days = Int(uptime) / 86_400
        let hours = (Int(uptime) % 86_400) / 3_600
        let minutes = (Int(uptime) % 3_600) / 60
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }
}

public enum SystemInfoProvider {
    public static func current() -> SystemInfo {
        SystemInfo(
            computerName: computerName(),
            modelIdentifier: sysctlString("hw.model") ?? "Mac",
            chip: sysctlString("machdep.cpu.brand_string") ?? "Apple silicon",
            macOSVersion: osVersionString(),
            processorCount: ProcessInfo.processInfo.processorCount,
            memoryBytes: Int64(ProcessInfo.processInfo.physicalMemory),
            uptime: ProcessInfo.processInfo.systemUptime
        )
    }

    private static func computerName() -> String {
        Host.current().localizedName ?? ProcessInfo.processInfo.hostName
    }

    private static func osVersionString() -> String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        let name = marketingName(major: v.majorVersion)
        let version = v.patchVersion == 0
            ? "\(v.majorVersion).\(v.minorVersion)"
            : "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
        return name.isEmpty ? "macOS \(version)" : "macOS \(version) (\(name))"
    }

    private static func marketingName(major: Int) -> String {
        switch major {
        case 26: return "Tahoe"
        case 15: return "Sequoia"
        case 14: return "Sonoma"
        case 13: return "Ventura"
        case 12: return "Monterey"
        case 11: return "Big Sur"
        default: return ""
        }
    }

    private static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }
}
