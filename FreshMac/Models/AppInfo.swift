import Foundation

/// Information about an installed application
public struct AppInfo: Identifiable, Hashable {
    public let id = UUID()
    public let name: String
    public let bundleIdentifier: String
    public let path: URL
    public let version: String
    public let size: Int64
    public let lastUsed: Date?
    public let associatedFiles: [URL]

    public init(
        name: String,
        bundleIdentifier: String,
        path: URL,
        version: String,
        size: Int64,
        lastUsed: Date? = nil,
        associatedFiles: [URL] = []
    ) {
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.path = path
        self.version = version
        self.size = size
        self.lastUsed = lastUsed
        self.associatedFiles = associatedFiles
    }

    public var sizeFormatted: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    public var totalSize: Int64 {
        size + associatedFiles.reduce(0) { total, url in
            let fileSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
            return total + fileSize
        }
    }

    public var icon: String {
        "app.fill"
    }
}
