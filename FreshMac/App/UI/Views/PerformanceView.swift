import SwiftUI
import Core
import Models

struct PerformanceView: View {
    @StateObject private var viewModel = PerformanceViewModel()

    var body: some View {
        VStack(spacing: 20) {
            // Header
            Text("Performance Monitor")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top, 20)

            // System Stats
            if let stats = viewModel.systemStats {
                VStack(spacing: 16) {
                    // CPU Usage
                    StatCard(
                        title: "CPU Usage",
                        value: String(format: "%.1f%%", stats.cpuUsage * 100),
                        icon: "cpu",
                        color: stats.cpuUsage > 0.8 ? .red : .blue
                    )

                    // Memory Usage
                    StatCard(
                        title: "Memory Usage",
                        value: "\(stats.memoryUsedFormatted) / \(stats.memoryTotalFormatted)",
                        icon: "memorychip",
                        color: stats.memoryUsage > 0.8 ? .red : .green
                    )

                    // Disk Usage
                    StatCard(
                        title: "Disk Usage",
                        value: "\(stats.diskUsedFormatted) / \(stats.diskTotalFormatted)",
                        icon: "internaldrive",
                        color: stats.diskUsage > 0.9 ? .red : .orange
                    )
                }
                .padding(.horizontal)
            }

            // Top Processes
            if !viewModel.topProcesses.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Top Processes")
                        .font(.headline)

                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(viewModel.topProcesses) { process in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(process.name)
                                            .font(.subheadline)
                                            .lineLimit(1)

                                        Text("PID: \(process.pid)")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("CPU: \(String(format: "%.1f%%", process.cpuUsage))")
                                            .font(.caption)

                                        Text("MEM: \(String(format: "%.1f%%", process.memoryUsage))")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .frame(height: 200)
                }
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(12)
                .padding(.horizontal)
            }

            Spacer()

            // Refresh Button
            Button(action: {
                Task {
                    await viewModel.refresh()
                }
            }) {
                HStack {
                    if viewModel.isRefreshing {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text(viewModel.isRefreshing ? "Refreshing..." : "Refresh")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(viewModel.isRefreshing)
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .task {
            await viewModel.startMonitoring()
        }
        .onDisappear {
            viewModel.stopMonitoring()
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(color)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(value)
                    .font(.headline)
            }

            Spacer()
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

@MainActor
class PerformanceViewModel: ObservableObject {
    @Published var systemStats: SystemStats?
    @Published var topProcesses: [ProcessDetails] = []
    @Published var isRefreshing = false

    private let monitor = PerformanceMonitor()
    private var monitoringTask: Task<Void, Never>?

    func startMonitoring() async {
        monitoringTask = Task {
            while !Task.isCancelled {
                systemStats = monitor.getSystemStats()
                topProcesses = monitor.getTopProcesses(limit: 10)

                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func stopMonitoring() {
        monitoringTask?.cancel()
    }

    func refresh() async {
        isRefreshing = true
        systemStats = monitor.getSystemStats()
        topProcesses = monitor.getTopProcesses(limit: 10)
        isRefreshing = false
    }
}
