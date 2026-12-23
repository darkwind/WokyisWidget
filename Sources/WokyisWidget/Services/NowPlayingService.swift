import AppKit
import Foundation
import Observation

enum MediaSourceApp: String, Sendable {
    case spotify = "Spotify"
    case appleMusic = "Apple Music"
    case system = "System Media"
    case none = "대기 중"
}

struct NowPlayingTrack: Equatable, Sendable {
    let title: String
    let artist: String
    let album: String
    let duration: Double
    let position: Double
    let isPlaying: Bool
    let source: MediaSourceApp
    let artworkURL: String?
    let artworkBase64: String?

    var trackKey: String {
        "\(source.rawValue)|\(title)|\(artist)|\(album)"
    }
}

@MainActor
@Observable
final class NowPlayingService {
    var track: NowPlayingTrack?
    var artwork: NSImage?
    var displayPosition: Double = 0

    private var pollTask: Task<Void, Never>?
    private var tickTask: Task<Void, Never>?
    private var lastArtworkKey: String?
    private var artworkCache: [String: NSImage] = [:]
    private let mediaControlPath: String?

    init() {
        let candidates = ["/opt/homebrew/bin/media-control", "/usr/local/bin/media-control"]
        self.mediaControlPath = candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    var isPlaying: Bool {
        track?.isPlaying ?? false
    }

    func start() {
        guard pollTask == nil else { return }

        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.pollOnce()
                try? await Task.sleep(for: .milliseconds(1500))
            }
        }

        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                if let current = self.track, current.isPlaying, current.duration > 0 {
                    self.displayPosition = min(current.duration, self.displayPosition + 0.25)
                }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        tickTask?.cancel()
        pollTask = nil
        tickTask = nil
    }

    func togglePlayPause() {
        let source = track?.source ?? .none
        let mcPath = mediaControlPath
        Task.detached {
            if let mcPath {
                _ = Self.runProcess(mcPath, args: ["toggle-play-pause"])
            } else if source == .spotify {
                _ = Self.runAppleScript("tell application \"Spotify\" to playpause")
            } else if source == .appleMusic {
                _ = Self.runAppleScript("tell application \"Music\" to playpause")
            }
        }
    }

    func nextTrack() {
        let source = track?.source ?? .none
        let mcPath = mediaControlPath
        Task.detached {
            if let mcPath {
                _ = Self.runProcess(mcPath, args: ["next-track"])
            } else if source == .spotify {
                _ = Self.runAppleScript("tell application \"Spotify\" to next track")
            } else if source == .appleMusic {
                _ = Self.runAppleScript("tell application \"Music\" to next track")
            }
        }
    }

    func previousTrack() {
        let source = track?.source ?? .none
        let mcPath = mediaControlPath
        Task.detached {
            if let mcPath {
                _ = Self.runProcess(mcPath, args: ["previous-track"])
            } else if source == .spotify {
                _ = Self.runAppleScript("tell application \"Spotify\" to previous track")
            } else if source == .appleMusic {
                _ = Self.runAppleScript("tell application \"Music\" to previous track")
            }
        }
    }

    private func pollOnce() async {
        let runningBundleIDs = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        let spotifyRunning = runningBundleIDs.contains("com.spotify.client")
        let musicRunning = runningBundleIDs.contains("com.apple.Music")
        let mcPath = mediaControlPath

        let fetched: NowPlayingTrack? = await Task.detached(priority: .utility) {
            if let mcPath, let mcTrack = Self.queryMediaControl(path: mcPath) {
                return mcTrack
            }

            var spotifyTrack: NowPlayingTrack?
            if spotifyRunning {
                spotifyTrack = Self.querySpotify()
                if spotifyTrack?.isPlaying == true {
                    return spotifyTrack
                }
            }

            var musicTrack: NowPlayingTrack?
            if musicRunning {
                musicTrack = Self.queryAppleMusic()
                if musicTrack?.isPlaying == true {
                    return musicTrack
                }
            }

            return spotifyTrack ?? musicTrack
        }.value

        self.track = fetched
        if let fetched {
            self.displayPosition = fetched.position
            await loadArtworkIfNeeded(for: fetched)
        } else {
            self.displayPosition = 0
            self.artwork = nil
            self.lastArtworkKey = nil
        }
    }

    private func loadArtworkIfNeeded(for track: NowPlayingTrack) async {
        let key = track.trackKey
        if key == lastArtworkKey && artwork != nil {
            return
        }
        lastArtworkKey = key

        if let cached = artworkCache[key] {
            self.artwork = cached
            return
        }

        if let b64 = track.artworkBase64,
           let data = Data(base64Encoded: b64),
           let image = NSImage(data: data) {
            cacheArtwork(image, for: key)
            return
        }

        if let urlStr = track.artworkURL, let url = URL(string: urlStr) {
            if let (data, _) = try? await URLSession.shared.data(from: url),
               let image = NSImage(data: data) {
                cacheArtwork(image, for: key)
                return
            }
        }

        // Fallback: iTunes Search API for crisp album art (works great for Apple Music / generic tracks)
        if let image = await Self.fetchITunesArtwork(title: track.title, artist: track.artist) {
            cacheArtwork(image, for: key)
        } else {
            self.artwork = nil
        }
    }

    private func cacheArtwork(_ image: NSImage, for key: String) {
        if artworkCache.count > 24 {
            artworkCache.removeAll()
        }
        artworkCache[key] = image
        if lastArtworkKey == key {
            self.artwork = image
        }
    }

    nonisolated private static func querySpotify() -> NowPlayingTrack? {
        let script = """
        tell application "Spotify"
            if player state is stopped then return ""
            set st to (player state as string)
            set trName to name of current track
            set trArtist to artist of current track
            set trAlbum to album of current track
            set trDur to (duration of current track) / 1000
            set trPos to player position
            set trArt to artwork url of current track
            return st & "|||" & trName & "|||" & trArtist & "|||" & trAlbum & "|||" & trDur & "|||" & trPos & "|||" & trArt
        end tell
        """
        guard let output = runAppleScript(script), !output.isEmpty else { return nil }
        let parts = output.components(separatedBy: "|||")
        guard parts.count >= 6 else { return nil }
        let isPlaying = parts[0].lowercased().contains("playing")
        let title = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }
        return NowPlayingTrack(
            title: title,
            artist: parts[2].trimmingCharacters(in: .whitespacesAndNewlines),
            album: parts[3].trimmingCharacters(in: .whitespacesAndNewlines),
            duration: Double(parts[4].replacingOccurrences(of: ",", with: ".")) ?? 0,
            position: Double(parts[5].replacingOccurrences(of: ",", with: ".")) ?? 0,
            isPlaying: isPlaying,
            source: .spotify,
            artworkURL: parts.count >= 7 ? parts[6].trimmingCharacters(in: .whitespacesAndNewlines) : nil,
            artworkBase64: nil
        )
    }

    nonisolated private static func queryAppleMusic() -> NowPlayingTrack? {
        let script = """
        tell application "Music"
            if player state is stopped then return ""
            set st to (player state as string)
            set trName to name of current track
            set trArtist to artist of current track
            set trAlbum to album of current track
            set trDur to duration of current track
            set trPos to player position
            return st & "|||" & trName & "|||" & trArtist & "|||" & trAlbum & "|||" & trDur & "|||" & trPos
        end tell
        """
        guard let output = runAppleScript(script), !output.isEmpty else { return nil }
        let parts = output.components(separatedBy: "|||")
        guard parts.count >= 6 else { return nil }
        let isPlaying = parts[0].lowercased().contains("playing")
        let title = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }
        return NowPlayingTrack(
            title: title,
            artist: parts[2].trimmingCharacters(in: .whitespacesAndNewlines),
            album: parts[3].trimmingCharacters(in: .whitespacesAndNewlines),
            duration: Double(parts[4].replacingOccurrences(of: ",", with: ".")) ?? 0,
            position: Double(parts[5].replacingOccurrences(of: ",", with: ".")) ?? 0,
            isPlaying: isPlaying,
            source: .appleMusic,
            artworkURL: nil,
            artworkBase64: nil
        )
    }

    nonisolated private static func queryMediaControl(path: String) -> NowPlayingTrack? {
        guard let output = runProcess(path, args: ["get"]),
              let data = output.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let title = json["title"] as? String, !title.isEmpty else {
            return nil
        }

        let artist = (json["artist"] as? String) ?? ""
        let album = (json["album"] as? String) ?? ""
        let duration = (json["duration"] as? Double) ?? 0
        let elapsed = (json["elapsedTime"] as? Double) ?? 0
        let isPlaying = (json["playing"] as? Bool) ?? ((json["playbackRate"] as? Double ?? 0) > 0)
        let bundle = (json["bundleIdentifier"] as? String) ?? ""
        let artB64 = json["artworkData"] as? String

        let source: MediaSourceApp
        if bundle.contains("spotify") {
            source = .spotify
        } else if bundle.contains("Music") {
            source = .appleMusic
        } else {
            source = .system
        }

        return NowPlayingTrack(
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            position: elapsed,
            isPlaying: isPlaying,
            source: source,
            artworkURL: nil,
            artworkBase64: artB64
        )
    }

    nonisolated private static func runAppleScript(_ source: String) -> String? {
        runProcess("/usr/bin/osascript", args: ["-e", source])
    }

    nonisolated private static func runProcess(_ launchPath: String, args: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }

    private static func fetchITunesArtwork(title: String, artist: String) async -> NSImage? {
        let query = "\(artist) \(title)".trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty,
              let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://itunes.apple.com/search?term=\(encoded)&entity=song&limit=1") else {
            return nil
        }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            struct ITunesSearch: Decodable {
                struct Result: Decodable { let artworkUrl100: String? }
                let results: [Result]
            }
            let decoded = try JSONDecoder().decode(ITunesSearch.self, from: data)
            guard let rawUrl = decoded.results.first?.artworkUrl100 else { return nil }
            let hiRes = rawUrl.replacingOccurrences(of: "100x100bb", with: "600x600bb")
            guard let artURL = URL(string: hiRes) else { return nil }
            let (imgData, _) = try await URLSession.shared.data(from: artURL)
            return NSImage(data: imgData)
        } catch {
            return nil
        }
    }

    static func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        let m = total / 60
        let s = total % 60
        return String(format: "%d:%02d", m, s)
    }
}
