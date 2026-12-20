import Foundation

enum Face: RawRepresentable, Codable, Hashable {
    typealias RawValue = String
    case manrope, literata, oswald, exo, rubik, imported(UUID), builtIn(String)
    static let bundled: [Face] = [.manrope, .literata, .oswald, .exo, .rubik]
    init?(rawValue: String) {
        switch rawValue {
        case "manrope": self = .manrope
        case "literata": self = .literata
        case "oswald": self = .oswald
        case "exo": self = .exo
        case "rubik": self = .rubik
        default:
            if rawValue.hasPrefix("builtin:"), rawValue.count > 8 { self = .builtIn(String(rawValue.dropFirst(8))); return }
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
        case .builtIn(let id): return "builtin:" + id
        case .imported(let id): return "imported:" + id.uuidString
        }
    }
    init(from decoder: Decoder) throws { let c = try decoder.singleValueContainer(); self = Self(rawValue: try c.decode(String.self)) ?? .manrope }
    func encode(to encoder: Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(rawValue) }
}

enum Hue: String, Codable, CaseIterable {
    case frost, mint, sky, amber, rose, lilac
    case whiteGold, coral, lavender, rosewood, cyan, iceBlue, periwinkle, peach, lime, pink, gold, aqua
    var title: String {
        switch self {
        case .frost: return "Снег"
        case .mint: return "Мята"
        case .sky: return "Лёд"
        case .amber: return "Янтарь"
        case .rose: return "Роза"
        case .lilac: return "Сирень"
        case .whiteGold: return "Белое золото"
        case .coral: return "Коралл"
        case .lavender: return "Лаванда"
        case .rosewood: return "Розовое дерево"
        case .cyan: return "Бирюза"
        case .iceBlue: return "Голубой лёд"
        case .periwinkle: return "Барвинок"
        case .peach: return "Персик"
        case .lime: return "Лайм"
        case .pink: return "Розовый"
        case .gold: return "Золото"
        case .aqua: return "Аквамарин"
        }
    }
}
enum Level: String, Codable { case text, heading }
enum Finish: String, Codable, CaseIterable { case plain, glow, rainbow, rainbowGlow }
struct Ink: Codable, Equatable {
    var face:Face; var hue:Hue; var level:Level; var finish:Finish
    init(face:Face = .manrope, hue:Hue = .frost, level:Level = .text, finish:Finish = .plain) {
        self.face = face; self.hue = hue; self.level = level; self.finish = finish
    }
    private enum CodingKeys:String,CodingKey { case face,hue,level,finish }
    init(from decoder:Decoder) throws {
        let c = try decoder.container(keyedBy:CodingKeys.self)
        face = try c.decodeIfPresent(Face.self,forKey:.face) ?? .manrope
        hue = try c.decodeIfPresent(String.self,forKey:.hue).flatMap(Hue.init(rawValue:)) ?? .frost
        level = try c.decodeIfPresent(String.self,forKey:.level).flatMap(Level.init(rawValue:)) ?? .text
        finish = try c.decodeIfPresent(String.self,forKey:.finish).flatMap(Finish.init(rawValue:)) ?? .plain
    }
}
struct Span: Codable, Equatable { var location: Int; var length: Int; var style: Ink }
enum SongKind: String, Codable, CaseIterable {
    case song, moment
    var title:String { self == .song ? "Песня" : "Момент" }
    var tabTitle:String { self == .song ? "Песни" : "Моменты" }
}
struct ManualDate: Codable, Equatable {
    let day:Int, month:Int, year:Int
    init?(_ text:String) {
        let parts = text.split(separator:".",omittingEmptySubsequences:false)
        guard parts.map({$0.utf8.count}) == [2,2,4], parts.allSatisfy({$0.utf8.allSatisfy{48...57 ~= $0}}),
              let d = Int(parts[0]),let m = Int(parts[1]),let y = Int(parts[2]),
              (1...9999).contains(y),(1...12).contains(m) else {return nil}
        let leap = y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)
        guard d >= 1 && d <= [31,leap ? 29:28,31,30,31,30,31,31,30,31,30,31][m-1] else {return nil}
        day=d; month=m; year=y
    }
    var formatted:String {String(format:"%02d.%02d.%04d",day,month,year)}
    var date:Date {
        var calendar = Calendar(identifier:.iso8601); calendar.timeZone = TimeZone(secondsFromGMT:0)!
        return calendar.date(from:DateComponents(year:year,month:month,day:day,hour:12))!
    }
    init(from decoder:Decoder) throws {
        let c = try decoder.singleValueContainer()
        guard let value = Self(try c.decode(String.self)) else {throw DecodingError.dataCorruptedError(in:c,debugDescription:"Invalid manual date")}
        self=value
    }
    func encode(to encoder:Encoder) throws {var c=encoder.singleValueContainer();try c.encode(formatted)}
}
struct PhotoPlacement: Codable, Equatable {
    var id:UUID; var location:Int; var scale:Double; var rotation:Double
    init(id:UUID,location:Int,scale:Double=1,rotation:Double=0) {
        self.id=id; self.location=location
        self.scale=scale.isFinite ? min(1,max(0.25,scale)):1
        self.rotation=rotation.isFinite ? min(180,max(-180,rotation)):0
    }
    var normalized:Self {Self(id:id,location:location,scale:scale,rotation:rotation)}
    private enum CodingKeys:String,CodingKey {case id,location,scale,rotation}
    init(from decoder:Decoder) throws {
        let c=try decoder.container(keyedBy:CodingKeys.self)
        self.init(id:try c.decode(UUID.self,forKey:.id),location:try c.decode(Int.self,forKey:.location),scale:try c.decodeIfPresent(Double.self,forKey:.scale) ?? 1,rotation:try c.decodeIfPresent(Double.self,forKey:.rotation) ?? 0)
    }
}
struct Lyrics: Codable, Equatable {
    var text:String; var spans:[Span]; var photos:[PhotoPlacement]
    init(text:String="",spans:[Span]=[],photos:[PhotoPlacement]=[]) {self.text=text;self.spans=spans;self.photos=photos}
    private enum CodingKeys:String,CodingKey {case text,spans,photos}
    init(from decoder:Decoder) throws {
        let c=try decoder.container(keyedBy:CodingKeys.self)
        self.init(text:try c.decode(String.self,forKey:.text),spans:try c.decodeIfPresent([Span].self,forKey:.spans) ?? [],photos:try c.decodeIfPresent([PhotoPlacement].self,forKey:.photos) ?? [])
        self=normalized
    }
    var normalized:Self {
        let body = text as NSString
        var seen=Set<Int>()
        return .init(text:text,spans:spans.filter { $0.location >= 0 && $0.length > 0 && $0.location <= body.length && $0.length <= body.length - $0.location },photos:photos.compactMap {
            guard $0.location >= 0,$0.location < body.length,body.character(at:$0.location) == 0xfffc,seen.insert($0.location).inserted else {return nil}
            return $0.normalized
        }.sorted{$0.location < $1.location})
    }
}
struct Song: Identifiable, Codable, Equatable {
    var id = UUID(); var name:String; var composed:Date; var updated:Date; var saved:Bool; var lyrics:Lyrics
    var kind:SongKind; var titleFace:Face; var manualDate:ManualDate?; var trackID:UUID?
    init(id:UUID=UUID(),name:String,composed:Date,updated:Date,saved:Bool=false,lyrics:Lyrics=Lyrics(),kind:SongKind = .song,titleFace:Face = .manrope,manualDate:ManualDate?=nil,trackID:UUID?=nil) {
        self.id=id;self.name=name;self.composed=composed;self.updated=updated;self.saved=saved;self.lyrics=lyrics
        self.kind=kind;self.titleFace=titleFace;self.manualDate=manualDate;self.trackID=trackID
    }
    private enum CodingKeys:String,CodingKey {case id,name,composed,updated,saved,lyrics,kind,titleFace,manualDate,trackID}
    init(from decoder:Decoder) throws {
        let c=try decoder.container(keyedBy:CodingKeys.self)
        self.init(id:try c.decode(UUID.self,forKey:.id),name:try c.decode(String.self,forKey:.name),composed:try c.decode(Date.self,forKey:.composed),updated:try c.decode(Date.self,forKey:.updated),saved:try c.decodeIfPresent(Bool.self,forKey:.saved) ?? false,lyrics:try c.decodeIfPresent(Lyrics.self,forKey:.lyrics) ?? Lyrics(),kind:try c.decodeIfPresent(SongKind.self,forKey:.kind) ?? .song,titleFace:try c.decodeIfPresent(Face.self,forKey:.titleFace) ?? .manrope,manualDate:try c.decodeIfPresent(ManualDate.self,forKey:.manualDate),trackID:try c.decodeIfPresent(UUID.self,forKey:.trackID))
    }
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
    init(file: URL, legacy:URL? = nil) {
        self.file = file
        do {
            if FileManager.default.fileExists(atPath:file.path) {
                songs = try JSONDecoder().decode([Song].self,from:Data(contentsOf:file))
            } else if let legacy=legacy,FileManager.default.fileExists(atPath:legacy.path) {
                songs = try JSONDecoder().decode([Song].self,from:Data(contentsOf:legacy))
            }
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
        var copy = songs; copy[i].lyrics = lyrics.normalized; if copy[i].kind == .song { copy[i].lyrics.photos = [] }; copy[i].updated = now; copy[i].saved = true; try commit(copy)
    }
    @discardableResult func create(name:String,date:ManualDate,kind:SongKind,titleFace:Face,now:Date=Date()) throws -> Song {
        let n=name.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !n.isEmpty else {throw NotebookError.emptyName}
        let song=Song(name:n,composed:date.date,updated:now,kind:kind,titleFace:titleFace,manualDate:date)
        try commit([song]+songs); return song
    }
    func setTrack(on id:UUID,to track:UUID?,now:Date=Date()) throws {
        guard let i=songs.firstIndex(where:{$0.id == id}) else {throw NotebookError.missing}
        guard songs[i].trackID != track else {return}
        var copy=songs; copy[i].trackID=track;copy[i].updated=now;try commit(copy)
    }
    @discardableResult func delete(id:UUID) throws -> Song {
        guard let i=songs.firstIndex(where:{$0.id == id}) else {throw NotebookError.missing}
        var copy=songs;let removed=copy.remove(at:i);try commit(copy);return removed
    }
    func isTrackReferenced(_ id:UUID)->Bool {loadError != nil || songs.contains{$0.trackID == id}}
    var referencedPhotoIDs:Set<UUID> {Set(songs.flatMap{$0.lyrics.photos.map(\.id)})}
    func filtered(_ query: String, kind:SongKind? = nil) -> [Song] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return songs.filter { (kind == nil || $0.kind == kind) && (q.isEmpty || $0.name.range(of: q, options: [.caseInsensitive], locale: Locale(identifier:"ru_RU")) != nil) }
            .sorted { $0.updated > $1.updated }
    }
}

enum ThemeChoice: String, Codable, CaseIterable {
    case frost, graphite, dusk, pine, aurora, blueHour, glacier, silverSnow, alpine, violetSnow, mulberry, amberDusk, lavender, seaGlass, deepSea, leaf, dune, orchard, lagoon, tropical
    var isWinter:Bool {Self.allCases.prefix(10).contains(self)}
    var title:String {
        switch self {
        case .frost:return "Зимняя ночь"
        case .graphite:return "Снежный графит"
        case .dusk:return "Морозные сумерки"
        case .pine:return "Заснеженная хвоя"
        case .aurora:return "Северное сияние"
        case .blueHour:return "Синий час"
        case .glacier:return "Ледник"
        case .silverSnow:return "Серебряный снег"
        case .alpine:return "Альпийское утро"
        case .violetSnow:return "Фиолетовый иней"
        case .mulberry:return "Шелковица"
        case .amberDusk:return "Медовый закат"
        case .lavender:return "Лавандовое поле"
        case .seaGlass:return "Морское стекло"
        case .deepSea:return "Глубокое море"
        case .leaf:return "Зелёный лист"
        case .dune:return "Тёплые дюны"
        case .orchard:return "Летний сад"
        case .lagoon:return "Лагуна"
        case .tropical:return "Тропический вечер"
        }
    }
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
    var snowEnabled = true
    var backgroundID:UUID?
    init() {}
    private enum CodingKeys:String,CodingKey {case theme,accent,luminance,volume,snowEnabled,backgroundID}
    init(from decoder:Decoder) throws {
        let c=try decoder.container(keyedBy:CodingKeys.self)
        theme=try c.decodeIfPresent(String.self,forKey:.theme).flatMap(ThemeChoice.init(rawValue:)) ?? .frost
        accent=try c.decodeIfPresent(String.self,forKey:.accent).flatMap(AccentChoice.init(rawValue:)) ?? .theme
        luminance=try c.decodeIfPresent(Double.self,forKey:.luminance) ?? 0.8
        volume=try c.decodeIfPresent(Double.self,forKey:.volume) ?? 0.85
        snowEnabled=try c.decodeIfPresent(Bool.self,forKey:.snowEnabled) ?? true
        backgroundID=try c.decodeIfPresent(UUID.self,forKey:.backgroundID)
    }
    mutating func brightness(_ level:Double) { luminance = level.isFinite ? min(1,max(0.35,level)) : 0.8 }
    mutating func playerVolume(_ level:Double) { volume = level.isFinite ? min(1,max(0,level)) : 0.85 }
}
final class Preferences {
    static let shared = Preferences(defaults:.standard,key:"MySonText.userPreferences.v2",legacyKey:"MySonText.userPreferences")
    static let changed = Notification.Name("MySonText.preferences.changed")
    let defaults: UserDefaults, key: String
    private(set) var value: Options
    init(defaults:UserDefaults,key:String = "MySonText.userPreferences",legacyKey:String? = nil) {
        self.defaults = defaults; self.key = key
        var restored = (defaults.data(forKey:key) ?? legacyKey.flatMap{defaults.data(forKey:$0)}).flatMap { try? JSONDecoder().decode(Options.self,from:$0) } ?? Options()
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
    @discardableResult func remove(where predicate:(Entry)->Bool) throws -> Entry? {
        guard !damaged else {throw MediaError.listUnreadable}
        guard let i=entries.firstIndex(where:predicate) else {return nil}
        var next=entries;let entry=next.remove(at:i)
        try LocalDisk.persist(next,to:file); entries=next;return entry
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