import AVFoundation

/// Plays a full-surah recitation (Mishary Alafasy) streamed from the AlQuran Cloud CDN.
final class AudioPlayer: ObservableObject {
    @Published private(set) var isPlaying = false
    @Published private(set) var currentSurah: Int?

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?

    func toggle(surah: Int) {
        if currentSurah == surah, let player = player {
            if isPlaying {
                player.pause()
                isPlaying = false
            } else {
                player.play()
                isPlaying = true
            }
            return
        }
        start(surah: surah)
    }

    private func start(surah: Int) {
        stop()
        guard let url = URL(string: "https://cdn.islamic.network/quran/audio-surah/128/ar.alafasy/\(surah).mp3") else { return }

        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)

        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        player = newPlayer
        currentSurah = surah

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.stop()
        }

        newPlayer.play()
        isPlaying = true
    }

    func stop() {
        player?.pause()
        player = nil
        if let observer = endObserver {
            NotificationCenter.default.removeObserver(observer)
            endObserver = nil
        }
        isPlaying = false
        currentSurah = nil
    }
}
