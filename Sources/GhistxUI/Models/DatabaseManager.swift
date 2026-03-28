import Foundation
import SQLite3
import Combine

final class DatabaseManager: ObservableObject {
    @Published var allCommands: [Command] = []
    @Published var isLoading = false
    @Published var dbPath: String
    @Published var errorMessage: String?

    private var _stats: Stats?
    private var _directoryEntries: [DirectoryEntry]?

    var stats: Stats {
        if let cached = _stats { return cached }
        let s = computeStats()
        _stats = s
        return s
    }

    var directoryEntries: [DirectoryEntry] {
        if let cached = _directoryEntries { return cached }
        let entries = computeDirectoryEntries()
        _directoryEntries = entries
        return entries
    }

    init() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        dbPath = home + "/.histx.db"
        loadCommands()
    }

    func openDatabase(at path: String) {
        dbPath = path
        loadCommands()
    }

    func loadCommands() {
        isLoading = true
        errorMessage = nil
        _stats = nil
        _directoryEntries = nil

        let path = dbPath
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let result = Self.fetchCommands(from: path)
            DispatchQueue.main.async {
                switch result {
                case .success(let commands):
                    self.allCommands = commands
                    self.errorMessage = nil
                case .failure(let err):
                    self.allCommands = []
                    self.errorMessage = err.localizedDescription
                }
                self._stats = nil
                self._directoryEntries = nil
                self.isLoading = false
            }
        }
    }

    func filteredCommands(query: String, source: SourceFilter, cwdFilter: String?) -> [Command] {
        let active = allCommands.filter { !$0.isPruned }

        let byCwd: [Command]
        if let cwd = cwdFilter {
            byCwd = active.filter { $0.cwd == cwd }
        } else {
            byCwd = active
        }

        let bySource: [Command]
        switch source {
        case .all:    bySource = byCwd
        case .user:   bySource = byCwd.filter { !$0.isClaude }
        case .claude: bySource = byCwd.filter {  $0.isClaude }
        }

        if query.isEmpty { return bySource }
        let lower = query.lowercased()
        return bySource.filter { $0.cmd.lowercased().contains(lower) }
    }

    // MARK: - Private

    private static func fetchCommands(from path: String) -> Result<[Command], Error> {
        guard FileManager.default.fileExists(atPath: path) else {
            return .failure(DBError.fileNotFound(path))
        }

        var db: OpaquePointer?
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            let msg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
            sqlite3_close(db)
            return .failure(DBError.openFailed(msg))
        }
        defer { sqlite3_close(db) }

        let sql = """
            SELECT cr.hash, cr.ts, cr.cmd, cr.cwd,
                   COALESCE(m.value,'') as source,
                   CASE WHEN a.type = 1 THEN 1 ELSE 0 END as pruned
            FROM cmdraw cr
            LEFT JOIN cmdmeta m ON cr.hash = m.hash AND m.key = 'source'
            LEFT JOIN cmdan a ON cr.hash = a.hash
            ORDER BY cr.ts DESC
        """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            let msg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Prepare failed"
            return .failure(DBError.queryFailed(msg))
        }
        defer { sqlite3_finalize(stmt) }

        var commands: [Command] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            let hash   = columnText(stmt, 0)
            let tsMs   = sqlite3_column_int64(stmt, 1)
            let cmdB64 = columnText(stmt, 2)
            let cwdB64 = columnText(stmt, 3)
            let source = columnText(stmt, 4)
            let pruned = sqlite3_column_int(stmt, 5) == 1

            let timestamp = Date(timeIntervalSince1970: Double(tsMs) / 1000.0)
            let cmd = decodeBase64(cmdB64)
            let cwd = decodeBase64(cwdB64)

            let command = Command(
                id: hash,
                hash: hash,
                timestamp: timestamp,
                cmd: cmd,
                cwd: cwd,
                source: source,
                isPruned: pruned
            )
            commands.append(command)
        }

        return .success(commands)
    }

    private static func columnText(_ stmt: OpaquePointer?, _ idx: Int32) -> String {
        guard let ptr = sqlite3_column_text(stmt, idx) else { return "" }
        return String(cString: ptr)
    }

    private func computeStats() -> Stats {
        let active = allCommands.filter { !$0.isPruned }
        guard !active.isEmpty else { return Stats() }

        var stats = Stats()
        stats.totalCommands = active.count

        var uniqueSet = Set<String>()
        var cmdCounts: [String: Int] = [:]
        var programCounts: [String: Int] = [:]
        var categoryCounts: [String: Int] = [:]
        var dirCounts: [String: Int] = [:]
        var hourly = Array(repeating: 0, count: 24)
        var daily: [String: Int] = [:]

        let dayFmt = DateFormatter()
        dayFmt.dateFormat = "yyyy-MM-dd"

        var first: Date? = nil
        var last: Date? = nil

        for cmd in active {
            uniqueSet.insert(cmd.cmd)
            cmdCounts[cmd.cmd, default: 0] += 1

            let prog = programName(from: cmd.cmd)
            if !prog.isEmpty {
                programCounts[prog, default: 0] += 1
            }

            let cat = category(for: cmd.cmd)
            categoryCounts[cat, default: 0] += 1

            if !cmd.cwd.isEmpty {
                dirCounts[cmd.cwd, default: 0] += 1
            }

            let cal = Calendar.current
            let hour = cal.component(.hour, from: cmd.timestamp)
            hourly[hour] += 1

            let dayKey = dayFmt.string(from: cmd.timestamp)
            daily[dayKey, default: 0] += 1

            if first == nil || cmd.timestamp < first! { first = cmd.timestamp }
            if last == nil  || cmd.timestamp > last!  { last  = cmd.timestamp }
        }

        stats.uniqueCommands = uniqueSet.count
        stats.firstSeen = first
        stats.lastSeen = last
        stats.hourlyDist = hourly
        stats.dailyDist = daily

        if let f = first, let l = last {
            let span = max(l.timeIntervalSince(f) / 86400, 1)
            stats.avgPerDay = Double(active.count) / span
        }

        stats.topPrograms = programCounts
            .sorted { $0.value > $1.value }
            .prefix(15)
            .map { Freq(id: $0.key, label: $0.key, count: $0.value) }

        stats.topCommands = cmdCounts
            .sorted { $0.value > $1.value }
            .prefix(15)
            .map { Freq(id: $0.key, label: $0.key, count: $0.value) }

        stats.topCategories = categoryCounts
            .sorted { $0.value > $1.value }
            .map { Freq(id: $0.key, label: $0.key, count: $0.value) }

        stats.topDirs = dirCounts
            .sorted { $0.value > $1.value }
            .prefix(10)
            .map { Freq(id: $0.key, label: abbreviatePath($0.key), count: $0.value) }

        return stats
    }

    private func computeDirectoryEntries() -> [DirectoryEntry] {
        let active = allCommands.filter { !$0.isPruned }
        var counts: [String: Int] = [:]
        for cmd in active where !cmd.cwd.isEmpty {
            counts[cmd.cwd, default: 0] += 1
        }
        return counts
            .sorted { $0.value > $1.value }
            .map { DirectoryEntry(id: $0.key, path: $0.key, count: $0.value) }
    }
}

// MARK: - Errors

enum DBError: LocalizedError {
    case fileNotFound(String)
    case openFailed(String)
    case queryFailed(String)

    var errorDescription: String? {
        switch self {
        case .fileNotFound(let p): return "Database file not found at \(p)"
        case .openFailed(let m):   return "Failed to open database: \(m)"
        case .queryFailed(let m):  return "Query failed: \(m)"
        }
    }
}
