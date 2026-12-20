import Foundation

@main enum ModelChecks {
    static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("sontext-check-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("book.json"), t = Date(timeIntervalSince1970:1680000000)
        let n = Notebook(file:url); precondition(n.songs.isEmpty && n.loadError == nil)
        for id in ["iPhone12,1","iPhone13,3"] { precondition(DeviceRule.supported(id)) }
        for id in ["iPhone12,3","iPhone13,2","iPhone13,4","iPad14,3","x86_64"] { precondition(!DeviceRule.supported(id)) }
        do { _ = try n.create(name:" \n ",composed:t); fatalError("accepted blank name") } catch NotebookError.emptyName {}
        let a = try n.create(name:"  Ночная метель ",composed:t,now:t); let b = try n.create(name:"Искры",composed:t,now:t.addingTimeInterval(1))
        precondition(a.name=="Ночная метель" && !a.saved && n.songs.count==2)
        let phrase = "Лёд 🎧 огни"; let m = (phrase as NSString).range(of:"огни"), extra = UUID()
        let detail = Lyrics(text:phrase,spans:[Span(location:0,length:m.location,style:Ink(face:.imported(extra))),Span(location:m.location,length:m.length,style:Ink(face:.exo,hue:.rose,level:.heading))])
        try n.save(id:a.id,lyrics:detail,now:t.addingTimeInterval(45))
        let reread = Notebook(file:url); precondition(reread.loadError == nil)
        let first = reread.filtered("")[0]; precondition(first.id == a.id && first.composed == t && first.updated == t.addingTimeInterval(45) && first.saved && first.lyrics == detail)
        for q in ["т","МЕТ","  МЕТЕЛЬ ","НАЯ МЕ","НОЧНАЯ МЕТЕЛЬ"] { precondition(reread.filtered(q).map{$0.id} == [a.id],"failed title search: \(q)") }
        precondition(reread.filtered("оГНИ").isEmpty); precondition(reread.filtered("искр").map{$0.id} == [b.id])
        let broken = Data("{broken".utf8); try broken.write(to:url)
        let damaged = Notebook(file:url); precondition(damaged.loadError != nil)
        do { _ = try damaged.create(name:"не затирать",composed:t); fatalError("overwrote corrupt file") } catch NotebookError.blocked {}
        let still = try Data(contentsOf:url); precondition(still == broken)
        let oldInk = Data(#"{"face":"literata","hue":"mint","level":"heading"}"#.utf8)
        let old = try JSONDecoder().decode(Ink.self,from:oldInk); precondition(old == Ink(face:.literata,hue:.mint,level:.heading))

        let prefsKey = UUID().uuidString, prefs = Preferences(defaults:.standard,key:prefsKey)
        defer { UserDefaults.standard.removeObject(forKey:prefsKey) }
        precondition(prefs.value == Options())
        prefs.update {$0.theme = .pine; $0.accent = .lilac; $0.brightness(0.1); $0.playerVolume(3)}
        let renewed = Preferences(defaults:.standard,key:prefsKey).value
        precondition(renewed.theme == .pine && renewed.accent == .lilac && renewed.luminance == 0.35 && renewed.volume == 1)
        prefs.update{$0.playerVolume(0)}
        precondition(prefs.value.volume == 0 && prefs.value.luminance == 0.35)

        let media = root.appendingPathComponent("media.json"), player = AssetIndex<Track>(media)
        let t1 = Track(id:UUID(),title:"Первая",suffix:"mp3",digest:"one",length:1.5)
        let t2 = Track(id:UUID(),title:"Вторая",suffix:"m4a",digest:"two",length:3.0)
        try player.addNewest(t1); try player.addNewest(t2)
        let restored = AssetIndex<Track>(media); precondition(restored.entries == [t2,t1])
        let queue = restored.entries.map(\.id)
        precondition(PlaybackOrder.next(nil,in:queue,wrapping:false) == t2.id)
        precondition(PlaybackOrder.next(t2.id,in:queue,wrapping:false) == t1.id)
        precondition(PlaybackOrder.next(t1.id,in:queue,wrapping:true) == t2.id)
        precondition(PlaybackOrder.next(t1.id,in:queue,wrapping:false) == nil)
        precondition(PlaybackOrder.next(t1.id,in:[t1.id],wrapping:true) == t1.id)
        precondition(PlaybackOrder.next(nil,in:[],wrapping:true) == nil)
        let fontList = root.appendingPathComponent("fonts.json"), fontShelf = AssetIndex<ImportedFont>(fontList)
        let own = ImportedFont(id:extra,title:"User Font",postScript:"UserFont",suffix:"otf",digest:"hash",russian:false)
        try fontShelf.addNewest(own)
        precondition(AssetIndex<ImportedFont>(fontList).entries == [own])
        try broken.write(to:media)
        let badIndex = AssetIndex<Track>(media)
        do {try badIndex.addNewest(t1); fatalError("overwrote corrupted media index")} catch MediaError.listUnreadable {}
        let raw = try Data(contentsOf:media); precondition(raw == broken)
        print("PASS: model whitelist, title-only partial Russian search, rich Unicode and imported-face round trip, dates, disk recovery, theme sliders, media sorting, repeat queue and font list")
    }
}