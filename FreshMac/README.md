# FreshMac

A native macOS application that cleans junk files, manages applications, scans for malware, and optimizes system performance.

## Features

### 🧹 Smart Scan Dashboard
- One-click system scan for junk files, security threats, and performance issues
- Visual progress indicator and summary report
- Safe cleanup with user confirmation

### 🗑️ System Cleaning
- Remove system and application caches
- Clean log files
- Delete broken downloads
- Empty trash
- Remove unused language localization files
- Clean iOS backups

### 📱 Application Manager
- List all installed applications
- Complete uninstall (app + leftovers)
- Sort by name, size, or last used
- Search functionality

### 🔒 Malware Scanner
- Signature-based malware detection
- Launch agent/daemon scanning
- Browser extension checker
- Quarantine suspicious files

### ⚡ Performance Monitor
- Real-time CPU, memory, and disk usage
- Top processes by resource consumption
- Launch agents management
- System optimization suggestions

### 💾 Storage Analyzer
- Visual disk usage map
- Find largest files and folders
- Duplicate file detection
- Storage breakdown by category

## Requirements

- macOS 13.0+ (Ventura or later)
- Apple Silicon or Intel Mac
- Admin password for privileged operations

## Project Structure

```
FreshMac/
├── App/                      # Main application
│   ├── UI/                   # SwiftUI views
│   │   ├── Views/
│   │   │   ├── DashboardView.swift
│   │   │   ├── ApplicationsView.swift
│   │   │   ├── StorageView.swift
│   │   │   └── PerformanceView.swift
│   │   └── Components/
│   ├── ViewModels/           # View models
│   └── FreshMacApp.swift
├── Core/                     # Business logic
│   ├── Scanner/
│   │   ├── SystemScanner.swift
│   │   ├── AppScanner.swift
│   │   └── StorageAnalyzer.swift
│   ├── Cleaner/
│   │   └── FileCleaner.swift
│   ├── Security/
│   │   └── MalwareScanner.swift
│   └── Performance/
│       └── PerformanceMonitor.swift
├── Models/                   # Data models
│   ├── CleanableItem.swift
│   ├── ScanResult.swift
│   ├── AppInfo.swift
│   └── SystemStats.swift
├── Helper/                   # Privileged helper tool
│   ├── HelperTool.swift
│   ├── Info.plist
│   └── launchd.plist
└── Resources/                # Assets, databases
```

## Building the Project

### Using Swift Package Manager

```bash
cd FreshMac
swift build
```

### Using Xcode

1. Open the project folder in Xcode
2. Select the target device (Mac)
3. Build and run (⌘R)

## Security & Permissions

The app uses a **helper tool architecture** for privileged operations:

- **Main app**: Runs without admin privileges
- **Helper tool**: Separate component with elevated permissions (installed via SMJobBless)
- **User approval**: Required for all deletions
- **Code signing**: Required for helper tool installation

### Required Permissions

- Full Disk Access (for scanning system directories)
- Accessibility (for process monitoring)

## Code Signing

The helper tool requires proper code signing:

1. Configure your development team in Xcode
2. Update bundle identifiers:
   - Main app: `com.freshmac`
   - Helper: `com.freshmac.helper`
3. Update `SMAuthorizedClients` in Helper's Info.plist with your signing certificate

## Safety Features

- **Read-only scanning**: Scans never modify files
- **User confirmation**: All deletions require explicit approval
- **SIP protection**: Respects System Integrity Protection
- **Backup recommendation**: Users should backup before bulk deletions
- **Selective cleanup**: Users can deselect items before cleaning

## Key Technologies

- **Swift 5.9+**
- **SwiftUI** for native macOS UI
- **FileManager** for safe file operations
- **IOKit** for hardware monitoring
- **SMJobBless** for privileged operations
- **Foundation** for system integration

## Usage

### Dashboard
1. Click "Scan" to analyze your system
2. Review found items by category
3. Deselect any items you want to keep
4. Click "Clean" to remove selected items

### Applications
1. View all installed apps
2. Search or sort by name/size/last used
3. Click trash icon to uninstall completely

### Storage
1. Click "Analyze Storage" to scan
2. View storage breakdown by folder
3. See largest files
4. Identify duplicate files

### Performance
1. Monitor real-time CPU/memory/disk usage
2. View top processes
3. Manage launch agents
4. Optimize background processes

## Known Limitations

- Requires macOS 13.0+ (uses modern SwiftUI APIs)
- Helper tool installation requires admin password
- Some system directories require Full Disk Access
- Cannot clean files protected by System Integrity Protection (SIP)

## Future Enhancements

- [ ] Cloud storage integration (iCloud, Dropbox, etc.)
- [ ] Scheduled automatic cleaning
- [ ] Enhanced malware database (online updates)
- [ ] Smart suggestions based on usage patterns
- [ ] Menu bar widget for quick stats
- [ ] Privacy cleaning (browser history, cookies)
- [ ] Network monitoring
- [ ] Battery optimization

## License

This is a clone/educational project inspired by CleanMyMac X by MacPaw.

## Disclaimer

**Use at your own risk.** Always backup important data before using system cleaning tools. This software is provided "as is" without warranty of any kind.
