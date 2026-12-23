import SwiftUI
import UIKit

/// 打卡面板。到期按 80% 判定，提前结束只记翻车。
struct ChallengeCheckInView: View {
    @EnvironmentObject private var store: FlagFlipStore
    let challengeId: String
    var onClose: () -> Void
    @State private var confirmEarly: Bool?
    @State private var showCard = false

    private var challenge: Challenge? { store.challenges.first { $0.id == challengeId } }

    var body: some View {
        VStack(spacing: 0) {
            FFSheetHeader(title: challenge?.title ?? L10n.t("wall_tag_challenge"), onClose: onClose)
            if let c = challenge {
                ScrollView {
                    checkInPanel(c)
                }
            } else {
                VStack(spacing: 12) {
                    Text(L10n.t("challenge_missing")).font(.system(size: 14)).foregroundColor(FFTheme.subText)
                    Button(L10n.t("challenge_back_home")) { onClose() }
                        .font(.system(size: 13)).foregroundColor(FFTheme.text)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .ffSheetCanvas()
        .onAppear { store.closeExpiredChallenges() }
        .overlay {
            if let c = challenge, let early = confirmEarly {
                let pct = ChallengeVerdict.percent(done: c.doneCount, total: c.totalDays)
                let passed = ChallengeVerdict.passed(done: c.doneCount, total: c.totalDays, early: early)
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea()
                    VStack(spacing: 8) {
                        Text(L10n.t("challenge_settle_title")).font(.system(size: 16, weight: .heavy))
                        Text(L10n.tf("challenge_settle_rate", c.doneCount, c.totalDays, pct))
                            .font(.system(size: 14)).foregroundColor(FFTheme.subText)
                        Text(early ? L10n.t("challenge_settle_fail_early") : (passed ? L10n.t("challenge_settle_pass") : L10n.t("challenge_settle_fail_rate")))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(passed ? FFTheme.success : FFTheme.fail)
                            .multilineTextAlignment(.center)
                        Button(L10n.t("challenge_settle_confirm")) {
                            store.settleChallenge(challengeId: c.id, early: early)
                            confirmEarly = nil
                            showCard = true
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(FFTheme.primary)
                        .cornerRadius(10)
                        .padding(.top, 8)
                        Button(L10n.t("challenge_settle_cancel")) { confirmEarly = nil }
                            .font(.system(size: 14)).foregroundColor(FFTheme.subText)
                            .padding(.top, 4)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .ffPopupCard()
                    .padding(24)
                }
            }
        }
        .sheet(isPresented: $showCard) {
            ChallengeCardView(challengeId: challengeId, onClose: {
                showCard = false
                onClose()
            })
            .environmentObject(store)
            .environment(\.colorScheme, .light)
            #if ENABLE_DEMO_SEED
            .demoNoChrome()
            #endif
        }
    }

    private func checkInPanel(_ c: Challenge) -> some View {
        let today = DayHelper.epochDay()
        let checked = c.isCheckedIn(today)
        let due = c.isDue(today)
        let pct = ChallengeVerdict.percent(done: c.doneCount, total: c.totalDays)
        let ratePass = ChallengeVerdict.ratePassed(done: c.doneCount, total: c.totalDays)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 20) {
                statBlock("\(c.doneCount)", L10n.tf("challenge_stat_done", c.totalDays))
                statBlock("\(pct)%", L10n.t("challenge_stat_rate"))
                statBlock("\(c.longestStreak())", L10n.t("challenge_stat_streak"))
            }
            if due {
                Text(L10n.tf(ratePass ? "challenge_due_preview_pass" : "challenge_due_preview_fail", c.doneCount, c.totalDays, pct))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(ratePass ? FFTheme.success : FFTheme.fail)
            } else if c.status == .pending {
                Text(L10n.t("challenge_early_hint")).font(.system(size: 13)).foregroundColor(FFTheme.subText)
            }
            ChallengeGridView(
                checkins: Set(c.checkinDays),
                total: c.totalDays,
                start: c.startEpochDay,
                today: today,
                style: challengeGridStyle(c.id)
            )
            Button(checked ? L10n.t("challenge_checked_today") : L10n.t("challenge_checkin")) {
                store.checkIn(challengeId: c.id)
            }
            .disabled(c.status != .pending || checked)
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(checked ? FFTheme.success : FFTheme.primary)
            .cornerRadius(10)
            if c.status == .pending {
                Button(due ? L10n.t("challenge_settle_now") : L10n.t("challenge_end_early")) {
                    confirmEarly = !due
                }
                .buttonStyle(.plain)
                .foregroundColor(due && ratePass ? FFTheme.success : FFTheme.fail)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(FFTheme.lineStrong))
            }
        }
        .padding(16)
    }

    private func statBlock(_ value: String, _ cap: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 20, weight: .heavy)).foregroundColor(FFTheme.text)
            Text(cap).font(.system(size: 11, weight: .medium)).foregroundColor(FFTheme.subText)
        }
    }
}

/// 挑战图：结果卡和版图两面，关闭是按钮。
struct ChallengeCardView: View {
    @EnvironmentObject private var store: FlagFlipStore
    let challengeId: String
    var onClose: () -> Void
    @State private var showGrid = false

    private var challenge: Challenge? { store.challenges.first { $0.id == challengeId } }

    var body: some View {
        VStack(spacing: 12) {
            FFSheetHeader(title: L10n.t("wall_filter_challenge"), onClose: onClose)
            if let c = challenge {
                HStack {
                    Text(L10n.t(showGrid ? "challenge_face_grid" : "challenge_face_result"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(showGrid ? FFTheme.success : FFTheme.subText)
                    Spacer()
                    Button(L10n.t(showGrid ? "challenge_show_result" : "challenge_show_grid")) {
                        showGrid.toggle()
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(FFTheme.primary)
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                if showGrid {
                    challengeGridFace(c)
                        .padding(.horizontal, 16)
                } else {
                    Image(uiImage: CardRenderer.challengePreview(c))
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: 420)
                        .cornerRadius(14)
                        .padding(.horizontal, 16)
                }
                HStack(spacing: 8) {
                    cardAction(L10n.t("card_copy"), FFTheme.primary) {
                        UIPasteboard.general.string = challengeCaption(c)
                    }
                    cardAction(L10n.t("card_share"), FFTheme.primary) { shareChallenge(c) }
                    cardAction(L10n.t("card_save"), FFTheme.text) { saveChallenge(c) }
                }
                .padding(.horizontal, 16)
                Button(action: onClose) {
                    Text(L10n.t("card_close"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(FFTheme.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(FFTheme.lineStrong))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
            } else {
                Text(L10n.t("card_missing"))
            }
            Spacer(minLength: 0)
        }
        .ffSheetCanvas()
    }

    private func challengeGridFace(_ c: Challenge) -> some View {
        let today = DayHelper.epochDay()
        let pct = ChallengeVerdict.percent(done: c.doneCount, total: c.totalDays)
        let settled = c.settledAt.map { dateParts(millis: $0) }
        let settledText = settled.map { L10n.tf("wall_cell_date", $0.0, $0.1) } ?? ""
        return VStack(spacing: 8) {
            Text("FlagFlip").font(.system(size: 20, weight: .heavy)).foregroundColor(FFTheme.text)
            Text(L10n.t("challenge_grid_hint")).font(.system(size: 12)).foregroundColor(FFTheme.subText)
            Text(L10n.t("challenge_done_label")).font(.system(size: 12)).foregroundColor(FFTheme.subText)
            Text(L10n.tf("challenge_progress_fmt", c.doneCount, c.totalDays))
                .font(.system(size: 28, weight: .heavy))
                .foregroundColor(c.status == .completed ? FFTheme.success : FFTheme.fail)
            Text(L10n.tf("challenge_rate_line", pct, c.longestStreak()))
                .font(.system(size: 14))
                .foregroundColor(FFTheme.subText)
            Text(c.status == .pending ? L10n.t("status_pending") : L10n.tf("challenge_settled_line", settledText))
                .font(.system(size: 12))
                .foregroundColor(FFTheme.subText)
            ChallengeGridView(
                checkins: Set(c.checkinDays),
                total: c.totalDays,
                start: c.startEpochDay,
                today: today,
                style: challengeGridStyle(c.id)
            )
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(FFTheme.lineStrong)
        .cornerRadius(14)
    }

    private func dateParts(millis: Double) -> (Int, Int) {
        let date = Date(timeIntervalSince1970: millis / 1000)
        let parts = Calendar.current.dateComponents([.month, .day], from: date)
        return (parts.month ?? 0, parts.day ?? 0)
    }

    private func cardAction(_ title: String, _ color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(color)
                .cornerRadius(10)
        }
        .buttonStyle(.plain)
    }

    private func challengeCaption(_ c: Challenge) -> String {
        let kept = c.status == .completed
        let big = L10n.t(kept ? "challenge_big_pass" : (c.failReason == "提前结束" ? "challenge_big_early" : "challenge_big_short"))
        return L10n.tf("copy_build", big, c.title, ChallengeCopyText.displayLine(c))
    }

    private func shareChallenge(_ c: Challenge) {
        let files = CardRenderer.challengePngFiles(c)
        guard let vc = UIApplication.shared.topViewController() else { return }
        let activity = UIActivityViewController(activityItems: [files.0, challengeCaption(c)], applicationActivities: nil)
        vc.present(activity, animated: true)
    }

    private func saveChallenge(_ c: Challenge) {
        let files = CardRenderer.challengePngFiles(c)
        ShareHelper.saveToGallery(portrait: files.0, square: files.1) { _ in }
    }
}

/// 进度条样式按挑战 id 哈希固定，同一条挑战在各页面用同一种。
func challengeProgressStyle(_ id: String) -> Int {
    let m = kotlinHashRaw(id) % 5
    return Int(m < 0 ? m + 5 : m)
}

/// 打卡格和进度条错开哈希，同一条挑战固定一种格子。
func challengeGridStyle(_ id: String) -> Int {
    let shifted = Int32(bitPattern: UInt32(bitPattern: kotlinHashRaw(id)) >> 3)
    let m = shifted % 5
    return Int(m < 0 ? m + 5 : m)
}

private func kotlinHashRaw(_ id: String) -> Int32 {
    var h: Int32 = 0
    for unit in id.utf16 {
        h = h &* 31 &+ Int32(unit)
    }
    return h
}

/// 五种进度条：胶囊、分段块、圆头滑块、刻度尺、百分比轨道。
struct ChallengeProgressBar: View {
    let pct: Int
    let color: Color
    let style: Int

    private var safe: Int { min(100, max(0, pct)) }
    private var fraction: CGFloat { CGFloat(safe) / 100 }

    var body: some View {
        switch style {
        case 1: blocks
        case 2: knob
        case 3: ticks
        case 4: meter
        default: capsule
        }
    }

    private var capsule: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.14))
                Capsule().fill(color).frame(width: geo.size.width * fraction)
            }
        }
        .frame(height: 6)
    }

    private var blocks: some View {
        let n = 12
        let filled = safe == 0 ? 0 : min(n, max(1, (safe * n + 99) / 100))
        return HStack(alignment: .center, spacing: 3) {
            ForEach(0..<n, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(i < filled ? color : color.opacity(0.14))
                    .frame(height: i < filled ? 10 : 6)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var knob: some View {
        GeometryReader { geo in
            let travel = max(0, geo.size.width - 14)
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.14)).frame(height: 8)
                Capsule().fill(color).frame(width: max(0, geo.size.width * fraction), height: 8)
                Circle()
                    .fill(Color.white)
                    .overlay(Circle().stroke(color, lineWidth: 2))
                    .frame(width: 14, height: 14)
                    .offset(x: travel * fraction)
            }
        }
        .frame(height: 16)
    }

    private var ticks: some View {
        let n = 16
        let filled = safe == 0 ? 0 : min(n, max(1, (safe * n + 99) / 100))
        return HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<n, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(i < filled ? color : color.opacity(0.14))
                    .frame(height: i < filled ? 14 : 6)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 14)
    }

    private var meter: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).fill(color.opacity(0.14))
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 8)
                    .fill(color)
                    .frame(width: geo.size.width * fraction)
            }
            Text("\(safe)%")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(safe >= 50 ? .white : FFTheme.text)
        }
        .frame(height: 22)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(color.opacity(0.45), lineWidth: 1))
    }
}

/// 打卡格：从开始日到结束日一天一格。缺卡留空，不把后面的打卡往前挤。
struct ChallengeGridView: View {
    let checkins: Set<Int>
    let total: Int
    let start: Int
    let today: Int
    var style: Int = 0

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(0..<max(total, 0), id: \.self) { i in
                    cell(i)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .background(FFTheme.line.opacity(0.35))
        .cornerRadius(14)
    }

    private func cell(_ i: Int) -> some View {
        let epoch = start + i
        let done = checkins.contains(epoch)
        let isToday = epoch == today && !done
        let isMissed = epoch < today && !done
        let isFuture = epoch > today
        return mark(done: done, isToday: isToday, isMissed: isMissed, isFuture: isFuture)
            .frame(width: 12, height: 12)
    }

    @ViewBuilder
    private func mark(done: Bool, isToday: Bool, isMissed: Bool, isFuture: Bool) -> some View {
        let fill = done ? (style == 2 ? FFTheme.accent : FFTheme.primary) : Color.clear
        let stroke: Color = {
            if done { return .clear }
            if isToday { return FFTheme.primary }
            if isMissed { return FFTheme.text.opacity(0.45) }
            if isFuture { return FFTheme.text.opacity(0.18) }
            return .clear
        }()
        let width: CGFloat = (isToday || isMissed) ? 1.5 : 1
        ZStack {
            switch style {
            case 1, 4:
                Circle().fill(fill)
                Circle().stroke(stroke, lineWidth: done ? 0 : width)
            case 2:
                RoundedRectangle(cornerRadius: 1)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 1)
                            .stroke(stroke, lineWidth: done ? 0 : width)
                    )
                    .frame(width: 6, height: 6)
                    .rotationEffect(.degrees(45))
            default:
                RoundedRectangle(cornerRadius: style == 3 ? 1 : 2).fill(fill)
                RoundedRectangle(cornerRadius: style == 3 ? 1 : 2).stroke(stroke, lineWidth: done ? 0 : width)
            }
            if done && style == 3 {
                Circle().fill(Color.white).frame(width: 3, height: 3)
            } else if isToday {
                Circle().fill(FFTheme.primary).frame(width: 3, height: 3)
            }
        }
    }
}

/// 固定结果印：兑现对勾，翻车叉。
private struct OutcomeSeal: View {
    let kept: Bool
    var body: some View {
        ZStack {
            Circle().fill(Color.white.opacity(0.18))
            Circle().stroke(Color.white, lineWidth: 3)
            Circle().stroke(Color.white, lineWidth: 1.5).padding(8)
            OutcomeMark(kept: kept)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                .padding(18)
        }
    }
}

private func localizedChallengeReason(_ raw: String) -> String {
    switch raw {
    case "提前结束": return L10n.t("challenge_big_early")
    case "打卡率未达 80%": return L10n.t("challenge_big_short")
    default: return raw
    }
}

private struct OutcomeMark: Shape {
    let kept: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        if kept {
            p.move(to: CGPoint(x: rect.minX + rect.width * 0.08, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY - rect.height * 0.08))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.08))
        } else {
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            p.move(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        }
        return p
    }
}
