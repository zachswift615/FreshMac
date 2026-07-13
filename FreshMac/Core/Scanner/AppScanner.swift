import Foundation
import Models

/// Scanner for installed applications
public class AppScanner {
    private let fileManager = FileManager.default

    public init() {}

    /// Scan for all installed applications
    public func scanApplications() async throws -> [AppInfo] {
        var apps: [AppInfo] = []

        let applicationDirs = [
            "/Applications",
            "\(NSHomeDirectory())/Applications"
        ]

        for dir in applicationDirs {
            guard fileManager.fileExists(atPath: dir) else { continue }

            let contents = try fileManager.contentsOfDirectory(atPath: dir)

            for item in contents {
                if item.hasSuffix(".app") {
                    let appPath = "\(dir)/\(item)"
                    if let appInfo = try? getAppInfo(at: URL(fileURLWithPath: appPath)) {
                        apps.append(appInfo)
                    }
                }
            }
        }

        return apps.sorted { $0.name < $1.name }
    }

    /// Get information about an app bundle
    private func getAppInfo(at url: URL) throws -> AppInfo {
        let infoPlistURL = url.appendingPathComponent("Contents/Info.plist")

        guard let plistData = try? Data(contentsOf: infoPlistURL),
              let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any] else {
            throw NSError(domain: "AppScanner", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to read Info.plist"])
        }

        let name = plist["CFBundleName"] as? String ?? url.deletingPathExtension().lastPathComponent
        let bundleIdentifier = plist["CFBundleIdentifier"] as? String ?? ""
        let version = plist["CFBundleShortVersionString"] as? String ?? "Unknown"

        let size = try calculateDirectorySize(url)

        // Find associated files
        let associatedFiles = findAssociatedFiles(bundleIdentifier: bundleIdentifier)

        // Get last used date from app bundle
        let attributes = try fileManager.attributesOfItem(atPath: url.path)
        let lastUsed = attributes[.modificationDate] as? Date

        return AppInfo(
            name: name,
            bundleIdentifier: bundleIdentifier,
            path: url,
            version: version,
            size: size,
            lastUsed: lastUsed,
            associatedFiles: associatedFiles
        )
    }

    /// Find associated files for an app (caches, preferences, support files)
    private func findAssociatedFiles(bundleIdentifier: String) -> [URL] {
        var files: [URL] = []

        let searchPaths = [
            "Library/Caches/\(bundleIdentifier)",
            "Library/Preferences/\(bundleIdentifier).plist",
            "Library/Application Support/\(bundleIdentifier)",
            "Library/Saved Application State/\(bundleIdentifier).savedState",
            "Library/Cookies/\(bundleIdentifier).binarycookies"
        ]

        let homeDir = NSHomeDirectory()

        for path in searchPaths {
            let fullPath = "\(homeDir)/\(path)"
            if fileManager.fileExists(atPath: fullPath) {
                files.append(URL(fileURLWithPath: fullPath))
            }
        }

        return files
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
