import Foundation

/// System performance statistics
public struct SystemStats {
    public let cpuUsage: Double // 0.0 to 1.0
    public let memoryUsage: Double // 0.0 to 1.0
    public let memoryUsedBytes: Int64
    public let memoryTotalBytes: Int64
    public let diskUsedBytes: Int64
    public let diskTotalBytes: Int64

    public init(
        cpuUsage: Double,
        memoryUsage: Double,
        memoryUsedBytes: Int64,
        memoryTotalBytes: Int64,
        diskUsedBytes: Int64,
        diskTotalBytes: Int64
    ) {
        self.cpuUsage = cpuUsage
        self.memoryUsage = memoryUsage
        self.memoryUsedBytes = memoryUsedBytes
        self.memoryTotalBytes = memoryTotalBytes
        self.diskUsedBytes = diskUsedBytes
        self.diskTotalBytes = diskTotalBytes
    }

    public var diskUsage: Double {
        Double(diskUsedBytes) / Double(diskTotalBytes)
    }

    public var memoryUsedFormatted: String {
        ByteCountFormatter.string(fromByteCount: memoryUsedBytes, countStyle: .memory)
    }

    public var memoryTotalFormatted: String {
        ByteCountFormatter.string(fromByteCount: memoryTotalBytes, countStyle: .memory)
    }

    public var diskUsedFormatted: String {
        ByteCountFormatter.string(fromByteCount: diskUsedBytes, countStyle: .file)
    }

    public var diskTotalFormatted: String {
        ByteCountFormatter.string(fromByteCount: diskTotalBytes, countStyle: .file)
    }
}
