import Foundation
import Models

/// Main scanner for system junk files
public class SystemScanner {
    private let fileManager = FileManager.default

    public init() {}

    /// Scan for all cleanable items on the system
    public func scanSystem() async throws -> ScanResult {
        var allItems: [CleanableItem] = []

        // Scan all categories in parallel
        async let caches = scanCaches()
        async let logs = scanLogs()
        async let downloads = scanBrokenDownloads()
        async let trash = scanTrash()
        async let languages = scanLanguageFiles()

        allItems.append(contentsOf: try await caches)
        allItems.append(contentsOf: try await logs)
        allItems.append(contentsOf: try await downloads)
        allItems.append(contentsOf: try await trash)
        allItems.append(contentsOf: try await languages)

        return ScanResult(items: allItems)
    }

    /// Scan system and application caches
    private func scanCaches() async throws -> [CleanableItem] {
        var items: [CleanableItem] = []

        // User caches
        if let userCachesDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first {
            items.append(contentsOf: try scanDirectory(userCachesDir, category: .applicationCache))
        }

        // System caches (requires elevated privileges)
        let systemCachesPath = "/Library/Caches"
        if fileManager.fileExists(atPath: systemCachesPath) {
            items.append(contentsOf: try scanDirectory(URL(fileURLWithPath: systemCachesPath), category: .systemCache))
        }

        return items
    }

    /// Scan log files
    private func scanLogs() async throws -> [CleanableItem] {
        var items: [CleanableItem] = []

        // User logs
        if let userLogsDir = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first?.appendingPathComponent("Logs") {
            items.append(contentsOf: try scanDirectory(userLogsDir, category: .logs))
        }

        // System logs (requires elevated privileges)
        let systemLogsPath = "/var/log"
        if fileManager.fileExists(atPath: systemLogsPath) {
            items.append(contentsOf: try scanDirectory(URL(fileURLWithPath: systemLogsPath), category: .logs))
        }

        return items
    }

    /// Scan for broken or incomplete downloads
    private func scanBrokenDownloads() async throws -> [CleanableItem] {
        var items: [CleanableItem] = []

        if let downloadsDir = fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first {
            let contents = try fileManager.contentsOfDirectory(at: downloadsDir, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey])

            for url in contents {
                let fileName = url.lastPathComponent

                // Check for partial download files
                if fileName.hasSuffix(".download") || fileName.hasSuffix(".crdownload") || fileName.hasSuffix(".part") {
                    if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                        items.append(CleanableItem(
                            path: url,
                            size: Int64(size),
                            category: .downloads,
                            description: "Incomplete download: \(fileName)"
                        ))
                    }
                }
            }
        }

        return items
    }

    /// Scan trash
    private func scanTrash() async throws -> [CleanableItem] {
        var items: [CleanableItem] = []

        if let trashURL = fileManager.urls(for: .trashDirectory, in: .userDomainMask).first {
            let size = try calculateDirectorySize(trashURL)
            if size > 0 {
                items.append(CleanableItem(
                    path: trashURL,
                    size: size,
                    category: .trash,
                    description: "Trash contents"
                ))
            }
        }

        return items
    }

    /// Scan for unused language localization files
    private func scanLanguageFiles() async throws -> [CleanableItem] {
        var items: [CleanableItem] = []
        let currentLanguage = Locale.current.language.languageCode?.identifier ?? "en"

        let applicationsPath = "/Applications"
        guard let apps = try? fileManager.contentsOfDirectory(atPath: applicationsPath) else { return items }

        for app in apps {
            let appPath = "\(applicationsPath)/\(app)"
            let resourcesPath = "\(appPath)/Contents/Resources"

            guard fileManager.fileExists(atPath: resourcesPath) else { continue }

            if let resources = try? fileManager.contentsOfDirectory(atPath: resourcesPath) {
                for resource in resources {
                    if resource.hasSuffix(".lproj") && !resource.hasPrefix(currentLanguage) && resource != "Base.lproj" {
                        let langPath = "\(resourcesPath)/\(resource)"
                        if let size = try? calculateDirectorySize(URL(fileURLWithPath: langPath)) {
                            items.append(CleanableItem(
                                path: URL(fileURLWithPath: langPath),
                                size: size,
                                category: .languages,
                                description: "Unused language: \(resource) in \(app)"
                            ))
                        }
                    }
                }
            }
        }

        return items
    }

    /// Recursively scan a directory
    private func scanDirectory(_ url: URL, category: CleanCategory) throws -> [CleanableItem] {
        var items: [CleanableItem] = []

        guard fileManager.fileExists(atPath: url.path) else { return items }

        let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey])

        while let fileURL = enumerator?.nextObject() as? URL {
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])

                if resourceValues.isDirectory == false, let size = resourceValues.fileSize {
                    items.append(CleanableItem(
                        path: fileURL,
                        size: Int64(size),
                        category: category,
                        description: fileURL.lastPathComponent
                    ))
                }
            } catch {
                // Skip files we can't access
                continue
            }
        }

        return items
    }

    /// Calculate total size of a directory
    private func calculateDirectorySize(_ url: URL) throws -> Int64 {
        var totalSize: Int64 = 0

        let enumerator = fileManager.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey])

        while let fileURL = enumerator?.nextObject() as? URL {
            if let size = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                totalSize += Int64(size)
            }
        }

        return totalSize
    }
}
