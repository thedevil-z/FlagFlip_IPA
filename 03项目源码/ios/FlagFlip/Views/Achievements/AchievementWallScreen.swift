import SwiftUI

/// 成就墙：默认本年度；按验收月归类；支持年月选择。
struct AchievementWallScreen: View {
    @EnvironmentObject private var store: FlagFlipStore
    @Environment(\.presentationMode) private var presentationMode
    @State private var period: Period = {
        .yearOf(Calendar.current.component(.year, from: Date()))
    }()
    @State private var cardId: String?
    @State private var challengeCardId: String?
    @State private var showPicker = false
    /// 0 全部，1 flag，2 打卡挑战
    @State private var wallKind = 0

    private struct Item: Identifiable {
        let id: String
        let title: String
        let kept: Bool
        let settledAt: Double?
        let challenge: Bool
    }

    private var closed: [Item] {
        let flags = BoardStatsCalc.flagsInPeriodBySettled(
            store.flags.filter { $0.status != .pending },
            period: period
        ).map { f in
            Item(id: f.id, title: f.title, kept: f.status == .completed, settledAt: f.settledAt, challenge: false)
        }
        let challenges = store.challenges.filter { $0.status != .pending }.filter { c in
            let day = c.settledAt.map { Date(timeIntervalSince1970: $0 / 1000) } ?? DayHelper.date(fromEpochDay: c.dueEpochDay)
            let comps = Calendar.current.dateComponents([.year, .month], from: day)
            switch period {
            case .all: return true
            case .yearOf(let y): return comps.year == y
            case .monthOf(let y, let m): return comps.year == y && comps.month == m
            }
        }.map { c in
            Item(id: c.id, title: c.title, kept: c.status == .completed, settledAt: c.settledAt, challenge: true)
        }
        switch wallKind {
        case 1: return flags
        case 2: return challenges
        default: return flags + challenges
        }
    }

    private var groups: [(key: String, year: Int, month: Int, flags: [Item])] {
        let sorted = closed.sorted { ($0.settledAt ?? 0) > ($1.settledAt ?? 0) }
        var map: [String: [Item]] = [:]
        var meta: [String: (Int, Int)] = [:]
        for f in sorted {
            let ym: (Int, Int)
            if let ms = f.settledAt {
                let p = DayHelper.yearMonth(fromMillis: ms)
                ym = (p.year, p.month)
            } else {
                let p = DayHelper.yearMonth(fromMillis: Date().timeIntervalSince1970 * 1000)
                ym = (p.year, p.month)
            }
            let key = String(format: "%04d%02d", ym.0, ym.1)
            map[key, default: []].append(f)
            meta[key] = ym
        }
        return map.keys.sorted(by: >).compactMap { key in
            guard let ym = meta[key], let flags = map[key] else { return nil }
            return (key, ym.0, ym.1, flags)
        }
    }

    private var periodMinYear: Int {
        let ys = store.flags.compactMap { f -> Int? in
            f.settledAt.map { DayHelper.yearMonth(fromMillis: $0).year }
        }
        let y = Calendar.current.component(.year, from: Date())
        return min(ys.min() ?? y, y - 5)
    }

    var body: some View {
        VStack(spacing: 0) {
            FFSheetHeader(title: L10n.t("achievements_title"), subtitle: L10n.t("achievements_period_hint")) {
                presentationMode.wrappedValue.dismiss()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            FFPeriodChip(label: L10n.t("period_year"), selected: isThisYear) {
                                period = .yearOf(Calendar.current.component(.year, from: Date()))
                            }
                            FFPeriodChip(label: L10n.t("period_month"), selected: isThisMonth) {
                                let c = Calendar.current.dateComponents([.year, .month], from: Date())
                                period = .monthOf(year: c.year ?? 2026, month: c.month ?? 1)
                            }
                            FFPeriodChip(label: L10n.t("period_all"), selected: isAll) { period = .all }
                            FFPeriodChip(
                                label: isCustom ? customLabel : L10n.t("period_pick"),
                                selected: isCustom
                            ) { showPicker = true }
                        }
                    }
                    HStack(spacing: 6) {
                        FFPeriodChip(label: L10n.t("wall_filter_all"), selected: wallKind == 0) { wallKind = 0 }
                        FFPeriodChip(label: L10n.t("wall_filter_flag"), selected: wallKind == 1) { wallKind = 1 }
                        FFPeriodChip(label: L10n.t("wall_filter_challenge"), selected: wallKind == 2) { wallKind = 2 }
                    }

                    let keptN = closed.filter { $0.kept }.count
                    let failN = closed.filter { !$0.kept }.count
                    HStack(spacing: 8) {
                        pill(L10n.tf("achievements_kept_count", keptN), FFTheme.success)
                        pill(L10n.tf("achievements_failed_count", failN), FFTheme.fail)
                    }

                    if closed.isEmpty {
                        Text(L10n.t("achievements_empty_kept"))
                            .font(.system(size: 13))
                            .foregroundColor(FFTheme.subText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                    } else {
                        ForEach(groups, id: \.key) { g in
                            Text(L10n.tf("achievements_month_header", g.year, g.month, g.flags.count))
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(FFTheme.text)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(g.flags) { wallCell($0) }
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .ffSheetCanvas()
        .navigationBarHidden(true)
        .sheet(isPresented: $showPicker) {
            PeriodPickerSheet(
                current: period,
                minYear: periodMinYear,
                maxYear: Calendar.current.component(.year, from: Date()),
                onPick: { period = $0 },
                onDismiss: { showPicker = false }
            )
            .environment(\.colorScheme, .light)
            .ffSheetDetentsMediumLarge()
            #if ENABLE_DEMO_SEED
            .demoNoChrome()
            #endif
        }
        .sheet(item: Binding(
            get: { cardId.map { WallIdent(id: $0) } },
            set: { cardId = $0?.id }
        )) { item in
            if let f = store.flags.first(where: { $0.id == item.id }) {
                CardScreen(flag: f) { cardId = nil }
                    .environmentObject(store)
                    .environment(\.colorScheme, .light)
                    #if ENABLE_DEMO_SEED
                    .demoNoChrome()
                    #endif
            }
        }
        .sheet(item: Binding(
            get: { challengeCardId.map { WallIdent(id: $0) } },
            set: { challengeCardId = $0?.id }
        )) { item in
            ChallengeCardView(challengeId: item.id) { challengeCardId = nil }
                .environmentObject(store)
                .environment(\.colorScheme, .light)
                #if ENABLE_DEMO_SEED
                .demoNoChrome()
                #endif
        }
    }

    private func wallCell(_ f: Item) -> some View {
        Button { if f.challenge { challengeCardId = f.id } else { cardId = f.id } } label: {
            HStack(spacing: 8) {
                Text(f.kept ? "✓" : "✗")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundColor(f.kept ? FFTheme.success : FFTheme.fail)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        if f.challenge {
                            Text(L10n.t("wall_tag_challenge")).font(.system(size: 10, weight: .bold)).foregroundColor(FFTheme.primary)
                        }
                        Text(f.title).font(.system(size: 13, weight: .semibold)).foregroundColor(FFTheme.text).lineLimit(1)
                    }
                    if let ms = f.settledAt {
                        let p = DayHelper.yearMonth(fromMillis: ms)
                        let day = Calendar.current.component(.day, from: Date(timeIntervalSince1970: ms / 1000))
                        Text(L10n.tf("date_md", p.month, day)).font(.system(size: 11)).foregroundColor(FFTheme.subText)
                    }
                }
                Spacer(minLength: 0)
                Text("›").foregroundColor(FFTheme.subText)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(Color.white)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(FFTheme.lineStrong))
            .cornerRadius(10)
        }
    }

    private func pill(_ text: String, _ color: Color) -> some View {
        Text(text).font(.system(size: 11, weight: .bold)).foregroundColor(color)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(color.opacity(0.12)).cornerRadius(999)
    }

    private var isAll: Bool { if case .all = period { return true }; return false }
    private var isThisYear: Bool {
        if case .yearOf(let y) = period { return y == Calendar.current.component(.year, from: Date()) }
        return false
    }
    private var isThisMonth: Bool {
        let c = Calendar.current.dateComponents([.year, .month], from: Date())
        if case .monthOf(let y, let m) = period { return y == c.year && m == c.month }
        return false
    }
    private var isCustom: Bool { !isAll && !isThisYear && !isThisMonth }
    private var customLabel: String {
        switch period {
        case .monthOf(let y, let m): return L10n.tf("period_ym", y, m)
        case .yearOf(let y): return L10n.tf("period_year_n", y)
        default: return L10n.t("period_pick")
        }
    }
}

private struct WallIdent: Identifiable { let id: String }
