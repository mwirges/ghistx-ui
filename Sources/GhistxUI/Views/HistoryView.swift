import SwiftUI
import AppKit

struct HistoryView: View {
    @EnvironmentObject var dbManager: DatabaseManager
    @State private var searchText = ""
    @State private var hideClaude = false
    @State private var copiedHash: String? = nil

    private var commands: [Command] {
        dbManager.filteredCommands(query: searchText, source: hideClaude ? .user : .all, cwdFilter: nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar area
            HStack(spacing: 12) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search commands…", text: $searchText)
                        .textFieldStyle(.plain)
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 8))

                Toggle("Hide Claude", isOn: $hideClaude)
                    .toggleStyle(.checkbox)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)

            Divider()

            if let error = dbManager.errorMessage {
                errorView(error)
            } else if commands.isEmpty {
                emptyView
            } else {
                List(commands) { command in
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
        .navigationTitle("History")
        .navigationSubtitle(subtitleText)
    }

    private var subtitleText: String {
        let total = commands.count
        if total == 0 { return "" }
        return "\(total) command\(total == 1 ? "" : "s")"
    }

    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text(searchText.isEmpty ? "No commands found" : "No results for \"\(searchText)\"")
                .font(.headline)
                .foregroundStyle(.secondary)
            if !searchText.isEmpty {
                Button("Clear Search") { searchText = "" }
                    .buttonStyle(.link)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            Text("Could not load database")
                .font(.headline)
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("Path: \(dbManager.dbPath)")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .monospaced()
            Button("Choose Different File…") {
                let panel = NSOpenPanel()
                panel.canChooseFiles = true
                panel.canChooseDirectories = false
                if panel.runModal() == .OK, let url = panel.url {
                    dbManager.openDatabase(at: url.path)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

// MARK: - CommandRowView

struct CommandRowView: View {
    let command: Command
    @Binding var copiedHash: String?

    private var isCopied: Bool { copiedHash == command.hash }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            // Command text
            Text(command.cmd)
                .font(.system(.body, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 8)

            // Directory badge
            if !command.cwdAbbreviated.isEmpty {
                Text(command.cwdAbbreviated)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(.systemGray).opacity(0.2), in: RoundedRectangle(cornerRadius: 4))
                    .lineLimit(1)
                    .help(command.cwd)
            }

            // Relative time
            Text(relativeTime(from: command.timestamp))
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(minWidth: 55, alignment: .trailing)

            // Source badge
            if command.isClaude {
                Text("claude")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 4))
            }

            // Copy indicator
            if isCopied {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .help(command.cmd)
        .opacity(isCopied ? 0.7 : 1.0)
    }
}
