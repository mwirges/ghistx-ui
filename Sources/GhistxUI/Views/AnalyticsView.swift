import SwiftUI
import Charts

// MARK: - Main Analytics View

struct AnalyticsView: View {
    @EnvironmentObject var dbManager: DatabaseManager
    @State private var selectedTab = 0

    private var stats: Stats { dbManager.stats }

    var body: some View {
        TabView(selection: $selectedTab) {
            OverviewTab(stats: stats)
                .tabItem { Label("Overview", systemImage: "square.grid.2x2") }
                .tag(0)

            CommandsTab(stats: stats)
                .tabItem { Label("Commands", systemImage: "terminal") }
                .tag(1)

            CategoriesTab(stats: stats)
                .tabItem { Label("Categories", systemImage: "tag") }
                .tag(2)

            DirsTab(stats: stats)
                .tabItem { Label("Directories", systemImage: "folder") }
                .tag(3)

            ActivityTab(stats: stats)
                .tabItem { Label("Activity", systemImage: "calendar") }
                .tag(4)
        }
        .navigationTitle("Analytics")
    }
}

// MARK: - Overview Tab

struct OverviewTab: View {
    let stats: Stats

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Stat cards grid
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16)
                ], spacing: 16) {
                    StatCard(
                        title: "Total Commands",
                        value: "\(stats.totalCommands)",
                        icon: "terminal",
                        color: .blue
                    )
                    StatCard(
                        title: "Unique Commands",
                        value: "\(stats.uniqueCommands)",
                        icon: "star",
                        color: .purple
                    )
                    StatCard(
                        title: "Avg / Day",
                        value: String(format: "%.1f", stats.avgPerDay),
                        icon: "chart.line.uptrend.xyaxis",
                        color: .green
                    )
                    StatCard(
                        title: "First Seen",
                        value: stats.firstSeen.map { dateFormatter.string(from: $0) } ?? "—",
                        icon: "calendar.badge.clock",
                        color: .orange
                    )
                    StatCard(
                        title: "Last Seen",
                        value: stats.lastSeen.map { dateFormatter.string(from: $0) } ?? "—",
                        icon: "clock",
                        color: .teal
                    )
                    StatCard(
                        title: "Days Active",
                        value: "\(stats.dailyDist.count)",
                        icon: "calendar",
                        color: .indigo
                    )
                }

                // 24-hour distribution chart
                VStack(alignment: .leading, spacing: 8) {
                    Text("Activity by Hour")
                        .font(.headline)

                    Chart {
                        ForEach(Array(stats.hourlyDist.enumerated()), id: \.offset) { hour, count in
                            BarMark(
                                x: .value("Hour", hour),
                                y: .value("Commands", count)
                            )
                            .foregroundStyle(Color.accentColor.gradient)
                            .cornerRadius(3)
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: [0, 3, 6, 9, 12, 15, 18, 21]) { val in
                            AxisValueLabel {
                                if let h = val.as(Int.self) {
                                    Text(hourLabel(h))
                                        .font(.caption2)
                                }
                            }
                            AxisGridLine()
                        }
                    }
                    .frame(height: 180)
                }
                .padding()
                .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(20)
        }
    }

    private func hourLabel(_ h: Int) -> String {
        if h == 0  { return "12a" }
        if h == 12 { return "12p" }
        if h < 12  { return "\(h)a" }
        return "\(h - 12)p"
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.headline)
                Spacer()
            }
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Commands Tab

struct CommandsTab: View {
    let stats: Stats

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Top Programs")
                    .font(.headline)
                    .padding(.horizontal)

                if stats.topPrograms.isEmpty {
                    Text("No data available")
                        .foregroundStyle(.secondary)
                        .padding()
                } else {
                    Chart(stats.topPrograms) { freq in
                        BarMark(
                            x: .value("Count", freq.count),
                            y: .value("Command", freq.label)
                        )
                        .foregroundStyle(Color.accentColor.gradient)
                        .annotation(position: .trailing) {
                            Text("\(freq.count)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { val in
                            AxisValueLabel {
                                if let s = val.as(String.self) {
                                    Text(s)
                                        .font(.system(.caption, design: .monospaced))
                                }
                            }
                        }
                    }
                    .frame(height: max(300, CGFloat(stats.topPrograms.count) * 28))
                    .padding(.horizontal)
                }
            }
            .padding(.vertical, 20)
        }
    }
}

// MARK: - Categories Tab

private let categoryColors: [String: Color] = [
    "vcs":        .blue,
    "containers": .cyan,
    "build":      .orange,
    "cloud":      .purple,
    "system":     .red,
    "network":    .teal,
    "editor":     .green,
    "shell":      .indigo,
    "other":      .gray
]

struct CategoriesTab: View {
    let stats: Stats

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Command Categories")
                    .font(.headline)
                    .padding(.horizontal)

                if stats.topCategories.isEmpty {
                    Text("No data available")
                        .foregroundStyle(.secondary)
                        .padding()
                } else {
                    Chart(stats.topCategories) { freq in
                        BarMark(
                            x: .value("Count", freq.count),
                            y: .value("Category", freq.label)
                        )
                        .foregroundStyle(
                            (categoryColors[freq.label] ?? .gray).gradient
                        )
                        .annotation(position: .trailing) {
                            Text("\(freq.count)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .chartYAxis {
                        AxisMarks { val in
                            AxisValueLabel {
                                if let s = val.as(String.self) {
                                    Text(s.capitalized)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                    .frame(height: max(280, CGFloat(stats.topCategories.count) * 36))
                    .padding(.horizontal)

                    // Legend
                    FlowLayout(spacing: 8) {
                        ForEach(stats.topCategories) { freq in
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(categoryColors[freq.label] ?? .gray)
                                    .frame(width: 8, height: 8)
                                Text(freq.label.capitalized)
                                    .font(.caption)
                                Text("(\(freq.count))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical, 20)
        }
    }
}

// MARK: - Directories Tab

struct DirsTab: View {
    let stats: Stats

    private var maxCount: Int { stats.topDirs.first?.count ?? 1 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Top Directories")
                    .font(.headline)

                if stats.topDirs.isEmpty {
                    Text("No data available")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(stats.topDirs.enumerated()), id: \.element.id) { idx, dir in
                        HStack(spacing: 12) {
                            Text("\(idx + 1)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 20, alignment: .trailing)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(dir.label)
                                    .font(.system(.body, design: .monospaced))
                                    .lineLimit(1)

                                GeometryReader { geo in
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color.accentColor)
                                        .frame(
                                            width: geo.size.width * CGFloat(dir.count) / CGFloat(maxCount),
                                            height: 6
                                        )
                                }
                                .frame(height: 6)
                            }

                            Text("\(dir.count)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 50, alignment: .trailing)
                        }
                        .padding(.vertical, 6)

                        if idx < stats.topDirs.count - 1 {
                            Divider()
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

// MARK: - Activity (Heatmap) Tab

struct ActivityTab: View {
    let stats: Stats

    // Generate 52 complete weeks (364 days) ending today
    // Align so each column is a week starting on Sunday
    private var weeks: [[Date?]] {
        let cal = Calendar(identifier: .gregorian)
        let today = Date()

        // Find the most recent Sunday (end of last complete week column)
        var comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today)
        comps.weekday = 1 // Sunday
        let lastSunday = cal.date(from: comps) ?? today

        // Build 53 weeks (to ensure we cover today)
        var result: [[Date?]] = []
        for weekOffset in stride(from: -52, through: 0, by: 1) {
            var week: [Date?] = []
            for dayOffset in 0..<7 {
                let totalDays = weekOffset * 7 + dayOffset
                if let date = cal.date(byAdding: .day, value: totalDays, to: lastSunday) {
                    if date <= today {
                        week.append(date)
                    } else {
                        week.append(nil)
                    }
                } else {
                    week.append(nil)
                }
            }
            result.append(week)
        }
        return result
    }

    private let dayFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private let monthFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM"
        return f
    }()

    private func count(for date: Date?) -> Int {
        guard let date else { return 0 }
        let key = dayFmt.string(from: date)
        return stats.dailyDist[key] ?? 0
    }

    private func color(for count: Int) -> Color {
        switch count {
        case 0:      return Color(.systemGray).opacity(0.15)
        case 1...3:  return Color.green.opacity(0.3)
        case 4...9:  return Color.green.opacity(0.6)
        default:     return Color.green
        }
    }

    private let cellSize: CGFloat = 11
    private let cellSpacing: CGFloat = 2
    private let dayLabels = ["S", "M", "T", "W", "T", "F", "S"]
    private let displayDayIndices = [1, 3, 5] // M, W, F

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Contribution Activity")
                .font(.headline)
                .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 4) {
                    // Month labels row
                    HStack(alignment: .top, spacing: cellSpacing) {
                        // Spacer for day labels column
                        Text("")
                            .frame(width: 14)

                        ForEach(Array(weeks.enumerated()), id: \.offset) { weekIdx, week in
                            // Show month label at first week of a month
                            let showMonth: Bool = {
                                guard let firstDate = week.compactMap({ $0 }).first else { return false }
                                let cal = Calendar.current
                                let day = cal.component(.day, from: firstDate)
                                // Show label when day is in first 7 days and this is first week or month changed
                                if weekIdx == 0 { return true }
                                if day <= 7 { return true }
                                return false
                            }()

                            ZStack(alignment: .leading) {
                                if showMonth, let firstDate = week.compactMap({ $0 }).first {
                                    Text(monthFmt.string(from: firstDate))
                                        .font(.system(size: 9))
                                        .foregroundStyle(.secondary)
                                        .fixedSize()
                                }
                            }
                            .frame(width: cellSize, height: 14)
                        }
                    }

                    // Main grid
                    HStack(alignment: .top, spacing: cellSpacing) {
                        // Day labels
                        VStack(alignment: .leading, spacing: cellSpacing) {
                            ForEach(0..<7, id: \.self) { dayIdx in
                                ZStack {
                                    if displayDayIndices.contains(dayIdx) {
                                        Text(dayLabels[dayIdx])
                                            .font(.system(size: 9))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(width: 14, height: cellSize)
                            }
                        }

                        // Week columns
                        ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                            VStack(spacing: cellSpacing) {
                                ForEach(0..<7, id: \.self) { dayIdx in
                                    let date = week[dayIdx]
                                    let cnt = count(for: date)
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(date == nil ? Color.clear : color(for: cnt))
                                        .frame(width: cellSize, height: cellSize)
                                        .help(date.map { d in
                                            let key = dayFmt.string(from: d)
                                            let c = stats.dailyDist[key] ?? 0
                                            return "\(key): \(c) command\(c == 1 ? "" : "s")"
                                        } ?? "")
                                }
                            }
                        }
                    }

                    // Legend
                    HStack(spacing: 6) {
                        Text("Less")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                        ForEach([0, 2, 5, 10], id: \.self) { val in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(color(for: val))
                                .frame(width: cellSize, height: cellSize)
                        }
                        Text("More")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
                .padding(20)
            }
        }
        .padding(.top, 20)
    }
}

// MARK: - FlowLayout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                y += lineHeight + spacing
                totalHeight = y
                x = 0
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        totalHeight += lineHeight
        return CGSize(width: maxWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                y += lineHeight + spacing
                x = bounds.minX
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
