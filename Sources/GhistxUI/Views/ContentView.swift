import SwiftUI
import AppKit

enum SidebarItem: String, CaseIterable, Identifiable {
    case history    = "History"
    case directories = "Directories"
    case analytics  = "Analytics"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .history:     return "clock"
        case .directories: return "folder"
        case .analytics:   return "chart.bar"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var dbManager: DatabaseManager
    @State private var selectedItem: SidebarItem? = .history

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: $selectedItem) { item in
                Label(item.rawValue, systemImage: item.icon)
                    .tag(item)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 160, ideal: 180)
        } detail: {
            Group {
                switch selectedItem {
                case .history, .none:
                    HistoryView()
                case .directories:
                    DirectoryView()
                case .analytics:
                    AnalyticsView()
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .automatic) {
                    dbPathLabel
                    Spacer()
                    Button(action: { dbManager.loadCommands() }) {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .help("Refresh database")
                    .disabled(dbManager.isLoading)

                    Button(action: openFile) {
                        Label("Open...", systemImage: "folder.badge.plus")
                    }
                    .help("Open a different database file")
                }
            }
        }
        .overlay {
            if dbManager.isLoading {
                ProgressView("Loading…")
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private var dbPathLabel: some View {
        HStack(spacing: 4) {
            Image(systemName: "cylinder")
                .foregroundStyle(.secondary)
                .imageScale(.small)
            Text(URL(fileURLWithPath: dbManager.dbPath).lastPathComponent)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func openFile() {
        let panel = NSOpenPanel()
        panel.title = "Select ghistx database"
        panel.allowedContentTypes = []
        panel.allowsOtherFileTypes = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.prompt = "Open"
        if panel.runModal() == .OK, let url = panel.url {
            dbManager.openDatabase(at: url.path)
        }
    }
}
