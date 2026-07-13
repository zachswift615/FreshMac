import Foundation
import SwiftUI
import Core
import Models

@MainActor
class DashboardViewModel: ObservableObject {
    @Published var scanResult: ScanResult?
    @Published var isScanning = false
    @Published var isCleaning = false
    @Published var error: Error?

    @Published var systemInfo: SystemInfo?
    @Published var stats: SystemStats?

    private let scanner = SystemScanner()
    private let cleaner = FileCleaner()
    private let monitor = PerformanceMonitor()

    func loadSystemOverview() {
        systemInfo = SystemInfoProvider.current()
        stats = monitor.getSystemStats()
    }

    func startScan() async {
        isScanning = true
        error = nil

        do {
            scanResult = try await scanner.scanSystem()
        } catch {
            self.error = error
        }

        isScanning = false
    }

    func cleanSelected() async {
        guard let result = scanResult else { return }

        isCleaning = true
        error = nil

        do {
            let selectedItems = result.items.filter { $0.isSelected }
            let cleaned = try await cleaner.clean(selectedItems)
            print("Cleaned \(ByteCountFormatter.string(fromByteCount: cleaned, countStyle: .file))")

            // Rescan after cleaning
            await startScan()
        } catch {
            self.error = error
        }

        isCleaning = false
    }

    func toggleItem(_ item: CleanableItem) {
        guard var result = scanResult else { return }

        if let index = result.items.firstIndex(where: { $0.id == item.id }) {
            var updatedItem = result.items[index]
            updatedItem.isSelected.toggle()

            var items = result.items
            items[index] = updatedItem

            scanResult = ScanResult(items: items, scanDate: result.scanDate)
        }
    }

    func toggleCategory(_ category: CleanCategory) {
        guard let result = scanResult else { return }

        // Get all items in this category
        let categoryItems = result.items.filter { $0.category == category }
        guard !categoryItems.isEmpty else { return }

        // Check if all items are selected
        let allSelected = categoryItems.allSatisfy { $0.isSelected }

        // Toggle all items in the category
        var items = result.items
        for i in items.indices {
            if items[i].category == category {
                items[i].isSelected = !allSelected
            }
        }

        scanResult = ScanResult(items: items, scanDate: result.scanDate)
    }
}
