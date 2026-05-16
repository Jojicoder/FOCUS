import Charts
import SwiftUI

struct StatsView: View {
    @ObservedObject var viewModel: FocusTimerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var period: Period = .week

    enum Period: String, CaseIterable {
        case week = "Week"
        case month = "Month"
        var days: Int { self == .week ? 7 : 30 }
    }

    private var data: [DayData] { viewModel.chartData(days: period.days) }
    private var streak: Int { viewModel.currentStreak }
    private var totalSets: Int { data.reduce(0) { $0 + $1.sets } }
    private var totalMinutes: Int { data.reduce(0) { $0 + $1.focusMinutes } }
    private var bestDay: Int { data.map(\.sets).max() ?? 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    streakCard
                    chartCard
                    summaryCard
                }
                .padding(20)
            }
            .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Stats")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Color.orange)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Streak Card

    private var streakCard: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Current Streak")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(streak)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.orange)
                    Text("days")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(streak >= 7 ? "🔥" : streak >= 3 ? "⚡️" : streak >= 1 ? "✅" : "💤")
                .font(.system(size: 52))
        }
        .padding(20)
        .background(Color(UIColor.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Chart Card

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Period", selection: $period) {
                ForEach(Period.allCases, id: \.self) { p in
                    Text(p.rawValue).tag(p)
                }
            }
            .pickerStyle(.segmented)

            if totalSets == 0 {
                Text("No data yet.\nComplete a session to see your stats!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .frame(height: 160)
            } else {
                Chart(data) { day in
                    BarMark(
                        x: .value("Day", period == .week ? day.weekdayLabel : day.shortLabel),
                        y: .value("Sets", day.sets)
                    )
                    .foregroundStyle(day.sets > 0 ? Color.orange.gradient : Color.orange.opacity(0.12).gradient)
                    .cornerRadius(5)
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4))
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .font(.caption2)
                    }
                }
                .frame(height: 180)
                .animation(.easeInOut, value: period)
            }
        }
        .padding(20)
        .background(Color(UIColor.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Summary Card

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(period == .week ? "This Week" : "This Month")
                .font(.headline)

            HStack(spacing: 0) {
                statItem(label: "Sets", value: "\(totalSets)")
                divider
                statItem(label: "Focus Time", value: formattedTime(totalMinutes))
                divider
                statItem(label: "Best Day", value: "\(bestDay) sets")
            }
        }
        .padding(20)
        .background(Color(UIColor.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var divider: some View {
        Rectangle()
            .fill(Color(UIColor.separator))
            .frame(width: 1, height: 40)
    }

    private func statItem(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Color.orange)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func formattedTime(_ minutes: Int) -> String {
        guard minutes > 0 else { return "0m" }
        if minutes < 60 { return "\(minutes)m" }
        let h = minutes / 60
        let m = minutes % 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }
}

#Preview {
    StatsView(viewModel: FocusTimerViewModel())
}
