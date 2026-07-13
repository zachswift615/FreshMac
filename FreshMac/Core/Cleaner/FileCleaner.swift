import Foundation
import Models

/// Handles safe deletion of cleanable items
public class FileCleaner {
    private let fileManager = FileManager.default

    public init() {}

    /// Clean selected items
    public func clean(_ items: [CleanableItem]) async throws -> Int64 {
        var totalCleaned: Int64 = 0

        for item in items where item.isSelected {
            do {
                if item.category == .trash {
                    // Empty trash
                    try await emptyTrash()
                    totalCleaned += item.size
                } else {
                    // Delete individual file/directory
                    try fileManager.removeItem(at: item.path)
                    totalCleaned += item.size
                }
            } catch {
                // Log error but continue with other items
                print("Failed to delete \(item.path): \(error)")
            }
        }

        return totalCleaned
    }

    /// Empty the trash
    private func emptyTrash() async throws {
        guard let trashURL = fileManager.urls(for: .trashDirectory, in: .userDomainMask).first else {
            throw NSError(domain: "FileCleaner", code: 1, userInfo: [NSLocalizedDescriptionKey: "Trash not found"])
        }

        let contents = try fileManager.contentsOfDirectory(at: trashURL, includingPropertiesForKeys: nil)

        for item in contents {
            try fileManager.removeItem(at: item)
        }
    }

    /// Uninstall an application completely
    public func uninstallApp(_ app: AppInfo) async throws {
        // Remove app bundle
        try fileManager.removeItem(at: app.path)

        // Remove associated files
        for file in app.associatedFiles {
            try? fileManager.removeItem(at: file)
        }
    }
}
