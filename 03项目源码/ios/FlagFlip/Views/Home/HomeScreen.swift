import SwiftUI

/// 首页：周期 / 看板 / 现在 / 回顾。
struct HomeScreen: View {
    @EnvironmentObject private var store: FlagFlipStore
    @State private var acceptId: String?
    @State private var detailId: String?
    @State private var boardOpen = true
    @State private var listOpen = true
    @State private var showCreate = false
    @State private var showWall = false
    @State private var showPeriodPicker = false
    @State private var cardId: String?
    @State private var challengeId: String?
    @State private var challengeCardId: String?
    @State private var toast: String?

    private var todayEpoch: Int { DayHelper.epochDay() }
    private var stats: BoardStats {
        BoardStatsCalc.compute(
            flags: store.flags,
            period: store.period,
            todayEpoch: todayEpoch,
            challenges: store.challenges
        )
    }
    private var drilled: Bool { store.statusFilter != .all || store.categoryFilter != nil }
    /// 已经有弹层时不再开第二个，连点叠 sheet 会直接崩。
    private var sheetBusy: Bool {
        showCreate || showWall || showPeriodPicker || acceptId != nil || detailId != nil
            || cardId != nil || challengeId != nil || challengeCardId != nil
    }

    private var listed: [Flag] {
        BoardStatsCalc.flagsInPeriod(store.flags, period: store.period)
            .filter(statusMatches)
            .filter { store.categoryFilter == nil || $0.category == store.categoryFilter }
            .sorted(by: flagSort)
    }
    private var activeList: [Flag] {
        listed.filter { $0.status == .pending }
    }
    private var listedChallenges: [Challenge] {
        guard store.categoryFilter == nil else { return [] }
        return BoardStatsCalc.challengesInPeriod(store.challenges, period: store.period)
            .filter(challengeStatusMatches)
    }
    private var liveChallenges: [Challenge] {
        BoardStatsCalc.challengesInPeriod(store.challenges, period: store.period)
            .filter { $0.status == .pending }
    }
    private var closedChallenges: [Challenge] {
        BoardStatsCalc.challengesInPeriodBySettled(
            store.challenges.filter { $0.status != .pending },
            period: store.period
        )
    }
    private var closedForReview: [Flag] {
        BoardStatsCalc.flagsInPeriodBySettled(
            store.flags.filter { $0.status != .pending },
            period: store.period
        )
    }
    private var periodMinYear: Int {
        let ys = store.flags.map { DayHelper.yearMonth(fromEpochDay: $0.dueEpochDay).year }
        let y = Calendar.current.component(.year, from: Date())
        return min(ys.min() ?? y, y - 5)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    boardCard
                    actionCard
                    if listed.isEmpty && listedChallenges.isEmpty && drilled {
                        emptyState
                    }
                    if !drilled { reviewCard }
                }
                .padding(16)
            }
            .background(FFTheme.surface)
            bottomBar
        }
        .navigationBarHidden(true)
        .onAppear {
            store.closeExpiredChallenges()
            #if ENABLE_DEMO_SEED
            applyDemoNav()
            #endif
        }
        .sheet(isPresented: $showCreate) {
            CreateFlagScreen(onClose: { showCreate = false }, onCreated: { key in
                showCreate = false
                toast = L10n.t(key)
            })
            .environmentObject(store)
            .environment(\.colorScheme, .light)
            #if ENABLE_DEMO_SEED
            .demoNoChrome()
            #endif
        }
        .sheet(isPresented: $showWall) {
            AchievementWallScreen()
                .environmentObject(store)
                .environment(\.colorScheme, .light)
                #if ENABLE_DEMO_SEED
                .demoNoChrome()
                #endif
        }
        .sheet(isPresented: $showPeriodPicker) {
            PeriodPickerSheet(
                current: store.period,
                minYear: periodMinYear,
                maxYear: Calendar.current.component(.year, from: Date()),
                onPick: { store.period = $0 },
                onDismiss: { showPeriodPicker = false }
            )
            .environment(\.colorScheme, .light)
            .ffSheetDetentsMediumLarge()
            #if ENABLE_DEMO_SEED
            .demoNoChrome()
            #endif
        }
        .sheet(item: idBind($challengeId)) { item in
            ChallengeCheckInView(challengeId: item.id) { challengeId = nil }
                .environmentObject(store)
                .environment(\.colorScheme, .light)
                #if ENABLE_DEMO_SEED
                .demoNoChrome()
                #endif
        }
        .sheet(item: idBind($challengeCardId)) { item in
            ChallengeCardView(challengeId: item.id) { challengeCardId = nil }
                .environmentObject(store)
                .environment(\.colorScheme, .light)
                #if ENABLE_DEMO_SEED
                .demoNoChrome()
                #endif
        }
        .sheet(item: idBind($cardId)) { item in
            if let f = store.flags.first(where: { $0.id == item.id }) {
                CardScreen(flag: f) { cardId = nil }
                    .environmentObject(store)
                    .environment(\.colorScheme, .light)
                    #if ENABLE_DEMO_SEED
                    .demoNoChrome()
                    #endif
            }
        }
        .sheet(item: idBind($detailId)) { item in
            if let f = store.flags.first(where: { $0.id == item.id }) {
                FlagDetailSheet(
                    flag: f,
                    onAccept: { detailId = nil; acceptId = f.id },
                    onAbandon: {
                        store.abandon(flagId: f.id)
                        detailId = nil
                        toast = L10n.t("toast_abandoned")
                    },
                    onDismiss: { detailId = nil }
                )
                .environment(\.colorScheme, .light)
                .ffSheetDetentsMediumLarge()
                #if ENABLE_DEMO_SEED
                .demoNoChrome()
                #endif
            }
        }
        // 验收：居中白卡，不用系统 Sheet
        .overlay {
            if let aid = acceptId, let f = store.flags.first(where: { $0.id == aid }) {
                ZStack {
                    Color.black.opacity(0.45)
                        .ignoresSafeArea()
                        .onTapGesture { acceptId = nil }
                    AcceptSheet(flag: f) { settled, reason in
                        store.accept(flagId: f.id, settled: settled, failReason: reason)
                        acceptId = nil
                        cardId = f.id
                    } onCancel: {
                        acceptId = nil
                    }
                }
                .transition(.opacity)
            }
        }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast).font(.system(size: 13, weight: .semibold))
                    .padding(12).background(Color.black.opacity(0.8)).foregroundColor(.white)
                    .cornerRadius(10).padding(.bottom, 72)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.toast = nil }
                    }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("home_brand")).font(.system(size: 18, weight: .heavy)).foregroundColor(FFTheme.text)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    periodChip(L10n.t("period_all"), isAll) { store.period = .all }
                    periodChip(L10n.t("period_year"), isThisYear) {
                        store.period = .yearOf(Calendar.current.component(.year, from: Date()))
                    }
                    periodChip(L10n.t("period_month"), isThisMonth) {
                        let c = Calendar.current.dateComponents([.year, .month], from: Date())
                        store.period = .monthOf(year: c.year ?? 2026, month: c.month ?? 1)
                    }
                    periodChip(isCustomPeriod ? periodLabel : L10n.t("period_pick"), isCustomPeriod) {
                        showPeriodPicker = true
                    }
                }
            }
        }
    }

    private var boardCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { boardOpen.toggle() } label: {
                HStack(spacing: 8) {
                    Text(L10n.tf("home_board_title", stats.total))
                        .font(.system(size: 13, weight: .bold)).foregroundColor(FFTheme.text)
                    Spacer()
                    HStack(spacing: 4) {
                        Text(L10n.t("board_rate")).font(.system(size: 11, weight: .bold)).foregroundColor(FFTheme.text)
                        Text("\(stats.completionRate)%").font(.system(size: 16, weight: .heavy)).foregroundColor(FFTheme.accent)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(FFTheme.accent.opacity(0.16))
                    .cornerRadius(99)
                    Text(boardOpen ? "▾" : "▸").foregroundColor(FFTheme.subText)
                }
            }
            if boardOpen {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    tile(L10n.t("board_all"), "\(stats.total)", FFTheme.text, .all)
                    tile(L10n.t("board_pending"), "\(stats.pending)", FFTheme.pending, .pending)
                    tile(L10n.t("board_kept"), "\(stats.completed)", FFTheme.success, .completed)
                    tile(L10n.t("board_flipped"), "\(stats.failed)", FFTheme.fail, .failed)
                }
                CategoryBarView(counts: stats.catCounts, total: stats.total, selected: store.categoryFilter) { cat in
                    store.categoryFilter = store.categoryFilter == cat ? nil : cat
                }
                if drilled {
                    HStack {
                        Text(L10n.tf("home_filter_active", filterText))
                            .font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Button(L10n.t("home_clear")) { store.clearFilters() }
                            .font(.system(size: 12, weight: .bold)).foregroundColor(FFTheme.primary)
                    }
                }
            }
        }
        .padding(12).background(Color.white)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(FFTheme.line)).cornerRadius(16)
    }

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("home_section_action")).font(.system(size: 11, weight: .heavy)).foregroundColor(FFTheme.primary)
            if !drilled, let next = store.nextDue() { countdown(next) }
            if drilled {
                Text(L10n.tf("home_list_period", periodLabel, listed.count + listedChallenges.count))
                    .font(.system(size: 12, weight: .bold)).foregroundColor(FFTheme.subText)
                ForEach(listedChallenges) { challengeCard($0) }
                ForEach(listed) { flagRow($0) }
            } else if activeList.isEmpty && liveChallenges.isEmpty {
                VStack(spacing: 4) {
                    Text(L10n.t("home_section_none")).font(.system(size: 15, weight: .bold))
                    Text(L10n.t("home_now_empty")).font(.system(size: 13)).foregroundColor(FFTheme.subText)
                    Button(L10n.t("home_now_empty_cta")) { if !sheetBusy { showCreate = true } }
                        .font(.system(size: 13, weight: .semibold)).foregroundColor(FFTheme.primary)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            } else {
                Button { listOpen.toggle() } label: {
                    HStack {
                        Text("\(L10n.t("home_section_pending")) · \(activeList.count + liveChallenges.count)")
                            .font(.system(size: 13, weight: .bold)).foregroundColor(FFTheme.text)
                        Spacer()
                        Text(listOpen ? L10n.t("home_collapse") : L10n.t("home_expand"))
                            .font(.system(size: 12, weight: .semibold)).foregroundColor(FFTheme.primary)
                    }
                }
                .buttonStyle(.plain)
                if listOpen {
                    ForEach(liveChallenges) { challengeCard($0) }
                    ForEach(activeList) { flagRow($0) }
                }
            }
        }
        .padding(14).background(Color.white)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(FFTheme.lineStrong)).cornerRadius(16)
    }

    private var reviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("home_section_review")).font(.system(size: 11, weight: .heavy)).foregroundColor(FFTheme.subText)
            Text(L10n.t("home_review_hint")).font(.system(size: 10)).foregroundColor(FFTheme.subText)
            if closedForReview.isEmpty && closedChallenges.isEmpty {
                Text(L10n.t("home_review_empty")).font(.system(size: 13)).foregroundColor(FFTheme.subText)
            } else {
                Button { if !sheetBusy { showWall = true } } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t("home_section_closed")).font(.system(size: 13, weight: .bold)).foregroundColor(FFTheme.text)
                            Text(
                                L10n.tf(
                                    "achievements_kept_count",
                                    closedForReview.filter { $0.status == .completed }.count
                                        + closedChallenges.filter { $0.status == .completed }.count
                                )
                                + "  ·  " +
                                L10n.tf(
                                    "achievements_failed_count",
                                    closedForReview.filter { $0.status == .failed }.count
                                        + closedChallenges.filter { $0.status == .failed }.count
                                )
                            ).font(.system(size: 11)).foregroundColor(FFTheme.subText)
                        }
                        Spacer()
                        Text("›").font(.system(size: 18, weight: .bold)).foregroundColor(FFTheme.primary)
                    }
                    .padding(14).background(FFTheme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(FFTheme.lineStrong)).cornerRadius(12)
                }
            }
            GrowthTimelineView(milestones: store.milestones, period: store.period)
        }
        .padding(14).background(Color.white)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(FFTheme.line)).cornerRadius(16)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Text("🚩").font(.system(size: 20))
                .frame(width: 44, height: 44)
                .background(FFTheme.lineStrong)
                .cornerRadius(12)
            Text(L10n.t("empty_filtered_title")).font(.system(size: 14, weight: .semibold))
            Button(L10n.t("empty_filtered_clear")) { store.clearFilters() }
                .font(.system(size: 13, weight: .bold)).foregroundColor(FFTheme.primary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 20)
    }

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Button {
                if !sheetBusy { showCreate = true }
            } label: {
                Text(L10n.t("home_cta_create"))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .background(FFTheme.primary)
                    .cornerRadius(10)
            }
            .padding(.horizontal, 16).padding(.top, 10)
            Color.clear.frame(height: 10)
        }
        .background(Color.white)
    }

    private func countdown(_ f: Flag) -> some View {
        let remain = f.dueEpochDay - todayEpoch
        let due = remain <= 0
        let days = max(0, remain)
        let near = !due && days <= 3
        let accent = due ? FFTheme.fail : (near ? FFTheme.accent : FFTheme.primary)
        let dueDate = DayHelper.date(fromEpochDay: f.dueEpochDay)
        let parts = Calendar.current.dateComponents([.month, .day], from: dueDate)
        let month = parts.month ?? 0
        let day = parts.day ?? 0
        return Button {
            guard !sheetBusy else { return }
            if due { acceptId = f.id } else { detailId = f.id }
        } label: {
            HStack(alignment: .center, spacing: 12) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(accent)
                    .frame(width: 4, height: 64)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(L10n.t("countdown_next")).font(.system(size: 11, weight: .medium)).foregroundColor(FFTheme.subText)
                        if f.isMustDo {
                            Text(L10n.t("countdown_must_do")).font(.system(size: 12, weight: .bold)).foregroundColor(FFTheme.accent)
                        }
                    }
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text(due ? L10n.t("countdown_today") : "\(days)")
                            .font(.system(size: 38, weight: .heavy))
                            .foregroundColor(accent)
                        Text(due ? L10n.t("countdown_settle") : L10n.t("countdown_days_unit"))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(FFTheme.subText)
                    }
                    Text(f.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(FFTheme.text)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(due ? L10n.t("countdown_due_sub") : L10n.tf("countdown_remain_sub", days, month, day))
                        .font(.system(size: 12))
                        .foregroundColor(FFTheme.subText)
                    Text(due ? L10n.t("countdown_tap_settle") : L10n.t("countdown_tap_detail"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(accent.opacity(0.06))
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }

    private func flagRow(_ f: Flag) -> some View {
        let settled = f.status != .pending
        let overdue = f.status == .pending && f.dueEpochDay < todayEpoch
        let dueToday = f.status == .pending && f.dueEpochDay == todayEpoch
        let remainColor: Color = settled ? FFTheme.subText : ((overdue || dueToday) ? FFTheme.fail : FFTheme.primary)
        let dueDate = DayHelper.date(fromEpochDay: f.dueEpochDay)
        let dueParts = Calendar.current.dateComponents([.month, .day], from: dueDate)
        let remain: String = {
            if overdue { return L10n.tf("flag_row_overdue", todayEpoch - f.dueEpochDay) }
            if dueToday { return L10n.t("flag_row_due_today") }
            if f.status == .pending {
                let left = f.dueEpochDay - todayEpoch
                return left == 1 ? L10n.t("flag_row_remain_one") : L10n.tf("flag_row_remain", left)
            }
            let settledDate = f.settledAt.map { Date(timeIntervalSince1970: $0 / 1000) } ?? dueDate
            let parts = Calendar.current.dateComponents([.month, .day], from: settledDate)
            let key = f.status == .completed ? "flag_row_kept" : "flag_row_flipped"
            return L10n.tf(key, parts.month ?? 0, parts.day ?? 0)
        }()
        let pill = statusPill(f)
        let bar: Color = {
            if f.status == .completed { return FFTheme.success }
            if f.status == .failed { return FFTheme.fail }
            if overdue || dueToday { return FFTheme.fail }
            return FFTheme.pending
        }()
        return Button {
            guard !sheetBusy else { return }
            if f.status == .pending {
                if f.dueEpochDay <= todayEpoch { acceptId = f.id } else { detailId = f.id }
            } else { cardId = f.id }
        } label: {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(bar)
                    .frame(width: 4, height: 36)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Text(f.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(FFTheme.text)
                            .lineLimit(1)
                        if f.isMustDo { Text("⭐").font(.system(size: 12)) }
                    }
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(FFTheme.categoryColor(f.category))
                            .frame(width: 7, height: 7)
                        Text(L10n.tf("flag_row_due_on", dueParts.month ?? 0, dueParts.day ?? 0))
                            .font(.system(size: 11))
                            .foregroundColor(FFTheme.subText)
                            .lineLimit(1)
                        Text(remain)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(remainColor)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if settled {
                    Text(f.status == .completed ? "✓" : "✗")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundColor(f.status == .completed ? FFTheme.success : FFTheme.fail)
                }
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 2).fill(pill.1).frame(width: 6, height: 6)
                    Text(pill.0).font(.system(size: 11, weight: .semibold)).foregroundColor(pill.1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(pill.1.opacity(0.14))
                .cornerRadius(6)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 12)
            .background(Color.white)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(FFTheme.line))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }

    private func statusPill(_ f: Flag) -> (String, Color) {
        switch f.status {
        case .completed: return (L10n.t("status_completed"), FFTheme.success)
        case .failed: return (L10n.t("status_failed"), FFTheme.fail)
        case .pending:
            if f.dueEpochDay <= todayEpoch { return (L10n.t("status_due"), FFTheme.fail) }
            return (L10n.t("status_pending"), FFTheme.pending)
        }
    }

    private func tile(_ label: String, _ value: String, _ color: Color, _ filter: StatusFilter) -> some View {
        Button {
            if filter == .all { store.clearFilters() }
            else { store.statusFilter = store.statusFilter == filter ? .all : filter }
        } label: {
            VStack(spacing: 2) {
                Text(label).font(.system(size: 11)).foregroundColor(FFTheme.subText).lineLimit(1)
                Text(value).font(.system(size: 24, weight: .heavy)).foregroundColor(color)
            }
            .frame(maxWidth: .infinity).frame(height: 76)
            .background((filter == .all ? store.statusFilter == .all : store.statusFilter == filter) ? color.opacity(0.14) : FFTheme.line)
            .cornerRadius(10)
        }
    }

    private func challengeCard(_ c: Challenge) -> some View {
        let today = todayEpoch
        let checked = c.isCheckedIn(today)
        let due = c.isDue(today)
        let total = max(c.totalDays, 1)
        let pct = min(100, c.doneCount * 100 / total)
        let accent: Color = {
            if c.status == .completed { return FFTheme.success }
            if c.status == .failed { return FFTheme.fail }
            return due ? FFTheme.fail : (checked ? FFTheme.success : FFTheme.primary)
        }()
        let status: String = {
            if c.status == .completed { return L10n.t("status_completed") }
            if c.status == .failed { return L10n.t("status_failed") }
            return due ? L10n.t("challenge_due_settle") : (checked ? L10n.t("challenge_today_done") : L10n.t("challenge_today_pending"))
        }()
        return Button {
            guard !sheetBusy else { return }
            if c.status == .pending { challengeId = c.id } else { challengeCardId = c.id }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().stroke(accent.opacity(0.16), lineWidth: 5)
                        Circle().trim(from: 0, to: CGFloat(pct) / 100)
                            .stroke(accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(pct)").font(.system(size: 12, weight: .bold)).foregroundColor(FFTheme.text)
                    }
                    .frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("challenge_today_kicker")).font(.system(size: 11, weight: .bold)).foregroundColor(FFTheme.subText)
                        Text(c.title).font(.system(size: 15, weight: .bold)).foregroundColor(FFTheme.text).lineLimit(1)
                        Text(L10n.tf("challenge_progress_fmt", c.doneCount, c.totalDays))
                            .font(.system(size: 12, weight: .semibold)).foregroundColor(accent)
                    }
                    Spacer(minLength: 4)
                    Text(status).font(.system(size: 11, weight: .bold)).foregroundColor(accent).multilineTextAlignment(.trailing)
                        .frame(maxWidth: 84, alignment: .trailing)
                }
                ChallengeGridView(
                    checkins: Set(c.checkinDays),
                    total: c.totalDays,
                    start: c.startEpochDay,
                    today: today,
                    style: challengeGridStyle(c.id)
                )
            }
            .padding(12)
            .background(Color.white)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(FFTheme.line))
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }

    private func periodChip(_ label: String, _ selected: Bool, _ action: @escaping () -> Void) -> some View {
        FFPeriodChip(label: label, selected: selected, onTap: action)
    }

    private var isAll: Bool { if case .all = store.period { return true }; return false }
    private var isThisYear: Bool {
        if case .yearOf(let y) = store.period { return y == Calendar.current.component(.year, from: Date()) }
        return false
    }
    private var isThisMonth: Bool {
        let c = Calendar.current.dateComponents([.year, .month], from: Date())
        if case .monthOf(let y, let m) = store.period { return y == c.year && m == c.month }
        return false
    }
    private var isCustomPeriod: Bool { !isAll && !isThisYear && !isThisMonth }
    private var periodLabel: String {
        switch store.period {
        case .all: return L10n.t("period_all")
        case .yearOf(let y):
            return y == Calendar.current.component(.year, from: Date()) ? L10n.t("period_year") : L10n.tf("period_year_n", y)
        case .monthOf(let y, let m):
            let c = Calendar.current.dateComponents([.year, .month], from: Date())
            if y == c.year && m == c.month { return L10n.t("period_month") }
            return L10n.tf("period_ym", y, m)
        }
    }
    private var filterText: String {
        var s = ""
        switch store.statusFilter {
        case .all: s = L10n.t("board_all")
        case .pending: s = L10n.t("board_pending")
        case .completed: s = L10n.t("board_kept")
        case .failed: s = L10n.t("board_flipped")
        }
        if let c = store.categoryFilter { s += " · " + L10n.t(c.l10nKey) }
        return s
    }

    private func challengeStatusMatches(_ c: Challenge) -> Bool {
        switch store.statusFilter {
        case .all: return true
        case .completed: return c.status == .completed
        case .pending: return c.status == .pending
        case .failed: return c.status == .failed
        }
    }
    private func statusMatches(_ f: Flag) -> Bool {
        switch store.statusFilter {
        case .all: return true
        case .completed: return f.status == .completed
        case .pending: return f.status == .pending
        case .failed: return f.status == .failed
        }
    }
    private func flagSort(_ a: Flag, _ b: Flag) -> Bool {
        if a.status == .pending && b.status != .pending { return true }
        if a.status != .pending && b.status == .pending { return false }
        if a.status == .pending { return a.dueEpochDay < b.dueEpochDay }
        return (a.settledAt ?? 0) > (b.settledAt ?? 0)
    }

    private func idBind(_ binding: Binding<String?>) -> Binding<Ident?> {
        Binding(
            get: { binding.wrappedValue.map { Ident(id: $0) } },
            set: { binding.wrappedValue = $0?.id }
        )
    }

    /// 上架截图：按 `-FFScreen` 直接打开对应界面（仅演示包）。
    #if ENABLE_DEMO_SEED
    private func applyDemoNav() {
        guard let screen = DemoNav.consume() else { return }
        switch screen {
        case "create": showCreate = true
        case "date": showCreate = true          // 二级弹窗由 CreateFlagScreen.onAppear 依 DemoNav.openDatePicker 弹出
        case "wall": showWall = true
        case "period": showPeriodPicker = true
        case "detail": detailId = "d2"          // 进行中、未到期 → 详情（去验收 / 放弃）
        case "accept": acceptId = "d1"          // 今天到期 → 验收对话框
        case "card": cardId = "d5"              // 已兑现 → 结果卡
        case "checkin": challengeId = "c1"      // 进行中挑战 → 打卡页
        case "challengeCard": challengeCardId = "c2"  // 已兑现挑战 → 挑战结果卡
        default: break
        }
    }
    #endif
}

private struct Ident: Identifiable { let id: String }
