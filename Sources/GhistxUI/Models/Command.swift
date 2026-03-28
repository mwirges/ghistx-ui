import Foundation
import SwiftUI

// MARK: - Data Models

struct Command: Identifiable {
    let id: String       // hash
    let hash: String
    let timestamp: Date
    let cmd: String
    let cwd: String
    let source: String   // "claude" or ""
    let isPruned: Bool

    var isClaude: Bool { source == "claude" }

    /// Last 2 path components of cwd for display
    var cwdAbbreviated: String {
        abbreviatePath(cwd)
    }
}

struct DirectoryEntry: Identifiable {
    let id: String  // path
    let path: String
    let count: Int

    var abbreviated: String { abbreviatePath(path) }
}

struct Freq: Identifiable {
    let id: String  // label
    let label: String
    let count: Int
}

struct Stats {
    var totalCommands: Int = 0
    var uniqueCommands: Int = 0
    var firstSeen: Date?
    var lastSeen: Date?
    var avgPerDay: Double = 0
    var topCommands: [Freq] = []
    var topPrograms: [Freq] = []
    var topCategories: [Freq] = []
    var topDirs: [Freq] = []
    var hourlyDist: [Int] = Array(repeating: 0, count: 24)
    var dailyDist: [String: Int] = [:]
}

enum SourceFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case user = "User"
    case claude = "Claude"

    var id: String { rawValue }
}

// MARK: - Helpers

func decodeBase64(_ encoded: String) -> String {
    var base64 = encoded
    // Pad to multiple of 4
    let remainder = base64.count % 4
    if remainder != 0 {
        base64 += String(repeating: "=", count: 4 - remainder)
    }
    guard let data = Data(base64Encoded: base64) else { return "" }
    return String(data: data, encoding: .utf8) ?? ""
}

func abbreviatePath(_ path: String) -> String {
    guard !path.isEmpty else { return "" }
    // Normalize home directory
    let homeDir = FileManager.default.homeDirectoryForCurrentUser.path
    var p = path
    if p.hasPrefix(homeDir) {
        p = "~" + p.dropFirst(homeDir.count)
    }
    let components = p.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
    if components.isEmpty { return p }
    if components.count == 1 { return components[0] }
    // Keep last 2 components
    let last2 = components.suffix(2)
    return last2.joined(separator: "/")
}

/// Returns the program name (basename of first token, with sudo awareness)
func programName(from cmd: String) -> String {
    let tokens = cmd.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
    guard !tokens.isEmpty else { return "" }
    var token = tokens[0]
    if token == "sudo", tokens.count > 1 {
        token = tokens[1]
    }
    // Take basename
    return URL(fileURLWithPath: token).lastPathComponent
}

private let vcs: Set<String>        = ["git","gh","svn","hg"]
private let containers: Set<String> = ["docker","kubectl","k9s","helm","podman","kind","minikube"]
private let build: Set<String>      = ["make","cargo","go","npm","yarn","pnpm","gradle","mvn","pip","pip3","python","python3","node"]
private let cloud: Set<String>      = ["aws","gcloud","az","terraform","pulumi","fly","heroku","ansible"]
private let system: Set<String>     = ["sudo","systemctl","kill","ps","df","du","chmod"]
private let network: Set<String>    = ["ssh","scp","rsync","curl","wget","ping","nmap","netstat","nc"]
private let editor: Set<String>     = ["vim","nvim","vi","nano","emacs","code","subl","hx"]
private let shell: Set<String>      = ["ls","cd","pwd","echo","cat","grep","awk","sed","find","sort","cp","mv","rm","mkdir"]

func category(for cmd: String) -> String {
    let prog = programName(from: cmd)
    if vcs.contains(prog)        { return "vcs" }
    if containers.contains(prog) { return "containers" }
    if build.contains(prog)      { return "build" }
    if cloud.contains(prog)      { return "cloud" }
    if system.contains(prog)     { return "system" }
    if network.contains(prog)    { return "network" }
    if editor.contains(prog)     { return "editor" }
    if shell.contains(prog)      { return "shell" }
    return "other"
}

func relativeTime(from date: Date) -> String {
    let now = Date()
    let diff = now.timeIntervalSince(date)
    if diff < 60 { return "just now" }
    if diff < 3600 { return "\(Int(diff / 60))m ago" }
    if diff < 86400 { return "\(Int(diff / 3600))h ago" }
    if diff < 7 * 86400 { return "\(Int(diff / 86400))d ago" }
    let formatter = DateFormatter()
    formatter.dateFormat = "MMM d"
    return formatter.string(from: date)
}
