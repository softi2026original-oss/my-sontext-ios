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
        let legacy = root.appendingPathComponent("songs.json"), current = root.appendingPathComponent("notes-v3.json")
        let fixture = Data(#"[{"id":"F5725D4C-12CB-4E19-87F8-97C4BB60C915","name":"Снежная ночь","composed":700000000,"updated":700000001,"saved":true,"lyrics":{"text":"Лёд 🎧","spans":[{"location":0,"length":3,"style":{"face":"literata","hue":"mint","level":"heading"}}]}}]"#.utf8)
        try fixture.write(to:legacy)
        let migrated = Notebook(file:current,legacy:legacy)
        let oldSong = migrated.songs[0]
        precondition(oldSong.kind == .song && oldSong.titleFace == .manrope && oldSong.manualDate == nil && oldSong.trackID == nil)
        precondition(oldSong.lyrics.spans[0].style == Ink(face:.literata,hue:.mint,level:.heading))
        precondition(!FileManager.default.fileExists(atPath:current.path))
        let date = ManualDate("21.12.2026")!
        precondition(date.formatted == "21.12.2026" && ManualDate("18.12.2027") != nil && ManualDate("29.02.2028") != nil)
        for invalid in [""," 01.01.2000","1.01.2000","01.1.2000","٠١.01.2000","00.01.2000","31.04.2000","29.02.1900","01.01.0000"] {precondition(ManualDate(invalid) == nil)}
        precondition(date.date.timeIntervalSince1970 == 1797854400)
        let moment = try migrated.create(name:"Снежная прогулка",date:date,kind:.moment,titleFace:.builtIn("Caveat"))
        precondition(migrated.filtered("СНЕЖ",kind:.song).map(\.id) == [oldSong.id])
        precondition(migrated.filtered("снеж",kind:.moment).map(\.id) == [moment.id])
        let photo=UUID()
        var placement = PhotoPlacement(id:photo,location:2,scale:0.1,rotation:400)
        precondition(placement.scale == 0.25 && placement.rotation == 180)
        placement.rotation = .nan
        try migrated.save(id:moment.id,lyrics:Lyrics(text:"🎧\u{fffc}",spans:[Span(location:0,length:2,style:Ink(face:.builtIn("Caveat"),hue:.coral,finish:.rainbowGlow))],photos:[placement,PhotoPlacement(id:UUID(),location:1)]))
        precondition(migrated.referencedPhotoIDs == [photo])
        try migrated.setTrack(on:moment.id,to:t1.id)
        try migrated.setTrack(on:oldSong.id,to:t1.id)
        let modern=Notebook(file:current,legacy:legacy)
        let note=modern.songs.first{$0.id == moment.id}!
        precondition(note.manualDate == date && note.titleFace == .builtIn("Caveat") && note.trackID == t1.id)
        precondition(note.lyrics.photos.count == 1 && note.lyrics.photos[0].rotation == 0 && note.lyrics.spans[0].style.finish == .rainbowGlow)
        _ = try modern.delete(id:moment.id)
        precondition(modern.isTrackReferenced(t1.id) && modern.referencedPhotoIDs.isEmpty)
        _ = try modern.delete(id:oldSong.id)
        precondition(!modern.isTrackReferenced(t1.id))
        let untouched = try Data(contentsOf:legacy); precondition(untouched == fixture)
        try broken.write(to:current)
        precondition(Notebook(file:current,legacy:legacy).loadError != nil)
        let audioPath=root.appendingPathComponent("remove.json");let audio=AssetIndex<Track>(audioPath)
        try audio.addNewest(t1); try audio.addNewest(t2)
        let removed = try audio.remove{$0.id == t1.id}; precondition(removed == t1 && AssetIndex<Track>(audioPath).entries == [t2])
        let legacyKey = UUID().uuidString, nextKey=UUID().uuidString
        defer { UserDefaults.standard.removeObject(forKey:legacyKey); UserDefaults.standard.removeObject(forKey:nextKey) }
        let oldOptions = Data(#"{"theme":"dusk","accent":"ice","luminance":0.55,"volume":0.4}"#.utf8)
        UserDefaults.standard.set(oldOptions,forKey:legacyKey)
        let options=Preferences(defaults:.standard,key:nextKey,legacyKey:legacyKey)
        precondition(options.value.theme == .dusk && options.value.volume == 0.4 && options.value.snowEnabled && options.value.backgroundID == nil)
        options.update{$0.backgroundID = photo; $0.snowEnabled=false}
        precondition(Preferences(defaults:.standard,key:nextKey,legacyKey:legacyKey).value.backgroundID == photo)
        precondition(UserDefaults.standard.data(forKey:legacyKey) == oldOptions)
        precondition(ThemeChoice.allCases.count == 20 && ThemeChoice.allCases.filter{ $0.isWinter }.count == 10)
        print("PASS: verified rollback source, literal v1 migration, title-only typed tabs/date, rich ink and photos, shared tracks, and v1 preferences")
        print("PASS: model whitelist, title-only partial Russian search, rich Unicode and imported-face round trip, dates, disk recovery, theme sliders, media sorting, repeat queue and font list")
    }
}