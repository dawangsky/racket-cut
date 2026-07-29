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
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.1, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            self?.currentSeconds = CMTimeBridge.seconds(time)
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
