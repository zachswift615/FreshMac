import Foundation

/// Result of a system scan
public struct ScanResult: Identifiable {
    public let id = UUID()
    public let items: [CleanableItem]
    public let scanDate: Date
    public let totalSize: Int64

    public init(items: [CleanableItem], scanDate: Date = Date()) {
        self.items = items
        self.scanDate = scanDate
        self.totalSize = items.reduce(0) { $0 + $1.size }
    }

    public var totalSizeFormatted: String {
        ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
    }

    public var itemsByCategory: [CleanCategory: [CleanableItem]] {
        Dictionary(grouping: items, by: { $0.category })
    }

    public var selectedItems: [CleanableItem] {
        items.filter { $0.isSelected }
    }

    public var selectedSize: Int64 {
        selectedItems.reduce(0) { $0 + $1.size }
    }
}
