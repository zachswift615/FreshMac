import Foundation

/// Represents an item that can be cleaned from the system
public struct CleanableItem: Identifiable, Hashable {
    public let id = UUID()
    public let path: URL
    public let size: Int64
    public let category: CleanCategory
    public let description: String
    public var isSelected: Bool

    public init(path: URL, size: Int64, category: CleanCategory, description: String, isSelected: Bool = true) {
        self.path = path
        self.size = size
        self.category = category
        self.description = description
        self.isSelected = isSelected
    }

    public var sizeFormatted: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

/// Categories of cleanable items
public enum CleanCategory: String, CaseIterable, Identifiable {
    case systemCache = "System Caches"
    case applicationCache = "Application Caches"
    case logs = "Log Files"
    case downloads = "Broken Downloads"
    case trash = "Trash"
    case languages = "Language Files"
    case iosBackups = "iOS Backups"
    case duplicates = "Duplicate Files"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .systemCache: return "gear.circle"
        case .applicationCache: return "app.badge"
        case .logs: return "doc.text"
        case .downloads: return "arrow.down.circle"
        case .trash: return "trash"
        case .languages: return "globe"
        case .iosBackups: return "iphone.circle"
        case .duplicates: return "doc.on.doc"
        }
    }
}
