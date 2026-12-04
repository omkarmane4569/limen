import SwiftUI
import SwiftData
import Charts

struct HistoryView: View {
    @Query(sort: \SensorySnapshot.timestamp, order: .reverse) private var snapshots: [SensorySnapshot]
    
    @State private var selectedTab: Int = 0 
    
    var body: some View {
        Group {
            if selectedTab == 0 {
                HistoryListContainerView(snapshots: snapshots, selectedTab: $selectedTab)
            } else {
                NavigationStack {
                    VStack(spacing: 0) {
                        Picker("View Mode", selection: $selectedTab) {
                            Text("History").tag(0)
                            Text("Trends").tag(1)
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, LimenSpacing.large)
                        .padding(.bottom, LimenSpacing.standard)
                        .frame(maxWidth: 600)
                        
                        TrendsView(snapshots: snapshots)
                    }
                    .navigationTitle("Trends")
                    .limenPageBackground()
                }
            }
        }
    }
}

struct HistoryListContainerView: View {
    let snapshots: [SensorySnapshot]
    @Binding var selectedTab: Int
    @State private var selectedSnapshot: SensorySnapshot?
    
    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                Picker("View Mode", selection: $selectedTab) {
                    Text("History").tag(0)
                    Text("Trends").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, LimenSpacing.large)
                .padding(.bottom, LimenSpacing.standard)
                
                HistoryListView(snapshots: snapshots, selection: $selectedSnapshot)
            }
            .navigationTitle("History")
            .limenPageBackground()
        } detail: {
            if let selected = selectedSnapshot {
                NavigationStack {
                    SnapshotDetailView(snapshot: selected)
                }
            } else {
                VStack(spacing: LimenSpacing.standard) {
                    Image(systemName: "hand.tap")
                        .font(.system(size: 60))
                        .foregroundColor(LimenColors.textSecondary)
                    Text("Select a moment")
                        .font(.title2.weight(.bold))
                    Text("This is where Limen shows the environment captured around an overwhelmed moment.")
                        .font(.body)
                        .foregroundColor(LimenColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, LimenSpacing.extraLarge)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .limenPageBackground()
            }
        }
    }
}

struct HistoryListView: View {
    let snapshots: [SensorySnapshot]
    @Binding var selection: SensorySnapshot?
    
    var groupedSnapshots: [(String, [SensorySnapshot])] {
        let calendar = Calendar.current
        var groups: [String: [SensorySnapshot]] = [:]
        
        for snap in snapshots {
            if calendar.isDateInToday(snap.timestamp) {
                groups["Today", default: []].append(snap)
            } else if calendar.isDateInYesterday(snap.timestamp) {
                groups["Yesterday", default: []].append(snap)
            } else {
                groups["Earlier", default: []].append(snap)
            }
        }
        
        var result: [(String, [SensorySnapshot])] = []
        if let today = groups["Today"] { result.append(("Today", today)) }
        if let yesterday = groups["Yesterday"] { result.append(("Yesterday", yesterday)) }
        if let earlier = groups["Earlier"] { result.append(("Earlier", earlier)) }
        return result
    }
    
    var body: some View {
        if snapshots.isEmpty {
            VStack(spacing: LimenSpacing.standard) {
                Spacer()
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 60))
                    .foregroundColor(LimenColors.textSecondary)
                    .padding(.bottom, LimenSpacing.small)
                
                Text("No moments yet")
                    .font(.title2.weight(.bold))
                Text("When something feels overwhelming, tap the button on Home. Limen will save the surrounding environment and learn from it.")
                    .font(.body)
                    .foregroundColor(LimenColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, LimenSpacing.extraLarge)
                Spacer()
            }
        } else {
            List(selection: $selection) {
                HStack {
                    Text("\(snapshots.count) moments")
                        .font(.subheadline)
                        .foregroundColor(LimenColors.textSecondary)
                    Spacer()
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .padding(.bottom, -12)
                
                ForEach(groupedSnapshots, id: \.0) { group in
                    Section(header: Text(group.0).font(.headline).padding(.bottom, 8)) {
                        ForEach(group.1) { snapshot in
                            NavigationLink(value: snapshot) {
                                SnapshotRowView(snapshot: snapshot)
                                    .padding(.vertical, 8)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
                        }
                    }
                }
            }
            .listStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
    }
}

enum DateRange: String, CaseIterable {
    case d7 = "7D"
    case d30 = "30D"
    case d90 = "90D"
    case all = "All"
}

struct TrendsView: View {
    let snapshots: [SensorySnapshot]
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var timeRange: DateRange = .all
    
    private var filteredSnapshots: [SensorySnapshot] {
        let calendar = Calendar.current
        let now = Date()
        let filtered = snapshots.filter { snap in
            switch timeRange {
            case .d7:
                guard let cutoff = calendar.date(byAdding: .day, value: -7, to: now) else { return true }
                return snap.timestamp >= cutoff
            case .d30:
                guard let cutoff = calendar.date(byAdding: .day, value: -30, to: now) else { return true }
                return snap.timestamp >= cutoff
            case .d90:
                guard let cutoff = calendar.date(byAdding: .day, value: -90, to: now) else { return true }
                return snap.timestamp >= cutoff
            case .all: return true
            }
        }
        return filtered.sorted { $0.timestamp < $1.timestamp }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: LimenSpacing.extraLarge) {
                Picker("Time Range", selection: $timeRange) {
                    ForEach(DateRange.allCases, id: \.self) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                
                if filteredSnapshots.count < 3 {
                    VStack(spacing: LimenSpacing.standard) {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 60))
                            .foregroundColor(LimenColors.textSecondary)
                            .padding(.top, LimenSpacing.section)
                        Text("More moments are needed")
                            .font(.title2.weight(.bold))
                        Text("Record a few more moments in this timeframe before trends become meaningful.")
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .foregroundColor(LimenColors.textSecondary)
                    }
                } else {
                    SummaryCards(snapshots: filteredSnapshots)
                    
                    if sizeClass == .regular {
                        HStack(spacing: LimenSpacing.large) {
                            ChartSection(title: "Sound History", data: filteredSnapshots, color: LimenColors.primary, range: timeRange, yValueBlock: { $0.averageSoundLevel > 0 ? $0.averageSoundLevel : $0.soundLevel })
                            ChartSection(title: "Movement History", data: filteredSnapshots, color: LimenColors.normal, range: timeRange, yValueBlock: { $0.averageMovementLevel > 0 ? $0.averageMovementLevel : $0.movementLevel })
                        }
                    } else {
                        ChartSection(title: "Sound History", data: filteredSnapshots, color: LimenColors.primary, range: timeRange, yValueBlock: { $0.averageSoundLevel > 0 ? $0.averageSoundLevel : $0.soundLevel })
                        ChartSection(title: "Movement History", data: filteredSnapshots, color: LimenColors.normal, range: timeRange, yValueBlock: { $0.averageMovementLevel > 0 ? $0.averageMovementLevel : $0.movementLevel })
                    }
                }
            }
            .padding(.horizontal, LimenSpacing.large)
            .padding(.top, LimenSpacing.standard)
            .padding(.bottom, LimenSpacing.section)
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
    }
}

struct SummaryCards: View {
    let snapshots: [SensorySnapshot]
    @Environment(\.horizontalSizeClass) private var sizeClass
    
    var avgSound: Double { snapshots.map { $0.averageSoundLevel > 0 ? $0.averageSoundLevel : $0.soundLevel }.reduce(0, +) / Double(snapshots.count) }
    var avgMovement: Double { snapshots.map { $0.averageMovementLevel > 0 ? $0.averageMovementLevel : $0.movementLevel }.reduce(0, +) / Double(snapshots.count) }
    var peakSound: Double { snapshots.map { $0.averageSoundLevel > 0 ? $0.averageSoundLevel : $0.soundLevel }.max() ?? 0 }
    var peakMovement: Double { snapshots.map { $0.averageMovementLevel > 0 ? $0.averageMovementLevel : $0.movementLevel }.max() ?? 0 }
    
    var body: some View {
        Group {
            if sizeClass == .regular {
                HStack(spacing: LimenSpacing.standard) {
                    LimenMetricCard(title: "Avg Sound", value: avgSound, color: LimenColors.primary, iconName: nil, displayFormat: "%.0f%%")
                    LimenMetricCard(title: "Avg Movement", value: avgMovement, color: LimenColors.normal, iconName: nil, displayFormat: "%.0f%%")
                    LimenMetricCard(title: "Peak Sound", value: peakSound, color: LimenColors.primary, iconName: nil, displayFormat: "%.0f%%")
                    LimenMetricCard(title: "Peak Movement", value: peakMovement, color: LimenColors.normal, iconName: nil, displayFormat: "%.0f%%")
                }
            } else {
                VStack(spacing: LimenSpacing.standard) {
                    HStack(spacing: LimenSpacing.standard) {
                        LimenMetricCard(title: "Avg Sound", value: avgSound, color: LimenColors.primary, iconName: nil, displayFormat: "%.0f%%")
                        LimenMetricCard(title: "Avg Movement", value: avgMovement, color: LimenColors.normal, iconName: nil, displayFormat: "%.0f%%")
                    }
                    HStack(spacing: LimenSpacing.standard) {
                        LimenMetricCard(title: "Peak Sound", value: peakSound, color: LimenColors.primary, iconName: nil, displayFormat: "%.0f%%")
                        LimenMetricCard(title: "Peak Movement", value: peakMovement, color: LimenColors.normal, iconName: nil, displayFormat: "%.0f%%")
                    }
                }
            }
        }
    }
}

struct ChartSection: View {
    let title: String
    let data: [SensorySnapshot]
    let color: Color
    let range: DateRange
    let yValueBlock: (SensorySnapshot) -> Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: LimenSpacing.standard) {
            Text(title)
                .font(.headline)
            
            Chart(data) { snap in
                let val = yValueBlock(snap)
                LineMark(
                    x: .value("Time", snap.timestamp),
                    y: .value("Value", val)
                )
                .lineStyle(StrokeStyle(lineWidth: 3))
                .foregroundStyle(color)
                
                PointMark(
                    x: .value("Time", snap.timestamp),
                    y: .value("Value", val)
                )
                .foregroundStyle(color)
            }
            .chartYScale(domain: 0...100)
            .chartXAxis {
                switch range {
                case .d7:
                    AxisMarks(values: .automatic(desiredCount: 7)) { _ in AxisValueLabel(format: .dateTime.weekday()) }
                case .d30:
                    AxisMarks(values: .automatic(desiredCount: 5)) { _ in AxisValueLabel(format: .dateTime.day().month()) }
                case .d90:
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in AxisValueLabel(format: .dateTime.month()) }
                case .all:
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in AxisValueLabel(format: .dateTime.month().year()) }
                }
            }
            .chartYAxis {
                AxisMarks(values: [0, 20, 40, 60, 80, 100])
            }
            .frame(height: 200)
        }
        .limenCardStyle()
    }
}
