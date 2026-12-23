import UIKit
import Photos

/// 分享 / 剪贴板 / 存相册。
enum ShareHelper {
    static func copyToClipboard(_ text: String) {
        UIPasteboard.general.string = text
    }

    static func shareCard(from vc: UIViewController?, flag: Flag, portraitURL: URL) {
        guard let vc else { return }
        var items: [Any] = [portraitURL]
        items.append(CardCopyText.build(flag))
        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let pop = activity.popoverPresentationController {
            pop.sourceView = vc.view
            pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.maxY - 40, width: 1, height: 1)
        }
        vc.present(activity, animated: true)
    }

    /// 竖版 + 方版写入系统相册，返回成功张数。
    static func saveToGallery(portrait: URL, square: URL, completion: @escaping (Int) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async { completion(0) }
                return
            }
            var ok = 0
            let group = DispatchGroup()
            for url in [portrait, square] {
                group.enter()
                PHPhotoLibrary.shared().performChanges({
                    PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: url, options: nil)
                }) { success, _ in
                    if success { ok += 1 }
                    group.leave()
                }
            }
            group.notify(queue: .main) { completion(ok) }
        }
    }
}
