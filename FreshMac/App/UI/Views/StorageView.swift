import SwiftUI
import AppKit
import Core

typealias StorageItem = StorageAnalyzer.StorageItem

// MARK: - View

struct StorageView: View {
    @StateObject private var viewModel = StorageViewModel()

    var body: some View {
        VStack(spacing: 0) {
            header

            controlBar
                .padding(.horizontal)
                .padding(.bottom, 8)

            if viewModel.hasScanned {
                if viewModel.viewMode == .browse {
                    breadcrumbBar
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }

                summaryBar
                    .padding(.horizontal)
                    .padding(.bottom, 6)

                Divider()

                itemList
            } else {
                emptyState
            }

            if let error = viewModel.errorMessage {
                errorBanner(error)
            }

            bottomBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: Header

    private var header: some View {
        Text("Storage Analysis")
            .font(.largeTitle)
            .fontWeight(.bold)
            .padding(.top, 20)
            .padding(.bottom, 12)
    }

    // MARK: Control bar (mode, sort, search)

    private var controlBar: some View {
        HStack(spacing: 12) {
            Picker("", selection: $viewModel.viewMode) {
                Text("Browse").tag(StorageViewModel.ViewMode.browse)
                Text("Largest Files").tag(StorageViewModel.ViewMode.largest)
            }
            .pickerStyle(.segmented)
            .fixedSize()

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Filter this list…", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(6)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)

            Menu {
                Picker("Sort", selection: $viewModel.sortOrder) {
                    Label("Largest first", systemImage: "arrow.down").tag(StorageViewModel.SortOrder.sizeDescending)
                    Label("Smallest first", systemImage: "arrow.up").tag(StorageViewModel.SortOrder.sizeAscending)
                    Label("Name", systemImage: "textformat").tag(StorageViewModel.SortOrder.nameAscending)
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
    }

    // MARK: Breadcrumbs

    private var breadcrumbBar: some View {
        HStack(spacing: 6) {
            Button {
                viewModel.goUp()
            } label: {
                Image(systemName: "chevron.up")
            }
            .buttonStyle(.plain)
            .disabled(viewModel.breadcrumbs.count <= 1)
            .help("Go up one level")

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(Array(viewModel.breadcrumbs.enumerated()), id: \.element.id) { index, crumb in
                            if index > 0 {
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Button {
                                viewModel.navigate(toBreadcrumb: index)
                            } label: {
                                Text(crumb.name)
                                    .fontWeight(index == viewModel.breadcrumbs.count - 1 ? .semibold : .regular)
                                    .foregroundColor(index == viewModel.breadcrumbs.count - 1 ? .primary : .accentColor)
                            }
                            .buttonStyle(.plain)
                            .id(index)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onChange(of: viewModel.breadcrumbs.count) { _ in
                    withAnimation {
                        proxy.scrollTo(viewModel.breadcrumbs.count - 1, anchor: .trailing)
                    }
                }
            }

            if viewModel.isDrilling {
                ProgressView().scaleEffect(0.5).frame(width: 16, height: 16)
            }
        }
    }

    // MARK: Summary

    private var summaryBar: some View {
        HStack {
            Text(viewModel.summaryText)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            if viewModel.viewMode == .browse, let dir = viewModel.currentDirectory {
                Button {
                    viewModel.reveal(dir)
                } label: {
                    Label("Reveal folder", systemImage: "arrow.up.forward.app")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundColor(.accentColor)
            }
        }
    }

    // MARK: Item list

    private var itemList: some View {
        Group {
            if viewModel.isDrilling && viewModel.displayedItems.isEmpty {
                Spacer()
                ProgressView("Scanning…")
                Spacer()
            } else if viewModel.displayedItems.isEmpty {
                Spacer()
                Text(viewModel.searchText.isEmpty ? "This folder is empty." : "No items match your filter.")
                    .foregroundColor(.secondary)
                Spacer()
            } else {
                let maxSize = viewModel.displayedItems.map(\.size).max() ?? 1
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(viewModel.displayedItems) { item in
                            StorageItemRow(
                                item: item,
                                fraction: maxSize > 0 ? Double(item.size) / Double(maxSize) : 0,
                                showFullPath: viewModel.viewMode == .largest,
                                onPrimaryAction: { viewModel.activate(item) },
                                onReveal: { viewModel.reveal(item) },
                                onCopyPath: { viewModel.copyPath(item) },
                                onEnclosingFolder: { viewModel.reveal(item) },
                                onTrash: { viewModel.moveToTrash(item) }
                            )
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
        }
    }

    // MARK: Empty / error / bottom

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "internaldrive")
                .font(.system(size: 54))
                .foregroundColor(.secondary)
            Text("Analyze your Home folder to see what's using space.")
                .foregroundColor(.secondary)
            Spacer()
        }
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.caption)
                .lineLimit(2)
            Spacer()
            Button {
                viewModel.errorMessage = nil
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private var bottomBar: some View {
        Button(action: { viewModel.analyze() }) {
            HStack {
                if viewModel.isAnalyzing {
                    ProgressView().scaleEffect(0.8)
                } else {
                    Image(systemName: "chart.bar.fill")
                }
                Text(viewModel.isAnalyzing ? "Analyzing…" : (viewModel.hasScanned ? "Re-analyze Storage" : "Analyze Storage"))
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isAnalyzing)
        .padding(.horizontal)
        .padding(.vertical, 16)
    }
}

// MARK: - Row

struct StorageItemRow: View {
    let item: StorageItem
    let fraction: Double
    let showFullPath: Bool
    let onPrimaryAction: () -> Void
    let onReveal: () -> Void
    let onCopyPath: () -> Void
    let onEnclosingFolder: () -> Void
    let onTrash: () -> Void

    @State private var hovering = false
    @State private var confirmTrash = false

    private var displayPath: String {
        let home = NSHomeDirectory()
        let full = item.path.deletingLastPathComponent().path
        if full == home { return "~" }
        if full.hasPrefix(home) {
            return "~" + full.dropFirst(home.count)
        }
        return full
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: iconName)
                .font(.system(size: 18))
                .foregroundColor(iconColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(showFullPath ? item.path.path : displayPath)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            if hovering {
                actionButtons
                    .transition(.opacity)
            }

            SizeBar(fraction: fraction)

            Text(item.sizeFormatted)
                .font(.callout.monospacedDigit())
                .foregroundColor(.secondary)
                .frame(width: 72, alignment: .trailing)

            // Single-click affordance: open folders, reveal files.
            Button(action: onPrimaryAction) {
                Image(systemName: item.isDirectory ? "chevron.right" : "arrow.up.forward.app")
                    .font(.caption)
                    .foregroundColor(hovering ? .accentColor : .secondary)
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(item.isDirectory ? "Open folder" : "Reveal in Finder")
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(hovering ? Color.primary.opacity(0.06) : Color.clear)
        .cornerRadius(6)
        .contentShape(Rectangle())
        .onHover { isHovering in withAnimation(.easeInOut(duration: 0.12)) { hovering = isHovering } }
        .onTapGesture(count: 2) { onPrimaryAction() }
        .contextMenu { contextMenu }
        .help(item.isDirectory ? "Double-click to open folder" : "Double-click to reveal in Finder")
        .alert("Move “\(item.name)” to Trash?", isPresented: $confirmTrash) {
            Button("Cancel", role: .cancel) {}
            Button("Move to Trash", role: .destructive) { onTrash() }
        } message: {
            Text(item.isDirectory
                 ? "This folder and everything inside it (\(item.sizeFormatted)) will be moved to the Trash. You can restore it from there."
                 : "This file (\(item.sizeFormatted)) will be moved to the Trash. You can restore it from there.")
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 6) {
            iconButton("arrow.up.forward.app", help: "Reveal in Finder", action: onReveal)
            iconButton("trash", help: "Move to Trash", color: .red) { confirmTrash = true }
        }
    }

    private func iconButton(_ name: String, help: String, color: Color = .accentColor, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .foregroundColor(color)
                .frame(width: 22, height: 22)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(5)
        }
        .buttonStyle(.plain)
        .help(help)
    }

    @ViewBuilder
    private var contextMenu: some View {
        if item.isDirectory {
            Button { onPrimaryAction() } label: { Label("Open Folder", systemImage: "folder") }
        }
        Button { onReveal() } label: { Label("Reveal in Finder", systemImage: "arrow.up.forward.app") }
        Button { onEnclosingFolder() } label: { Label("Show Enclosing Folder", systemImage: "folder.badge.questionmark") }
        Divider()
        Button { onCopyPath() } label: { Label("Copy Path", systemImage: "doc.on.doc") }
        Divider()
        Button(role: .destructive) { confirmTrash = true } label: { Label("Move to Trash", systemImage: "trash") }
    }

    private var iconName: String {
        if item.isDirectory { return "folder.fill" }
        switch item.path.pathExtension.lowercased() {
        case "mov", "mp4", "m4v", "avi", "mkv": return "film.fill"
        case "mp3", "wav", "aiff", "flac", "m4a", "aac": return "music.note"
        case "jpg", "jpeg", "png", "gif", "heic", "tiff", "bmp", "webp": return "photo.fill"
        case "zip", "tar", "gz", "zst", "dmg", "pkg", "7z", "rar": return "archivebox.fill"
        case "pdf": return "doc.richtext.fill"
        case "app": return "app.fill"
        default: return "doc.fill"
        }
    }

    private var iconColor: Color {
        if item.isDirectory { return .blue }
        switch item.path.pathExtension.lowercased() {
        case "mov", "mp4", "m4v", "avi", "mkv": return .purple
        case "mp3", "wav", "aiff", "flac", "m4a", "aac": return .pink
        case "jpg", "jpeg", "png", "gif", "heic", "tiff", "bmp", "webp": return .green
        case "zip", "tar", "gz", "zst", "dmg", "pkg", "7z", "rar": return .orange
        default: return .gray
        }
    }
}

// MARK: - Size bar

struct SizeBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.15))
                Capsule()
                    .fill(barColor)
                    .frame(width: max(3, geo.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(width: 90, height: 6)
    }

    private var barColor: Color {
        switch fraction {
        case ..<0.15: return .green
        case ..<0.4: return .blue
        case ..<0.7: return .orange
        default: return .red
        }
    }
}

// MARK: - View Model

@MainActor
final class StorageViewModel: ObservableObject {
    @Published var breadcrumbs: [StorageItem] = []
    @Published var currentItems: [StorageItem] = []
    @Published var largestFiles: [StorageItem] = []

    @Published var isAnalyzing = false
    @Published var isDrilling = false
    @Published var hasScanned = false
    @Published var errorMessage: String?

    @Published var viewMode: ViewMode = .browse
    @Published var sortOrder: SortOrder = .sizeDescending
    @Published var searchText = ""

    enum ViewMode: Hashable { case browse, largest }
    enum SortOrder: Hashable { case sizeDescending, sizeAscending, nameAscending }

    private let analyzer = StorageAnalyzer()
    private var scanTask: Task<Void, Never>?

    var currentDirectory: StorageItem? { breadcrumbs.last }

    private var baseItems: [StorageItem] {
        viewMode == .browse ? currentItems : largestFiles
    }

    var displayedItems: [StorageItem] {
        let filtered = searchText.isEmpty
            ? baseItems
            : baseItems.filter { $0.name.localizedCaseInsensitiveContains(searchText) }

        switch sortOrder {
        case .sizeDescending: return filtered.sorted { $0.size > $1.size }
        case .sizeAscending:  return filtered.sorted { $0.size < $1.size }
        case .nameAscending:  return filtered.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }

    var summaryText: String {
        let items = displayedItems
        let total = items.reduce(Int64(0)) { $0 + $1.size }
        let totalStr = ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
        if viewMode == .largest {
            return "\(items.count) largest files • \(totalStr)"
        }
        return "\(items.count) items • \(totalStr)"
    }

    // MARK: Scanning

    func analyze() {
        scanTask?.cancel()
        isAnalyzing = true
        errorMessage = nil
        searchText = ""

        let analyzer = self.analyzer
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let rootItem = StorageItem(path: home, name: "Home", size: 0, isDirectory: true)
        breadcrumbs = [rootItem]

        scanTask = Task {
            do {
                async let childrenTask = Task.detached(priority: .userInitiated) {
                    try await analyzer.scanChildren(of: home)
                }.value
                async let largestTask = Task.detached(priority: .userInitiated) {
                    try await analyzer.findLargestFiles(at: home, limit: 30)
                }.value

                let children = try await childrenTask
                let largest = try await largestTask

                if Task.isCancelled { return }
                self.currentItems = children
                self.largestFiles = largest
                self.hasScanned = true
            } catch is CancellationError {
                // superseded — ignore
            } catch {
                self.errorMessage = "Couldn't analyze storage: \(error.localizedDescription)"
            }
            self.isAnalyzing = false
        }
    }

    func activate(_ item: StorageItem) {
        if item.isDirectory {
            drill(into: item)
        } else {
            reveal(item)
        }
    }

    func drill(into folder: StorageItem) {
        guard folder.isDirectory else { return }
        breadcrumbs.append(folder)
        loadCurrentDirectory()
    }

    func goUp() {
        guard breadcrumbs.count > 1 else { return }
        breadcrumbs.removeLast()
        loadCurrentDirectory()
    }

    func navigate(toBreadcrumb index: Int) {
        guard index >= 0, index < breadcrumbs.count else { return }
        guard index != breadcrumbs.count - 1 else { return }
        breadcrumbs = Array(breadcrumbs.prefix(index + 1))
        loadCurrentDirectory()
    }

    private func loadCurrentDirectory() {
        guard let dir = breadcrumbs.last else { return }
        scanTask?.cancel()
        isDrilling = true
        errorMessage = nil
        searchText = ""
        currentItems = []

        let analyzer = self.analyzer
        let url = dir.path

        scanTask = Task {
            do {
                let items = try await Task.detached(priority: .userInitiated) {
                    try await analyzer.scanChildren(of: url)
                }.value
                if Task.isCancelled { return }
                self.currentItems = items
            } catch is CancellationError {
                // superseded — ignore
            } catch {
                self.errorMessage = "Couldn't open “\(dir.name)”: \(error.localizedDescription)"
            }
            self.isDrilling = false
        }
    }

    // MARK: File actions (all safe — never asks Finder to "open" a file)

    /// Selects the item in Finder. Uses `activateFileViewerSelecting`, which
    /// only highlights the file — it never tries to open it, so it can't trigger
    /// "Finder can't open file" dialogs.
    func reveal(_ item: StorageItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.path])
    }

    func copyPath(_ item: StorageItem) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(item.path.path, forType: .string)
    }

    /// Moves the item to the Trash (recoverable), not a hard delete.
    func moveToTrash(_ item: StorageItem) {
        do {
            try FileManager.default.trashItem(at: item.path, resultingItemURL: nil)
            currentItems.removeAll { $0.id == item.id }
            largestFiles.removeAll { $0.id == item.id }
        } catch {
            errorMessage = "Couldn't move “\(item.name)” to Trash: \(error.localizedDescription)"
        }
    }

}
