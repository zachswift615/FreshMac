import Foundation

/// Analyzes disk storage and finds large files/folders
public final class StorageAnalyzer: @unchecked Sendable {
    private let fileManager = FileManager.default

    public struct StorageItem: Identifiable, Sendable {
        public let id = UUID()
        public let path: URL
        public let name: String
        public let size: Int64
        public let isDirectory: Bool
        public let children: [StorageItem]

        public init(path: URL, name: String, size: Int64, isDirectory: Bool, children: [StorageItem] = []) {
            self.path = path
            self.name = name
            self.size = size
            self.isDirectory = isDirectory
            self.children = children
        }

        public var sizeFormatted: String {
            ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
        }
    }

    public init() {}

    /// Analyze storage starting from a root path
    public func analyzeStorage(at path: URL, maxDepth: Int = 3) async throws -> StorageItem {
        return try await analyzeDirectory(at: path, currentDepth: 0, maxDepth: maxDepth)
    }

    /// Scan the immediate children of a directory, computing the full recursive
    /// size of each child folder. Returns items sorted largest-first.
    ///
    /// This powers the drill-down browser: it's the "du -d 1" of the directory.
    /// Supports cooperative cancellation so a superseded scan stops promptly.
    public func scanChildren(of path: URL) async throws -> [StorageItem] {
        let contents = try fileManager.contentsOfDirectory(
            at: path,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        )

        var items: [StorageItem] = []
        items.reserveCapacity(contents.count)

        for entry in contents {
            try Task.checkCancellation()

            let resourceValues = try? entry.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            let isDirectory = resourceValues?.isDirectory ?? false

            let size: Int64
            if isDirectory {
                size = (try? calculateDirectorySize(entry)) ?? 0
            } else {
                size = Int64(resourceValues?.fileSize ?? 0)
            }

            items.append(StorageItem(
                path: entry,
                name: entry.lastPathComponent,
                size: size,
                isDirectory: isDirectory
            ))
        }

        return items.sorted { $0.size > $1.size }
    }

    /// Find the largest files in a directory
    public func findLargestFiles(at path: URL, limit: Int = 10) async throws -> [StorageItem] {
        var files: [StorageItem] = []

        let enumerator = fileManager.enumerator(
            at: path,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        )

        var scanned = 0
        while let fileURL = enumerator?.nextObject() as? URL {
            scanned += 1
            if scanned % 512 == 0 {
                try Task.checkCancellation()
            }
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .isRegularFileKey])

                if resourceValues.isRegularFile == true, let size = resourceValues.fileSize {
                    files.append(StorageItem(
                        path: fileURL,
                        name: fileURL.lastPathComponent,
                        size: Int64(size),
                        isDirectory: false
                    ))
                }
            } catch {
                continue
            }
        }

        return Array(files.sorted { $0.size > $1.size }.prefix(limit))
    }

    /// Find duplicate files based on size and content
    public func findDuplicates(at path: URL) async throws -> [[StorageItem]] {
        var filesBySize: [Int64: [URL]] = [:]

        // First pass: group files by size
        let enumerator = fileManager.enumerator(
            at: path,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        )

        while let fileURL = enumerator?.nextObject() as? URL {
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])

                if resourceValues.isRegularFile == true, let size = resourceValues.fileSize, size > 0 {
                    filesBySize[Int64(size), default: []].append(fileURL)
                }
            } catch {
                continue
            }
        }

        // Second pass: find actual duplicates by comparing content hash
        var duplicateGroups: [[StorageItem]] = []

        for (size, urls) in filesBySize where urls.count > 1 {
            var hashGroups: [String: [URL]] = [:]

            for url in urls {
                if let hash = try? fileHash(at: url) {
                    hashGroups[hash, default: []].append(url)
                }
            }

            for (_, duplicateUrls) in hashGroups where duplicateUrls.count > 1 {
                let items = duplicateUrls.map { url in
                    StorageItem(path: url, name: url.lastPathComponent, size: size, isDirectory: false)
                }
                duplicateGroups.append(items)
            }
        }

        return duplicateGroups
    }

    // MARK: - Private Methods

    private func analyzeDirectory(at path: URL, currentDepth: Int, maxDepth: Int) async throws -> StorageItem {
        guard currentDepth < maxDepth else {
            let size = try calculateDirectorySize(path)
            return StorageItem(path: path, name: path.lastPathComponent, size: size, isDirectory: true)
        }

        var children: [StorageItem] = []
        var totalSize: Int64 = 0

        let contents = try fileManager.contentsOfDirectory(
            at: path,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        )

        for item in contents {
            do {
                let resourceValues = try item.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])

                if resourceValues.isDirectory == true {
                    let childItem = try await analyzeDirectory(at: item, currentDepth: currentDepth + 1, maxDepth: maxDepth)
                    children.append(childItem)
                    totalSize += childItem.size
                } else if let size = resourceValues.fileSize {
                    let childItem = StorageItem(path: item, name: item.lastPathComponent, size: Int64(size), isDirectory: false)
                    children.append(childItem)
                    totalSize += Int64(size)
                }
            } catch {
                continue
            }
        }

        return StorageItem(
            path: path,
            name: path.lastPathComponent,
            size: totalSize,
            isDirectory: true,
            children: children.sorted { $0.size > $1.size }
        )
    }

    private func calculateDirectorySize(_ url: URL) throws -> Int64 {
        var totalSize: Int64 = 0
        var scanned = 0

        let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        )

        while let fileURL = enumerator?.nextObject() as? URL {
            scanned += 1
            if scanned % 512 == 0 {
                try Task.checkCancellation()
            }
            if let size = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                totalSize += Int64(size)
            }
        }

        return totalSize
    }

    private func fileHash(at url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        return data.base64EncodedString()
    }
}
