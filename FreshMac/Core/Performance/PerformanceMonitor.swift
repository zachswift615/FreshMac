import Foundation
import IOKit
import Models

/// Monitors system performance (CPU, memory, disk)
public class PerformanceMonitor {
    public init() {}

    /// Get current system statistics
    public func getSystemStats() -> SystemStats {
        let cpuUsage = getCPUUsage()
        let (memoryUsed, memoryTotal) = getMemoryUsage()
        let (diskUsed, diskTotal) = getDiskUsage()

        return SystemStats(
            cpuUsage: cpuUsage,
            memoryUsage: Double(memoryUsed) / Double(memoryTotal),
            memoryUsedBytes: memoryUsed,
            memoryTotalBytes: memoryTotal,
            diskUsedBytes: diskUsed,
            diskTotalBytes: diskTotal
        )
    }

    /// Get running processes sorted by CPU/memory usage
    public func getTopProcesses(limit: Int = 10) -> [ProcessDetails] {
        var processes: [ProcessDetails] = []

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["-eo", "pid,pcpu,pmem,comm", "-r"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            let lines = output.components(separatedBy: .newlines).dropFirst() // Skip header

            for line in lines.prefix(limit) {
                let components = line.split(separator: " ", omittingEmptySubsequences: true)
                guard components.count >= 4 else { continue }

                if let pid = Int(components[0]),
                   let cpu = Double(components[1]),
                   let mem = Double(components[2]) {
                    let name = components[3...].joined(separator: " ")

                    processes.append(ProcessDetails(
                        pid: pid,
                        name: String(name),
                        cpuUsage: cpu,
                        memoryUsage: mem
                    ))
                }
            }
        } catch {
            print("Error getting processes: \(error)")
        }

        return processes
    }

    /// Get launch agents and daemons
    public func getLaunchAgents() -> [LaunchAgent] {
        var agents: [LaunchAgent] = []
        let fileManager = FileManager.default

        let paths = [
            "\(NSHomeDirectory())/Library/LaunchAgents",
            "/Library/LaunchAgents",
            "/Library/LaunchDaemons",
            "/System/Library/LaunchAgents",
            "/System/Library/LaunchDaemons"
        ]

        for path in paths {
            guard fileManager.fileExists(atPath: path) else { continue }

            let contents = (try? fileManager.contentsOfDirectory(atPath: path)) ?? []

            for item in contents {
                let fullPath = "\(path)/\(item)"
                let url = URL(fileURLWithPath: fullPath)

                if let data = try? Data(contentsOf: url),
                   let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                   let label = plist["Label"] as? String {

                    let isEnabled = !plist.keys.contains("Disabled") || (plist["Disabled"] as? Bool == false)

                    agents.append(LaunchAgent(
                        name: label,
                        path: url,
                        isEnabled: isEnabled,
                        isSystem: path.hasPrefix("/System")
                    ))
                }
            }
        }

        return agents.sorted { $0.name < $1.name }
    }

    // MARK: - Private Methods

    private func getCPUUsage() -> Double {
        var cpuInfo = processor_info_array_t(bitPattern: 0)
        var numCPUInfo: mach_msg_type_number_t = 0
        var numCPUs: natural_t = 0

        let err = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUs,
            &cpuInfo,
            &numCPUInfo
        )

        guard err == KERN_SUCCESS else {
            return 0.0
        }

        var totalUsage: Double = 0.0

        for i in 0..<Int(numCPUs) {
            let cpuLoadInfo = cpuInfo!.advanced(by: Int(CPU_STATE_MAX) * i)
                .withMemoryRebound(to: integer_t.self, capacity: Int(CPU_STATE_MAX)) { $0 }

            let user = Double(cpuLoadInfo[Int(CPU_STATE_USER)])
            let system = Double(cpuLoadInfo[Int(CPU_STATE_SYSTEM)])
            let nice = Double(cpuLoadInfo[Int(CPU_STATE_NICE)])
            let idle = Double(cpuLoadInfo[Int(CPU_STATE_IDLE)])

            let total = user + system + nice + idle
            if total > 0 {
                totalUsage += (user + system + nice) / total
            }
        }

        return totalUsage / Double(numCPUs)
    }

    private func getMemoryUsage() -> (used: Int64, total: Int64) {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)

        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            return (0, 0)
        }

        let pageSize = Int64(vm_kernel_page_size)
        let usedPages = Int64(stats.active_count + stats.wire_count + stats.compressor_page_count)
        let totalPages = Int64(Foundation.ProcessInfo.processInfo.physicalMemory) / pageSize

        return (usedPages * pageSize, totalPages * pageSize)
    }

    private func getDiskUsage() -> (used: Int64, total: Int64) {
        do {
            let fileURL = URL(fileURLWithPath: NSHomeDirectory())
            let values = try fileURL.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey])

            if let total = values.volumeTotalCapacity,
               let available = values.volumeAvailableCapacity {
                return (Int64(total - available), Int64(total))
            }
        } catch {
            print("Error getting disk usage: \(error)")
        }

        return (0, 0)
    }
}

// MARK: - Supporting Types

public struct ProcessDetails: Identifiable {
    public let id = UUID()
    public let pid: Int
    public let name: String
    public let cpuUsage: Double
    public let memoryUsage: Double

    public init(pid: Int, name: String, cpuUsage: Double, memoryUsage: Double) {
        self.pid = pid
        self.name = name
        self.cpuUsage = cpuUsage
        self.memoryUsage = memoryUsage
    }
}

public struct LaunchAgent: Identifiable {
    public let id = UUID()
    public let name: String
    public let path: URL
    public let isEnabled: Bool
    public let isSystem: Bool

    public init(name: String, path: URL, isEnabled: Bool, isSystem: Bool) {
        self.name = name
        self.path = path
        self.isEnabled = isEnabled
        self.isSystem = isSystem
    }
}
