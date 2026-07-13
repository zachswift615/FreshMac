import SwiftUI
import Core
import Models

struct ApplicationsView: View {
    @StateObject private var viewModel = ApplicationsViewModel()
    @State private var searchText = ""
    @State private var sortBy: SortOption = .name

    enum SortOption: String, CaseIterable {
        case name = "Name"
        case size = "Size"
        case lastUsed = "Last Used"
    }

    var filteredApps: [AppInfo] {
        var apps = viewModel.applications

        if !searchText.isEmpty {
            apps = apps.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }

        switch sortBy {
        case .name:
            apps.sort { $0.name < $1.name }
        case .size:
            apps.sort { $0.totalSize > $1.totalSize }
        case .lastUsed:
            apps.sort { ($0.lastUsed ?? .distantPast) > ($1.lastUsed ?? .distantPast) }
        }

        return apps
    }

    var body: some View {
        VStack(spacing: 20) {
            // Header
            Text("Applications")
                .font(.largeTitle)
                .fontWeight(.bold)
                .padding(.top, 20)

            // Search and Sort
            HStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)

                    TextField("Search applications...", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)

                Picker("Sort by", selection: $sortBy) {
                    ForEach(SortOption.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
            }
            .padding(.horizontal)

            // Apps List
            if viewModel.isScanning {
                ProgressView("Scanning applications...")
            } else if filteredApps.isEmpty {
                Text("No applications found")
                    .foregroundColor(.secondary)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredApps) { app in
                            ApplicationRow(
                                app: app,
                                onUninstall: {
                                    Task {
                                        await viewModel.uninstallApp(app)
                                    }
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
            }

            Spacer()

            // Scan Button
            Button(action: {
                Task {
                    await viewModel.scanApplications()
                }
            }) {
                HStack {
                    if viewModel.isScanning {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text(viewModel.isScanning ? "Scanning..." : "Refresh")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(viewModel.isScanning)
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .task {
            await viewModel.scanApplications()
        }
    }
}

struct ApplicationRow: View {
    let app: AppInfo
    let onUninstall: () -> Void
    @State private var showingConfirmation = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: app.icon)
                .font(.system(size: 32))
                .foregroundColor(.blue)
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(app.name)
                    .font(.headline)

                Text("Version \(app.version)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                if !app.associatedFiles.isEmpty {
                    Text("\(app.associatedFiles.count) associated files")
                        .font(.caption2)
                        .foregroundColor(.orange)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(ByteCountFormatter.string(fromByteCount: app.totalSize, countStyle: .file))
                    .font(.subheadline)
                    .fontWeight(.semibold)

                if let lastUsed = app.lastUsed {
                    Text(lastUsed, style: .relative)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Button(action: {
                showingConfirmation = true
            }) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
            .buttonStyle(.plain)
            .alert("Uninstall \(app.name)?", isPresented: $showingConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Uninstall", role: .destructive) {
                    onUninstall()
                }
            } message: {
                Text("This will remove the application and all its associated files. This action cannot be undone.")
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

@MainActor
class ApplicationsViewModel: ObservableObject {
    @Published var applications: [AppInfo] = []
    @Published var isScanning = false

    private let scanner = AppScanner()
    private let cleaner = FileCleaner()

    func scanApplications() async {
        isScanning = true

        do {
            applications = try await scanner.scanApplications()
        } catch {
            print("Error scanning applications: \(error)")
        }

        isScanning = false
    }

    func uninstallApp(_ app: AppInfo) async {
        do {
            try await cleaner.uninstallApp(app)
            applications.removeAll { $0.id == app.id }
        } catch {
            print("Error uninstalling app: \(error)")
        }
    }
}
