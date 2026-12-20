import Foundation

enum Face: RawRepresentable, Codable, Hashable {
    typealias RawValue = String
    case manrope, literata, oswald, exo, rubik, imported(UUID)
    static let bundled: [Face] = [.manrope, .literata, .oswald, .exo, .rubik]
    init?(rawValue: String) {
        switch rawValue {
        case "manrope": self = .manrope
        case "literata": self = .literata
        case "oswald": self = .oswald
        case "exo": self = .exo
        case "rubik": self = .rubik
        default:
            guard rawValue.hasPrefix("imported:"), let id = UUID(uuidString: String(rawValue.dropFirst(9))) else { return nil }
            self = .imported(id)
        }
    }
    var rawValue: String {
        switch self {
        case .manrope: return "manrope"
        case .literata: return "literata"
        case .oswald: return "oswald"
        case .exo: return "exo"
        case .rubik: return "rubik"
        case .imported(let id): return "imported:" + id.uuidString
        }
    }
    init(from decoder: Decoder) throws { let c = try decoder.singleValueContainer(); self = Self(rawValue: try c.decode(String.self)) ?? .manrope }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
}

enum Hue: String, Codable, CaseIterable {
    case frost, mint, sky, amber, rose, lilac
    var title: String {
        switch self {
        case .frost: return "Снег"
        case .mint: return "Мята"
        case .sky: return "Лёд"
        case .amber: return "Янтарь"
        case .rose: return "Роза"
        case .lilac: return "Сирень"
        }
    }
}
enum Level: String, Codable { case text, heading }
struct Ink: Codable, Equatable { var face = Face.manrope; var hue = Hue.frost; var level = Level.text }
struct Span: Codable, Equatable { var location: Int; var length: Int; var style: Ink }
struct Lyrics: Codable, Equatable { var text = ""; var spans: [Span] = [] }
struct Song: Identifiable, Codable, Equatable {
    var id = UUID(); var name: String; var composed: Date; var updated: Date; var saved = false; var lyrics = Lyrics()
}
enum DeviceRule {
    static func supported(_ identifier: String) -> Bool { identifier == "iPhone12,1" || identifier == "iPhone13,3" }
}
enum NotebookError: LocalizedError {
    case blocked, emptyName, missing
    var errorDescription: String? {
        switch self {
        case .blocked: return "Не удалось прочитать блокнот. Исходный файл не изменён."
        case .emptyName: return "Введите название песни."
        case .missing: return "Не удалось найти эту песню."
        }
    }
}
enum LocalDisk {
    static func persist<T: Encodable>(_ value:T, to file:URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(value)
        #if os(iOS)
        try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #else
        try data.write(to: file, options: .atomic)
        #endif
    }
}
final class Notebook {
    let file: URL
    private(set) var songs: [Song] = []
    private(set) var loadError: Error?
    init(file: URL) {
        self.file = file
        do {
            if FileManager.default.fileExists(atPath: file.path) { songs = try JSONDecoder().decode([Song].self, from: Data(contentsOf: file)) }
        } catch { loadError = error }
    }
    private func commit(_ candidate: [Song]) throws {
        if loadError != nil { throw NotebookError.blocked }
        try LocalDisk.persist(candidate, to: file)
        songs = candidate
    }
    @discardableResult func create(name: String, composed: Date, now: Date = Date()) throws -> Song {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { throw NotebookError.emptyName }
        let song = Song(name: n, composed: composed, updated: now)
        try commit([song] + songs); return song
    }
    func save(id: UUID, lyrics: Lyrics, now: Date = Date()) throws {
        guard let i = songs.firstIndex(where: { $0.id == id }) else { throw NotebookError.missing }
        var copy = songs; copy[i].lyrics = lyrics; copy[i].updated = now; copy[i].saved = true; try commit(copy)
    }
    func filtered(_ query: String) -> [Song] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return songs.filter { q.isEmpty || $0.name.range(of: q, options: [.caseInsensitive], locale: Locale(identifier:"ru_RU")) != nil }
            .sorted { $0.updated > $1.updated }
    }
}

enum ThemeChoice: String, Codable, CaseIterable {
    case frost, graphite, dusk, pine
    var title: String { switch self { case .frost:return "Зимняя ночь"; case .graphite:return "Графит"; case .dusk:return "Сумерки"; case .pine:return "Хвоя" } }
}
enum AccentChoice: String, Codable, CaseIterable {
    case theme, ice, mint, lilac, amber
    var title: String { switch self { case .theme:return "Из темы"; case .ice:return "Лёд"; case .mint:return "Мята"; case .lilac:return "Сирень"; case .amber:return "Янтарь" } }
}
struct Options: Codable, Equatable {
    var theme = ThemeChoice.frost
    var accent = AccentChoice.theme
    var luminance = 0.8
    var volume = 0.85
    mutating func brightness(_ level:Double) { luminance = level.isFinite ? min(1,max(0.35,level)) : 0.8 }
    mutating func playerVolume(_ level:Double) { volume = level.isFinite ? min(1,max(0,level)) : 0.85 }
}
final class Preferences {
    static let shared = Preferences(defaults:.standard)
    static let changed = Notification.Name("MySonText.preferences.changed")
    let defaults: UserDefaults, key: String
    private(set) var value: Options
    init(defaults:UserDefaults,key:String = "MySonText.userPreferences") {
        self.defaults = defaults; self.key = key
        var restored = defaults.data(forKey:key).flatMap { try? JSONDecoder().decode(Options.self,from:$0) } ?? Options()
        restored.brightness(restored.luminance); restored.playerVolume(restored.volume)
        value = restored
    }
    func update(_ change:(inout Options)->Void) {
        var next = value; change(&next)
        guard next != value,let data = try? JSONEncoder().encode(next) else { return }
        value = next; defaults.set(data,forKey:key)
        NotificationCenter.default.post(name:Self.changed,object:self)
    }
}

struct ImportedFont: Identifiable, Codable, Equatable {
    var id:UUID; var title:String; var postScript:String; var suffix:String; var digest:String; var russian:Bool
}
struct Track: Identifiable, Codable, Equatable {
    var id:UUID; var title:String; var suffix:String; var digest:String; var length:Double
}
enum MediaError: LocalizedError {
    case importType, brokenFont, duplicate, fontTooLarge, unplayable, listUnreadable, missing
    var errorDescription: String? {
        switch self {
        case .importType: return "Выберите локальный файл подходящего формата."
        case .brokenFont: return "Этот файл не удалось открыть как шрифт TTF или OTF."
        case .duplicate: return "Этот файл или шрифт с таким именем уже добавлен."
        case .fontTooLarge: return "Размер одного шрифта не должен превышать 20 МБ."
        case .unplayable: return "Файл не удалось воспроизвести. Попробуйте обычный MP3, M4A или WAV без защиты."
        case .listUnreadable: return "Не удалось прочитать сохранённый список. Имеющиеся файлы не изменены."
        case .missing: return "Локальный файл не найден."
        }
    }
}
final class AssetIndex<Entry:Codable> {
    let file:URL
    private(set) var entries:[Entry] = []
    private(set) var damaged = false
    init(_ file:URL) {
        self.file = file
        if FileManager.default.fileExists(atPath:file.path) {
            do { entries = try JSONDecoder().decode([Entry].self,from:Data(contentsOf:file)) }
            catch { damaged = true }
        }
    }
    func addNewest(_ entry:Entry) throws {
        guard !damaged else { throw MediaError.listUnreadable }
        let next = [entry]+entries
        try LocalDisk.persist(next,to:file); entries = next
    }
}
enum PlaybackOrder {
    static func next(_ id:UUID?, in queue:[UUID], wrapping:Bool) -> UUID? {
        guard let first = queue.first else { return nil }
        guard let id = id,let position = queue.firstIndex(of:id) else {return first}
        if position+1 < queue.count { return queue[position+1] }
        return wrapping ? first : nil
    }
}