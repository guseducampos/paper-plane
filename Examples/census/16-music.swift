import SwiftUI

struct Track: Identifiable {
    let id = UUID()
    let title: String
    let artist: String
    let duration: Double
}

struct ContentView: View {
    let tracks = [
        Track(title: "Sunrise", artist: "The Waves", duration: 215),
        Track(title: "Midnight", artist: "Neon", duration: 189),
        Track(title: "Drift", artist: "Lo-Fi Club", duration: 240)
    ]
    @State private var currentIndex = 0
    @State private var isPlaying = false
    @State private var progress = 0.0

    var track: Track { tracks[currentIndex] }

    func timeString(_ t: Double) -> String {
        let s = Int(t)
        return "\(s / 60):\(String(format: "%02d", s % 60))"
    }

    var body: some View {
        VStack(spacing: 24) {
            RoundedRectangle(cornerRadius: 24)
                .fill(.linearGradient(colors: [.pink, .orange], startPoint: .top, endPoint: .bottom))
                .frame(width: 260, height: 260)
                .overlay(Image(systemName: "music.note").font(.system(size: 80)).foregroundStyle(.white))
                .scaleEffect(isPlaying ? 1 : 0.9)
                .animation(.spring, value: isPlaying)
            VStack {
                Text(track.title).font(.title2).bold()
                Text(track.artist).foregroundStyle(.secondary)
            }
            VStack {
                Slider(value: $progress, in: 0...track.duration)
                HStack {
                    Text(timeString(progress))
                    Spacer()
                    Text(timeString(track.duration))
                }
                .font(.caption)
            }
            HStack(spacing: 40) {
                Button { currentIndex = (currentIndex + tracks.count - 1) % tracks.count; progress = 0 } label: {
                    Image(systemName: "backward.fill")
                }
                Button { isPlaying.toggle() } label: {
                    Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 64))
                }
                Button { currentIndex = (currentIndex + 1) % tracks.count; progress = 0 } label: {
                    Image(systemName: "forward.fill")
                }
            }
            .font(.title)
            .buttonStyle(.plain)
        }
        .padding()
    }
}
