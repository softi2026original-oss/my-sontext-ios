import UIKit
import AVFoundation

final class Music: NSObject, AVAudioPlayerDelegate {
    static let shared = Music()
    static let changed = Notification.Name("MySonText.music.changed")
    private let index = AssetIndex<Track>(AppFiles.audio.appendingPathComponent("index.json"))
    private let session = AVAudioSession.sharedInstance()
    private var player: AVAudioPlayer?
    private var shouldResume = false
    private(set) var chosen:UUID?
    private(set) var repeats = false
    private(set) var error: String?
    var tracks:[Track] { index.entries }
    var selected:Track? { tracks.first { $0.id == chosen } }
    var playing:Bool { player?.isPlaying == true }
    var damaged:Bool { index.damaged }
    private override init(){
        super.init()
        let center = NotificationCenter.default
        center.addObserver(self,selector:#selector(volumeChanged),name:Preferences.changed,object:Preferences.shared)
        center.addObserver(self,selector:#selector(interrupted(_:)),name:AVAudioSession.interruptionNotification,object:session)
        center.addObserver(self,selector:#selector(routeChanged(_:)),name:AVAudioSession.routeChangeNotification,object:session)
    }
    private func signal(){ NotificationCenter.default.post(name:Self.changed,object:self) }
    static func stage(_ picked:URL) throws -> (Track,URL) {
        let id = UUID(), copy = try StoredMedia.ingest(picked,as:id,to:AppFiles.audio,allowed:StoredMedia.audioTypes)
        do {
            guard let audio = try? AVAudioPlayer(contentsOf:copy.path),audio.duration.isFinite,audio.duration > 0 else { throw MediaError.unplayable }
            let title = picked.deletingPathExtension().lastPathComponent.trimmingCharacters(in:.whitespacesAndNewlines)
            return (Track(id:id,title:title.isEmpty ? "Аудиозапись" : title,suffix:copy.suffix,digest:copy.digest,length:audio.duration),copy.path)
        } catch {try? FileManager.default.removeItem(at:copy.path); throw error}
    }
    @discardableResult
    func retain(_ track:Track, _ file:URL, reuseExisting:Bool = false) throws -> Track {
        guard let staged = StoredMedia.place(track.id,track.suffix,AppFiles.audio,allowed:StoredMedia.audioTypes),
              staged.standardizedFileURL == file.standardizedFileURL,
              !index.entries.contains(where: { $0.id == track.id }) else { throw MediaError.unplayable }
        do {
            if let existing = index.entries.first(where: { $0.digest == track.digest }),
               let existingURL = StoredMedia.place(existing.id,existing.suffix,AppFiles.audio,allowed:StoredMedia.audioTypes),
               FileManager.default.fileExists(atPath:existingURL.path) {
                guard reuseExisting else { throw MediaError.duplicate }
                try? FileManager.default.removeItem(at:staged)
                return existing
            }
            try index.addNewest(track); error = nil; signal(); return track
        } catch {try? FileManager.default.removeItem(at:staged); throw error}
    }
    func remove(_ id:UUID, referenced:Bool) throws {
        guard !referenced else {
            throw NSError(domain:"MySonText.Music",code:1,userInfo:[
                NSLocalizedDescriptionKey:"Трек прикреплён к записи или список записей недоступен. Сначала открепи его от всех записей."
            ])
        }
        guard let track = try index.remove(where:{$0.id == id}) else { return }
        if chosen == id {
            player?.delegate = nil; player?.stop(); player = nil
            chosen = nil; repeats = false; shouldResume = false; wantedPlayback = false
            try? session.setActive(false,options:.notifyOthersOnDeactivation)
        }
        error = nil
        defer { signal() }
        if let url = StoredMedia.place(id,track.suffix,AppFiles.audio,allowed:StoredMedia.audioTypes),
           FileManager.default.fileExists(atPath:url.path) { try FileManager.default.removeItem(at:url) }
    }
    func toggleTrack(_ id:UUID) {
        if chosen == id && playing { pause() } else { play(id) }
    }
    func play(_ id:UUID, restart:Bool = false){
        error = nil
        do {
            let item:AVAudioPlayer
            let changed = id != chosen
            if !changed,let existing = player {
                if existing.isPlaying && !restart { return }
                if restart || existing.currentTime >= existing.duration - 0.02 { existing.currentTime = 0 }
                item = existing
            } else {
                guard let track = tracks.first(where:{$0.id == id}),
                      let url = StoredMedia.place(track.id,track.suffix,AppFiles.audio,allowed:StoredMedia.audioTypes),
                      FileManager.default.fileExists(atPath:url.path) else { throw MediaError.missing }
                do { item = try AVAudioPlayer(contentsOf:url) } catch { throw MediaError.unplayable }
            }
            try session.setCategory(.playback,mode:.default,options:[])
            try session.setActive(true)
            if item !== player { player?.stop() }
            if changed { repeats = false }
            chosen = id; player = item; item.delegate = self
            item.numberOfLoops = repeats ? -1 : 0; item.volume = Float(Preferences.shared.value.volume)
            if !item.play() { throw MediaError.unplayable }
            shouldResume = false; wantedPlayback = true
        } catch {
            self.error = error.localizedDescription
            if !playing { wantedPlayback = false; try? session.setActive(false,options:.notifyOthersOnDeactivation) }
        }
        signal()
    }
    func toggle(){
        if playing { pause() }
        else if let id = chosen ?? tracks.first?.id { play(id) }
    }
    func pause(){
        shouldResume = false; wantedPlayback = false; error = nil
        player?.pause(); try? session.setActive(false,options:.notifyOthersOnDeactivation)
        signal()
    }
    func next(){
        guard let id = PlaybackOrder.next(chosen,in:tracks.map(\.id),wrapping:true) else { return }
        play(id,restart:true)
    }
    func toggleRepeat(){
        guard chosen != nil else { return }
        repeats.toggle(); player?.numberOfLoops = repeats ? -1 : 0; signal()
    }
    @objc private func volumeChanged(){ player?.volume = Float(Preferences.shared.value.volume) }
    @objc private func interrupted(_ note:Notification){
        guard let code = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? NSNumber)?.uintValue,
              let type = AVAudioSession.InterruptionType(rawValue:code) else { return }
        let options = (note.userInfo?[AVAudioSessionInterruptionOptionKey] as? NSNumber)?.uintValue ?? 0
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if type == .began {
                self.shouldResume = self.chosen != nil && self.wantedPlayback
                self.player?.pause(); self.signal()
            } else if self.shouldResume {
                self.shouldResume = false
                if AVAudioSession.InterruptionOptions(rawValue:options).contains(.shouldResume),
                   let id = self.chosen { self.play(id) }
                else { self.signal() }
            }
        }
    }
    // isPlaying may already be false when an interruption reaches the app.
    private var wantedPlayback = false
    @objc private func routeChanged(_ notification:Notification){
        guard let code = (notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? NSNumber)?.uintValue,
              AVAudioSession.RouteChangeReason(rawValue:code) == .oldDeviceUnavailable else { return }
        DispatchQueue.main.async { [weak self] in self?.pause() }
    }
    func audioPlayerDidFinishPlaying(_ finished:AVAudioPlayer,successfully flag:Bool) {
        DispatchQueue.main.async { [weak self,weak finished] in
            guard let self = self,let finished = finished,finished === self.player else {return}
            self.wantedPlayback = false
            if flag,let next = PlaybackOrder.next(self.chosen,in:self.tracks.map(\.id),wrapping:false) {
                self.play(next); return
            }
            finished.currentTime = 0
            if !flag { self.error = MediaError.unplayable.localizedDescription }
            try? self.session.setActive(false,options:.notifyOthersOnDeactivation)
            self.signal()
        }
    }
    func audioPlayerDecodeErrorDidOccur(_ broken:AVAudioPlayer,error:Error?){
        audioPlayerDidFinishPlaying(broken,successfully:false)
    }
}