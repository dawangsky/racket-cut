import SwiftUI
import AVKit

struct VideoPlayerView: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true
        controller.videoGravity = .resizeAspect
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if uiViewController.player !== player {
            uiViewController.player = player
        }
    }
}

/// 主线程播放控制与进度；时间观察回调虽在 main queue，仍需显式回到 MainActor 以满足隔离检查。
@MainActor
@Observable
final class PlayerModel {
    let player: AVPlayer
    private var timeObserver: Any?
    var currentSeconds: Double = 0
    var durationSeconds: Double = 0

    init(url: URL) {
        let item = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: item)
        durationSeconds = 0
        // queue 指定为 .main，回调里用 assumeIsolated 更新 UI 状态
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            let seconds = CMTimeBridge.seconds(time)
            MainActor.assumeIsolated {
                self?.currentSeconds = seconds
            }
        }
        Task {
            if let duration = try? await item.asset.load(.duration) {
                self.durationSeconds = CMTimeBridge.seconds(duration)
            }
        }
    }

    func seek(to seconds: Double) {
        let t = CMTimeBridge.time(seconds)
        player.seek(to: t, toleranceBefore: .zero, toleranceAfter: .zero)
        currentSeconds = seconds
    }

    func tearDown() {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
        player.pause()
    }
}
