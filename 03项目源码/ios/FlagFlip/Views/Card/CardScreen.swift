import SwiftUI
import UIKit

/// 闭环卡片页：只留结果面。同月成就每张卡都一样，不再单开一面。
/// 变体按 flag.id 哈希锁定（无「换一套」）；大屏优先一屏装下，不强制滚动。
struct CardScreen: View {
    let flag: Flag
    var onClose: () -> Void

    @State private var toast: String?
    @State private var preview: UIImage?

    var body: some View {
        GeometryReader { geo in
            let chrome: CGFloat = 56 + 100 + 56 + 48
            let availH = max(180, geo.size.height - chrome)
            let availW = geo.size.width - 32
            let cardH = min(availH, availW * (16.0 / 9.0))
            let cardW = min(availW, cardH * (9.0 / 16.0))

            VStack(spacing: 10) {
                FFSheetHeader(title: L10n.t("card_title"), onClose: onClose)

                Group {
                    if let preview {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFit()
                            .frame(width: cardW, height: cardH)
                            .cornerRadius(14)
                            .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                    } else {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(FFTheme.line)
                            .frame(width: cardW, height: cardH)
                    }
                }
                .frame(maxWidth: .infinity)

                Text(L10n.t("card_preview_hint"))
                    .font(.system(size: 11))
                    .foregroundColor(FFTheme.subText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)

                HStack(spacing: 8) {
                    actionBtn(L10n.t("card_copy"), FFTheme.text) {
                        ShareHelper.copyToClipboard(CardCopyText.build(flag))
                        toast = L10n.t("toast_copied")
                    }
                    actionBtn(L10n.t("card_share"), FFTheme.primary) { share() }
                    actionBtn(L10n.t("card_save"), FFTheme.accent) { save() }
                }
                .padding(.horizontal, 16)

                Button(action: onClose) {
                    Text(L10n.t("card_done"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(FFTheme.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(FFTheme.lineStrong)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .ffSheetCanvas()
        .onAppear { refreshPreview() }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast)
                    .font(.system(size: 13, weight: .semibold))
                    .padding(12)
                    .background(Color.black.opacity(0.82))
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .padding(.bottom, 28)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { self.toast = nil }
                    }
            }
        }
    }

    private func actionBtn(_ title: String, _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(color)
                .cornerRadius(10)
        }
        .buttonStyle(.plain)
    }

    private func refreshPreview() {
        preview = CardRenderer.previewImage(flag, square: false)
    }

    private func share() {
        let (p, _) = CardRenderer.renderPngFiles(flag)
        guard let vc = UIApplication.shared.topViewController() else {
            toast = L10n.t("toast_share_failed")
            return
        }
        ShareHelper.shareCard(from: vc, flag: flag, portraitURL: p)
    }

    private func save() {
        let (p, s) = CardRenderer.renderPngFiles(flag)
        ShareHelper.saveToGallery(portrait: p, square: s) { n in
            toast = n > 0 ? L10n.tf("toast_saved_gallery", n) : L10n.t("toast_save_failed")
        }
    }
}

/// 验收弹窗：居中白底圆角卡，非全屏 Sheet。
struct AcceptSheet: View {
    let flag: Flag
    var onAccept: (Bool, String?) -> Void
    var onCancel: () -> Void

    @State private var pickedFlip = false
    @State private var flipReason = ""

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(L10n.t("accept_kicker"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(FFTheme.subText)
                Text("「\(flag.title)」")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundColor(FFTheme.text)
                    .multilineTextAlignment(.center)
                Text(L10n.t("accept_prompt"))
                    .font(.system(size: 13))
                    .foregroundColor(FFTheme.subText)
            }

            HStack(spacing: 10) {
                Button { onAccept(true, nil) } label: {
                    Text(L10n.t("accept_kept"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(FFTheme.success)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)

                Button { pickedFlip = true } label: {
                    Text(L10n.t("accept_flipped"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(pickedFlip ? FFTheme.fail : FFTheme.fail.opacity(0.55))
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }

            if pickedFlip {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.t("accept_flip_reason_hint"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(FFTheme.subText)
                    FFOutlinedField(
                        placeholder: L10n.t("accept_fail_hint"),
                        text: $flipReason,
                        maxLen: 30,
                        accent: FFTheme.fail
                    )
                    HStack {
                        Spacer()
                        Text(L10n.tf("create_char_count", flipReason.count, 30))
                            .font(.system(size: 11))
                            .foregroundColor(FFTheme.subText)
                    }
                    Button {
                        onAccept(false, flipReason.isEmpty ? nil : String(flipReason.prefix(30)))
                    } label: {
                        Text(L10n.t("action_ok"))
                            .ffPrimaryButton(enabled: true, color: FFTheme.fail)
                    }
                    .buttonStyle(.plain)
                }
            }

            Button(action: onCancel) {
                Text(L10n.t("action_cancel"))
                    .font(.system(size: 13))
                    .foregroundColor(FFTheme.subText)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .ffPopupCard()
        .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
        .padding(.horizontal, 16)
        .environment(\.colorScheme, .light)
    }
}

extension UIApplication {
    func topViewController(base: UIViewController? = nil) -> UIViewController? {
        let base = base ?? connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
        if let nav = base as? UINavigationController { return topViewController(base: nav.visibleViewController) }
        if let tab = base as? UITabBarController { return topViewController(base: tab.selectedViewController) }
        if let presented = base?.presentedViewController { return topViewController(base: presented) }
        return base
    }
}
