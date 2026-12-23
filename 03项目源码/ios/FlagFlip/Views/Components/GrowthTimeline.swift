import SwiftUI

/// 横向成长轨迹。
struct GrowthTimelineView: View {
    let milestones: [Milestone]
    let period: Period

    private let track: [MilestoneType] = [.firstSettled, .firstDone, .streak30, .monthly3]

    var body: some View {
        let scoped = MilestoneRules.forPeriod(milestones, period: period)
        let hits: [MilestoneType: Milestone] = Dictionary(uniqueKeysWithValues: track.compactMap { type in
            let pool = type.isMonthly ? scoped : milestones
            guard let hit = pool.filter({ $0.type == type }).max(by: { $0.triggeredDay < $1.triggeredDay }) else {
                return nil
            }
            return (type, hit)
        })
        let unlocked = track.filter { hits[$0] != nil }.count

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("growth_title"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(FFTheme.text)
                    Text(L10n.tf("growth_subtitle_period", periodLabel))
                        .font(.system(size: 10))
                        .foregroundColor(FFTheme.subText)
                }
                Spacer()
                Text(L10n.tf("growth_progress", unlocked, track.count))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(FFTheme.primary)
            }

            ZStack(alignment: .top) {
                GeometryReader { geo in
                    let y: CGFloat = 11
                    Path { p in
                        p.move(to: CGPoint(x: 22, y: y))
                        p.addLine(to: CGPoint(x: geo.size.width - 22, y: y))
                    }
                    .stroke(FFTheme.line, style: StrokeStyle(lineWidth: 3, lineCap: .round))

                    if unlocked > 0 {
                        let frac = track.count <= 1 ? 0 : CGFloat(max(unlocked - 1, 0)) / CGFloat(track.count - 1)
                        Path { p in
                            p.move(to: CGPoint(x: 22, y: y))
                            p.addLine(to: CGPoint(x: 22 + (geo.size.width - 44) * frac, y: y))
                        }
                        .stroke(FFTheme.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    }
                }
                .frame(height: 22)

                HStack(spacing: 0) {
                    ForEach(track, id: \.self) { type in
                        let hit = hits[type]
                        let on = hit != nil
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(on ? FFTheme.accent : Color.white)
                                    .frame(width: 22, height: 22)
                                    .overlay(Circle().stroke(on ? FFTheme.accent : FFTheme.lineStrong, lineWidth: 2.5))
                                if on {
                                    Text("✓")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            Text(L10n.t(type.l10nKey))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(on ? FFTheme.text : FFTheme.subText)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity)
                            if let hit {
                                let d = DayHelper.date(fromEpochDay: hit.triggeredDay)
                                let c = Calendar.current.dateComponents([.month, .day], from: d)
                                Text(L10n.tf("date_md", c.month ?? 0, c.day ?? 0))
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(FFTheme.accent)
                            } else {
                                Text(L10n.t("growth_locked"))
                                    .font(.system(size: 10))
                                    .foregroundColor(FFTheme.pending)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private var periodLabel: String {
        let today = Calendar.current.dateComponents([.year, .month], from: Date())
        switch period {
        case .all: return L10n.t("period_all")
        case .yearOf(let y):
            return y == today.year ? L10n.t("period_year") : L10n.tf("period_ym", y, 0).replacingOccurrences(of: "年0月", with: "年")
        case .monthOf(let y, let m):
            if y == today.year && m == today.month { return L10n.t("period_month") }
            return L10n.tf("period_ym", y, m)
        }
    }
}
