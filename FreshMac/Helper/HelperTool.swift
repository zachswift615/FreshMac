import Foundation

/// Privileged helper tool for operations requiring elevated permissions
/// This helper is installed using SMJobBless and runs with root privileges

class HelperTool: NSObject {
    static let shared = HelperTool()

    private override init() {
        super.init()
    }

    /// Delete files with elevated privileges
    func deleteFiles(at paths: [String], completion: @escaping (Bool, Error?) -> Void) {
        let fileManager = FileManager.default

        for path in paths {
            do {
                try fileManager.removeItem(atPath: path)
            } catch {
                completion(false, error)
                return
            }
        }

        completion(true, nil)
    }

    /// Empty system caches
    func emptySystemCaches(completion: @escaping (Bool, Error?) -> Void) {
        let systemCachePaths = [
            "/Library/Caches",
            "/System/Library/Caches"
        ]

        deleteFiles(at: systemCachePaths, completion: completion)
    }

    /// Clean system logs
    func cleanSystemLogs(completion: @escaping (Bool, Error?) -> Void) {
        let logPaths = [
            "/var/log"
        ]

        // Clean old logs (keep recent ones)
        let fileManager = FileManager.default

        for logPath in logPaths {
            guard let enumerator = fileManager.enumerator(atPath: logPath) else { continue }

            while let file = enumerator.nextObject() as? String {
                let fullPath = "\(logPath)/\(file)"
                guard let attributes = try? fileManager.attributesOfItem(atPath: fullPath),
                      let modDate = attributes[.modificationDate] as? Date else {
                    continue
                }

                // Delete logs older than 30 days
                if Date().timeIntervalSince(modDate) > 30 * 24 * 60 * 60 {
                    try? fileManager.removeItem(atPath: fullPath)
                }
            }
        }

        completion(true, nil)
    }
}

// MARK: - Helper Protocol

@objc protocol HelperProtocol {
    func deleteFiles(at paths: [String], withReply reply: @escaping (Bool, Error?) -> Void)
    func emptySystemCaches(withReply reply: @escaping (Bool, Error?) -> Void)
    func cleanSystemLogs(withReply reply: @escaping (Bool, Error?) -> Void)
}

// MARK: - Helper Implementation

class Helper: NSObject, HelperProtocol {
    func deleteFiles(at paths: [String], withReply reply: @escaping (Bool, Error?) -> Void) {
        HelperTool.shared.deleteFiles(at: paths, completion: reply)
    }

    func emptySystemCaches(withReply reply: @escaping (Bool, Error?) -> Void) {
        HelperTool.shared.emptySystemCaches(completion: reply)
    }

    func cleanSystemLogs(withReply reply: @escaping (Bool, Error?) -> Void) {
        HelperTool.shared.cleanSystemLogs(completion: reply)
    }
}
