import SwiftUI
import Core
import Models

struct DashboardView: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var cleanup: CleanupViewModel
    @StateObject private var viewModel = DashboardViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerSection

                if let info = viewModel.systemInfo, let stats = viewModel.stats {
                    StorageCard(stats: stats)
                    statGrid(info: info, stats: stats)
                }

                reclaimCard

                Spacer(minLength: 0)
            }
            .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear { viewModel.loadSystemOverview() }
    }

    // MARK: Header

    private var headerSection: some View {
        VStack(spacing: 6) {
            Image(systemName: "laptopcomputer")
                .font(.system(size: 44))
                .foregroundColor(.blue)
            Text(viewModel.systemInfo?.computerName ?? "This Mac")
                .font(.largeTitle).fontWeight(.bold)
            if let info = viewModel.systemInfo {
                Text("\(info.chip) · \(info.macOSVersion)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.top, 20)
        .padding(.bottom, 4)
    }

    // MARK: Stat grid

    private func statGrid(info: SystemInfo, stats: SystemStats) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            DashboardStatCard(icon: "memorychip", color: .purple, title: "Memory",
                     value: info.memoryFormatted, subtitle: "\(Int(stats.memoryUsage * 100))% in use")
            DashboardStatCard(icon: "cpu", color: .orange, title: "CPU Load",
                     value: "\(Int(stats.cpuUsage * 100))%", subtitle: "\(info.processorCount) cores")
            DashboardStatCard(icon: "clock", color: .green, title: "Uptime",
                     value: info.uptimeFormatted, subtitle: "since last restart")
            DashboardStatCard(icon: "desktopcomputer", color: .blue, title: "Model",
                     value: info.modelIdentifier, subtitle: info.macOSVersion)
        }
    }

    // MARK: Reclaim card

    private var reclaimCard: some View {
        Button(action: {
            if !cleanup.hasScanned && !cleanup.isScanning { cleanup.scan() }
            selectedTab = 2
        }) {
            HStack(spacing: 14) {
                Image(systemName: "sparkles")
                    .font(.system(size: 22))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.blue)
                    .cornerRadius(10)

                VStack(alignment: .leading, spacing: 3) {
                    Text(reclaimTitle).font(.headline)
                    Text(reclaimSubtitle).font(.caption).foregroundColor(.secondary)
                }

                Spacer()

                if cleanup.isScanning {
                    ProgressView().scaleEffect(0.8)
                }
                Image(systemName: "chevron.right").foregroundColor(.secondary)
            }
            .padding()
            .background(Color.blue.opacity(0.08))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.blue.opacity(0.25), lineWidth: 1))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }

    private var reclaimTitle: String {
        if cleanup.isScanning { return "Scanning for reclaimable space…" }
        if cleanup.hasScanned {
            return cleanup.total > 0 ? "Reclaim up to \(cleanup.totalFormatted)" : "Nothing to reclaim"
        }
        return "Free up disk space"
    }

    private var reclaimSubtitle: String {
        if cleanup.isScanning { return "\(cleanup.items.count) items found so far" }
        if cleanup.hasScanned {
            return cleanup.total > 0
                ? "\(cleanup.items.count) caches, logs & build files you can safely remove →"
                : "Your Mac is already lean 🎉"
        }
        return "Scan caches, logs & build artifacts you can safely remove →"
    }

}

// MARK: - Cards

struct StorageCard: View {
    let stats: SystemStats

    private var freeBytes: Int64 { max(0, stats.diskTotalBytes - stats.diskUsedBytes) }
    private var freeFormatted: String { ByteCountFormatter.string(fromByteCount: freeBytes, countStyle: .file) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "internaldrive")
                    .foregroundColor(.blue)
                Text("Macintosh HD")
                    .font(.headline)
                Spacer()
                Text("\(freeFormatted) free")
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundColor(.secondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.15))
                    Capsule()
                        .fill(barColor)
                        .frame(width: max(4, geo.size.width * min(1, max(0, stats.diskUsage))))
                }
            }
            .frame(height: 10)

            HStack {
                Text("\(stats.diskUsedFormatted) used")
                    .font(.caption).foregroundColor(.secondary)
                Spacer()
                Text("\(stats.diskTotalFormatted) total")
                    .font(.caption).foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }

    private var barColor: Color {
        switch stats.diskUsage {
        case ..<0.7: return .blue
        case ..<0.9: return .orange
        default: return .red
        }
    }
}

struct DashboardStatCard: View {
    let icon: String
    let color: Color
    let title: String
    let value: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundColor(color)
                Text(title).font(.caption).foregroundColor(.secondary)
            }
            Text(value)
                .font(.title3).fontWeight(.semibold)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(subtitle)
                .font(.caption2).foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct CategoryCard: View {
    let category: CleanCategory
    let items: [CleanableItem]
    let onToggle: (CleanableItem) -> Void
    let onToggleCategory: () -> Void

    @State private var isExpanded = false
    @State private var itemsToShow = 50

    private let itemsPerPage = 50

    private var totalSize: Int64 {
        items.reduce(0) { $0 + $1.size }
    }

    private var allItemsSelected: Bool {
        items.allSatisfy { $0.isSelected }
    }

    private var displayItems: [CleanableItem] {
        if !isExpanded {
            return Array(items.prefix(3))
        } else {
            return Array(items.prefix(itemsToShow))
        }
    }

    private var hasMoreItems: Bool {
        itemsToShow < items.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header with category checkbox and expand/collapse
            HStack(spacing: 12) {
                // Category-level checkbox
                Button(action: {
                    onToggleCategory()
                }) {
                    Image(systemName: allItemsSelected ? "checkmark.square.fill" : "square")
                        .foregroundColor(allItemsSelected ? .blue : .gray)
                        .font(.title3)
                }
                .buttonStyle(.plain)

                // Expandable header
                Button(action: {
                    withAnimation {
                        isExpanded.toggle()
                        if !isExpanded {
                            itemsToShow = itemsPerPage
                        }
                    }
                }) {
                    HStack {
                        Image(systemName: category.icon)
                            .foregroundColor(.blue)

                        Text(category.rawValue)
                            .font(.headline)

                        Text("(\(items.count) items)")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text(ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file))
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                // Info bar when expanded
                if isExpanded {
                    HStack {
                        Text("Showing \(min(itemsToShow, items.count)) of \(items.count)")
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        Spacer()
                    }
                    .padding(.bottom, 4)
                }

                ForEach(displayItems) { item in
                    HStack {
                        Button(action: {
                            onToggle(item)
                        }) {
                            Image(systemName: item.isSelected ? "checkmark.square.fill" : "square")
                                .foregroundColor(item.isSelected ? .blue : .gray)
                        }
                        .buttonStyle(.plain)

                        Text(item.description)
                            .font(.caption)
                            .lineLimit(1)

                        Spacer()

                        Text(item.sizeFormatted)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                // Action buttons
                if !isExpanded && items.count > 3 {
                    Button(action: {
                        withAnimation {
                            isExpanded = true
                        }
                    }) {
                        Text("+ Show more items")
                            .font(.caption2)
                            .foregroundColor(.blue)
                            .padding(.leading, 24)
                    }
                    .buttonStyle(.plain)
                }

                if isExpanded && hasMoreItems {
                    HStack(spacing: 16) {
                        Button(action: {
                            itemsToShow += itemsPerPage
                        }) {
                            Text("Load \(min(itemsPerPage, items.count - itemsToShow)) more")
                                .font(.caption2)
                                .foregroundColor(.blue)
                                .padding(.leading, 24)
                        }
                        .buttonStyle(.plain)

                        Button(action: {
                            itemsToShow = items.count
                        }) {
                            Text("⚠️ Load all remaining (\(items.count - itemsToShow))")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if isExpanded {
                    Button(action: {
                        withAnimation {
                            isExpanded = false
                            itemsToShow = itemsPerPage
                        }
                    }) {
                        Text("Show less")
                            .font(.caption2)
                            .foregroundColor(.blue)
                            .padding(.leading, 24)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}
