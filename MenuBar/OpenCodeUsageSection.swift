import SwiftUI

// MARK: - OpenCodeUsageSummary
//
// OpenCode has no quota of its own (it runs on whatever provider the user configured), so the menu bar
// and popover show what was spent instead of a percentage. Everything comes from the local usage buckets.

nonisolated struct OpenCodeUsageSummary: Equatable, Sendable {
    nonisolated struct Period: Equatable, Sendable {
        var cost: Decimal = 0
        var tokens: Int = 0

        mutating func add(_ bucket: UsageBucket) {
            cost += bucket.costUSD
            tokens += bucket.inputTokens + bucket.outputTokens
                + bucket.cacheReadTokens + bucket.cacheCreationTokens
        }
    }

    var today = Period()
    /// Calendar week starting on Monday, the same week the popover uses for the other services.
    var week = Period()
    /// The last 30 days, today included.
    var month = Period()
    /// Most used model of the last 30 days, without its provider prefix.
    var topModel: String?

    /// `nil` when OpenCode was not used in the last 30 days, so nothing is shown.
    static func make(
        buckets: [UsageBucket],
        now: Date = Date(),
        timeZone: TimeZone = .current
    ) -> OpenCodeUsageSummary? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        let today = calendar.startOfDay(for: now)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today),
              let monthStart = calendar.date(byAdding: .day, value: -29, to: today)
        else { return nil }
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? today

        var summary = OpenCodeUsageSummary()
        var tokensByModel: [String: Int] = [:]
        for bucket in buckets
        where bucket.app == .opencode && bucket.day >= monthStart && bucket.day < tomorrow {
            var single = Period()
            single.add(bucket)
            summary.month.add(bucket)
            if bucket.day >= weekStart { summary.week.add(bucket) }
            if bucket.day >= today { summary.today.add(bucket) }
            tokensByModel[bucket.model, default: 0] += single.tokens
        }
        guard summary.month.tokens > 0 || summary.month.cost > 0 else { return nil }
        summary.topModel = tokensByModel
            .max { ($0.value, $1.key) < ($1.value, $0.key) }
            .map { String($0.key.split(separator: "/").last ?? Substring($0.key)) }
        return summary
    }

    /// Small amounts matter here (cheap models cost cents a day), so they are not rounded to $0.
    static func costText(_ value: Decimal) -> String {
        if value <= 0 { return "$0" }
        if value < Decimal(string: "0.01")! { return "<$0.01" }
        return value < 100 ? StatsFormatter.cost(value) : StatsFormatter.costWhole(value)
    }
}

extension OpenCodeUsageSummary {
    @MainActor
    static func current(appState: AppState) -> OpenCodeUsageSummary? {
        guard SettingsStore.shared.isUsageServiceVisible(.opencode) else { return nil }
        return make(buckets: appState.usageService.aggregator.snapshot())
    }

    /// Today's cost for the menu bar; `nil` hides the OpenCode segment.
    @MainActor
    static func menuBarCost(appState: AppState) -> Decimal? {
        guard SettingsStore.shared.showOpenCodeInMenuBar else { return nil }
        return current(appState: appState)?.today.cost
    }
}

// MARK: - OpenCodeUsageSection

/// Popover block: tile + name + main model, then cost and tokens for today, this week and 30 days.
struct OpenCodeUsageSection: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        // Recomputed every minute so the figures roll over at midnight.
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            if let summary = OpenCodeUsageSummary.current(appState: appState) {
                VStack(spacing: 0) {
                    Divider().padding(.horizontal, 16)
                    content(summary)
                }
            }
        }
    }

    private func content(_ summary: OpenCodeUsageSummary) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 9) {
                ServiceTile(app: .opencode, size: 22)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(UsageApp.opencode.displayName)
                        .font(.system(size: 13, weight: .semibold))
                        .kerning(-0.1)
                        .layoutPriority(1)
                    if let model = summary.topModel {
                        Text(model)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .truncationMode(.middle)
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 0)
            }

            HStack(alignment: .top, spacing: 10) {
                column(tr("TODAY", "今日"), summary.today)
                column(tr("THIS WEEK", "本周"), summary.week)
                column(tr("30 DAYS", "30 天"), summary.month)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func column(_ title: String, _ period: OpenCodeUsageSummary.Period) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9, weight: .semibold))
                .kerning(0.5)
                .foregroundStyle(.tertiary)
            Text(OpenCodeUsageSummary.costText(period.cost))
                .font(.system(size: 17, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
            Text(tr(
                "\(StatsFormatter.compactToken(period.tokens)) tokens",
                "\(StatsFormatter.compactToken(period.tokens)) Tokens"
            ))
            .font(.system(size: 10.5))
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
