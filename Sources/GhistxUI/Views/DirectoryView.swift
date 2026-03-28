import SwiftUI
import AppKit

struct DirectoryView: View {
    @EnvironmentObject var dbManager: DatabaseManager
    @State private var selectedPath: String? = nil
    @State private var copiedHash: String? = nil

    private var entries: [DirectoryEntry] { dbManager.directoryEntries }

    private var filteredCommands: [Command] {
        dbManager.filteredCommands(query: "", source: .all, cwdFilter: selectedPath)
    }

    var body: some View {
        HSplitView {
            // Left panel: directory list
            leftPanel
                .frame(minWidth: 200, idealWidth: 240, maxWidth: 320)

            // Right panel: commands for selected directory
            rightPanel
                .frame(maxWidth: .infinity)
        }
        .navigationTitle("Directories")
        .navigationSubtitle(entries.isEmpty ? "" : "\(entries.count) directories")
    }

    // MARK: - Left Panel

    private var leftPanel: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Directories")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(entries.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.bar)

            Divider()

            List(selection: $selectedPath) {
                // "All" option
                HStack {
                    Image(systemName: "tray.full")
                        .foregroundStyle(.secondary)
                        .frame(width: 16)
                    Text("All Directories")
                        .font(.body)
                    Spacer()
                    Text("\(dbManager.allCommands.filter({ !$0.isPruned }).count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(.systemGray).opacity(0.2), in: Capsule())
                }
                .tag(Optional<String>.none)
                .padding(.vertical, 2)

                Divider()

                ForEach(entries) { entry in
                    HStack(spacing: 8) {
                        Image(systemName: "folder")
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.abbreviated)
                                .font(.body)
                                .lineLimit(1)
                            Text(entry.path)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                                .help(entry.path)
                        }
                        Spacer()
                        Text("\(entry.count)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(.systemGray).opacity(0.2), in: Capsule())
                    }
                    .tag(Optional(entry.path))
                    .padding(.vertical, 2)
                }
            }
            .listStyle(.sidebar)
        }
    }

    // MARK: - Right Panel

    private var rightPanel: some View {
        VStack(spacing: 0) {
            HStack {
                if let path = selectedPath {
                    Label(abbreviatePath(path), systemImage: "folder.fill")
                        .font(.headline)
                        .help(path)
                } else {
                    Label("All Commands", systemImage: "tray.full")
                        .font(.headline)
                }
                Spacer()
                Text("\(filteredCommands.count) commands")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)

            Divider()

            if filteredCommands.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "folder.badge.questionmark")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("No commands for this directory")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filteredCommands) { command in
                    CommandRowView(command: command, copiedHash: $copiedHash)
                        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                        .onTapGesture {
                            copyToClipboard(command)
                        }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
    }

    private func copyToClipboard(_ command: Command) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(command.cmd, forType: .string)
        withAnimation {
            copiedHash = command.hash
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                if copiedHash == command.hash {
                    copiedHash = nil
                }
            }
        }
    }
}
