import SwiftUI
import AppKit
import Core

struct CleanupView: View {
    @ObservedObject var viewModel: CleanupViewModel

    var body: some View {
        VStack(spacing: 0) {
            header

            controlBar
                .padding(.horizontal)
                .padding(.bottom, 8)

            content

            if let error = viewModel.errorMessage {
                errorBanner(error)
            }

            bottomBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
        .task {
            // Auto-scan the first time the tab is opened.
            if !viewModel.hasScanned && !viewModel.isScanning {
                viewModel.scan()
            }
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 4) {
            Text("Cleanup")
                .font(.largeTitle)
                .fontWeight(.bold)
            Text("Free up space by removing files your tools can regenerate")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.top, 20)
        .padding(.bottom, 12)
    }

    private var controlBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                TextField("Filter by project, type, or path…", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                if !viewModel.searchText.isEmpty {
                    Button { viewModel.searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(6)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if !viewModel.hasScanned && !viewModel.isScanning {
            scanPrompt
        } else {
            VStack(spacing: 0) {
                summaryHeader
                    .padding(.horizontal)
                    .padding(.bottom, 8)

                Divider()

                if viewModel.displayedItems.isEmpty {
                    Spacer()
                    if viewModel.isScanning {
                        VStack(spacing: 8) {
                            ProgressView()
                            Text("Scanning for caches, logs, and build artifacts…")
                                .font(.caption).foregroundColor(.secondary)
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 40)).foregroundColor(.green)
                            Text("Nothing to reclaim right now.")
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 2, pinnedViews: [.sectionHeaders]) {
                            ForEach(viewModel.groupedItems, id: \.category) { group in
                                Section {
                                    ForEach(group.items) { item in
                                        ReclaimItemRow(
                                            item: item,
                                            isSelected: viewModel.selected.contains(item.id),
                                            onToggle: { viewModel.toggle(item.id) },
                                            onReveal: { viewModel.reveal(item.path) }
                                        )
                                    }
                                } header: {
                                    CategoryHeader(
                                        category: group.category,
                                        count: group.items.count,
                                        sizeText: viewModel.categoryTotalFormatted(group.category),
                                        allSelected: viewModel.isCategoryFullySelected(group.category),
                                        onToggle: { viewModel.toggleCategory(group.category) }
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }

    private var scanPrompt: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "sparkles")
                .font(.system(size: 54))
                .foregroundColor(.blue)
            Text("Reclaim space from build artifacts")
                .font(.headline)
            Text("Finds regenerable folders — node_modules, Rust/Swift/Xcode build\noutput, Python caches, and more — that your tools rebuild on demand.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var summaryHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("Reclaim up to \(viewModel.totalFormatted)")
                        .font(.title3.bold())
                    if viewModel.isScanning {
                        ProgressView().scaleEffect(0.5).frame(width: 14, height: 14)
                    }
                }
                Text("\(viewModel.items.count) items across caches, logs & build files — grouped by source")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button { viewModel.toggleSelectAll() } label: {
                Text(viewModel.allSelected ? "Deselect all" : "Select all").font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundColor(.accentColor)
        }
        .padding(.top, 4)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange)
            Text(message).font(.caption).lineLimit(2)
            Spacer()
            Button { viewModel.errorMessage = nil } label: { Image(systemName: "xmark") }
                .buttonStyle(.plain)
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
        .padding(.horizontal)
        .padding(.top, 8)
    }

    // MARK: Bottom bar

    @ViewBuilder
    private var bottomBar: some View {
        if !viewModel.hasScanned && !viewModel.isScanning {
            Button(action: { viewModel.scan() }) {
                HStack {
                    Image(systemName: "sparkles")
                    Text("Scan for Reclaimable Space")
                }
                .frame(maxWidth: .infinity).padding()
                .background(Color.blue).foregroundColor(.white).cornerRadius(10)
            }
            .buttonStyle(.plain)
            .padding(.horizontal).padding(.vertical, 16)
        } else {
            HStack(spacing: 12) {
                Button(action: { viewModel.scan() }) {
                    HStack {
                        if viewModel.isScanning {
                            ProgressView().scaleEffect(0.7)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text(viewModel.isScanning ? "Scanning…" : "Re-scan")
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .background(Color(NSColor.controlBackgroundColor)).cornerRadius(10)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isScanning)

                Button(action: { viewModel.confirmTrash = true }) {
                    HStack {
                        Image(systemName: "trash")
                        Text(viewModel.selectedCount == 0
                             ? "Select items to clean"
                             : "Move \(viewModel.selectedCount) to Trash · \(viewModel.selectedSizeFormatted)")
                    }
                    .frame(maxWidth: .infinity).padding()
                    .background(viewModel.selectedCount == 0 ? Color.gray : Color.red)
                    .foregroundColor(.white).cornerRadius(10)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.selectedCount == 0 || viewModel.isTrashing)
            }
            .padding(.horizontal).padding(.vertical, 16)
            .alert("Clean \(viewModel.selectedCount) items?", isPresented: $viewModel.confirmTrash) {
                Button("Cancel", role: .cancel) {}
                Button(viewModel.selectionIncludesTrash ? "Clean" : "Move to Trash", role: .destructive) {
                    viewModel.trashSelected()
                }
            } message: {
                if viewModel.selectionIncludesTrash {
                    Text("This frees \(viewModel.selectedSizeFormatted). Caches, logs, and build files are moved to the Trash (recoverable) — but emptying the Trash is permanent and cannot be undone.")
                } else {
                    Text("This frees \(viewModel.selectedSizeFormatted). These are caches, logs, and build files your apps and tools regenerate automatically. You can restore them from the Trash.")
                }
            }
        }
    }
}

// MARK: - Category header

struct CategoryHeader: View {
    let category: CleanupCategory
    let count: Int
    let sizeText: String
    let allSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: allSelected ? "checkmark.square.fill" : "square")
                    .foregroundColor(allSelected ? .accentColor : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            Image(systemName: category.icon)
                .foregroundColor(category.isPermanent ? .red : .accentColor)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(category.displayName).font(.subheadline).fontWeight(.semibold)
                    Text("(\(count))").font(.caption).foregroundColor(.secondary)
                }
                Text(category.blurb).font(.caption2).foregroundColor(.secondary)
            }

            Spacer()

            Text(sizeText)
                .font(.callout.monospacedDigit())
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 8)
        .background(.regularMaterial)
    }
}

// MARK: - Row

struct ReclaimItemRow: View {
    let item: ReclaimableItem
    let isSelected: Bool
    let onToggle: () -> Void
    let onReveal: () -> Void

    @State private var hovering = false

    private var displayPath: String {
        let home = NSHomeDirectory()
        let full = item.path.path
        return full.hasPrefix(home) ? "~" + full.dropFirst(home.count) : full
    }

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            Image(systemName: item.type.icon)
                .font(.system(size: 16))
                .foregroundColor(.orange)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.projectName).fontWeight(.medium).lineLimit(1)
                    Text(item.type.displayName)
                        .font(.caption2)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(Color.orange.opacity(0.15))
                        .foregroundColor(.orange)
                        .cornerRadius(4)
                }
                Text(displayPath)
                    .font(.caption2).foregroundColor(.secondary)
                    .lineLimit(1).truncationMode(.middle)
                Text(item.type.regenerateHint)
                    .font(.caption2).foregroundColor(.secondary.opacity(0.8))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if hovering {
                Button(action: onReveal) {
                    Image(systemName: "arrow.up.forward.app")
                        .foregroundColor(.accentColor)
                        .frame(width: 22, height: 22)
                        .background(Color(NSColor.controlBackgroundColor))
                        .cornerRadius(5)
                }
                .buttonStyle(.plain)
                .help("Reveal in Finder")
            }

            Text(item.sizeFormatted)
                .font(.callout.monospacedDigit())
                .foregroundColor(.secondary)
                .frame(width: 72, alignment: .trailing)
        }
        .padding(.vertical, 6).padding(.horizontal, 8)
        .background(hovering ? Color.primary.opacity(0.06) : Color.clear)
        .cornerRadius(6)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .onTapGesture { onToggle() }
    }
}

// MARK: - View Model

@MainActor
final class CleanupViewModel: ObservableObject {
    @Published var items: [ReclaimableItem] = []
    @Published var selected: Set<UUID> = []
    @Published var isScanning = false
    @Published var hasScanned = false
    @Published var isTrashing = false
    @Published var confirmTrash = false
    @Published var searchText = ""
    @Published var errorMessage: String?

    private let scanner = ReclaimableScanner()
    private var scanTask: Task<Void, Never>?

    var displayedItems: [ReclaimableItem] {
        let filtered = searchText.isEmpty
            ? items
            : items.filter {
                $0.projectName.localizedCaseInsensitiveContains(searchText)
                || $0.path.path.localizedCaseInsensitiveContains(searchText)
                || $0.type.displayName.localizedCaseInsensitiveContains(searchText)
            }
        return filtered.sorted { $0.size > $1.size }
    }

    /// Displayed items grouped into ordered category sections.
    var groupedItems: [(category: CleanupCategory, items: [ReclaimableItem])] {
        Dictionary(grouping: displayedItems, by: \.category)
            .map { (category: $0.key, items: $0.value.sorted { $0.size > $1.size }) }
            .sorted { $0.category.order < $1.category.order }
    }

    var total: Int64 { items.reduce(0) { $0 + $1.size } }
    var totalFormatted: String { ByteCountFormatter.string(fromByteCount: total, countStyle: .file) }

    var selectedCount: Int { selected.count }
    var selectedSize: Int64 { items.filter { selected.contains($0.id) }.reduce(0) { $0 + $1.size } }
    var selectedSizeFormatted: String { ByteCountFormatter.string(fromByteCount: selectedSize, countStyle: .file) }
    var allSelected: Bool { !items.isEmpty && selected.count == items.count }

    var selectionIncludesTrash: Bool {
        items.contains { selected.contains($0.id) && $0.category == .trash }
    }

    func categoryTotal(_ category: CleanupCategory) -> Int64 {
        items.filter { $0.category == category }.reduce(0) { $0 + $1.size }
    }
    func categoryTotalFormatted(_ category: CleanupCategory) -> String {
        ByteCountFormatter.string(fromByteCount: categoryTotal(category), countStyle: .file)
    }
    func isCategoryFullySelected(_ category: CleanupCategory) -> Bool {
        let ids = items.filter { $0.category == category }.map(\.id)
        return !ids.isEmpty && ids.allSatisfy { selected.contains($0) }
    }
    func toggleCategory(_ category: CleanupCategory) {
        let ids = items.filter { $0.category == category }.map(\.id)
        if isCategoryFullySelected(category) {
            ids.forEach { selected.remove($0) }
        } else {
            ids.forEach { selected.insert($0) }
        }
    }

    func scan() {
        scanTask?.cancel()
        items = []
        selected = []
        errorMessage = nil
        isScanning = true
        hasScanned = false

        let home = URL(fileURLWithPath: NSHomeDirectory())
        let stream = scanner.scanAllStream(home: home)

        scanTask = Task {
            do {
                for try await item in stream {
                    items.append(item)
                    // Recoverable categories are selected by default; Trash is not
                    // (emptying it is permanent, so it's opt-in).
                    if !item.category.isPermanent { selected.insert(item.id) }
                }
            } catch is CancellationError {
                // superseded — ignore
            } catch {
                errorMessage = "Couldn't scan for reclaimable space: \(error.localizedDescription)"
            }
            isScanning = false
            hasScanned = true
        }
    }

    func toggle(_ id: UUID) {
        if selected.contains(id) { selected.remove(id) } else { selected.insert(id) }
    }

    func toggleSelectAll() {
        if allSelected { selected.removeAll() } else { selected = Set(items.map(\.id)) }
    }

    func reveal(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func trashSelected() {
        let toClean = items.filter { selected.contains($0.id) }
        guard !toClean.isEmpty else { return }
        isTrashing = true

        var failures: [String] = []
        for item in toClean {
            do {
                if item.category == .trash {
                    try emptyTrash(at: item.path)   // permanent
                } else {
                    try FileManager.default.trashItem(at: item.path, resultingItemURL: nil)
                }
                items.removeAll { $0.id == item.id }
                selected.remove(item.id)
            } catch {
                failures.append(item.projectName)
            }
        }
        if !failures.isEmpty {
            errorMessage = "Couldn't clean \(failures.count) item(s): \(failures.prefix(3).joined(separator: ", "))"
        }
        isTrashing = false
    }

    /// Permanently removes the contents of the Trash folder.
    private func emptyTrash(at url: URL) throws {
        let contents = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
        for entry in contents {
            try FileManager.default.removeItem(at: entry)
        }
    }
}
