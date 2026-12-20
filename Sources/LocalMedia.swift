import UIKit
import CoreText
import CryptoKit
import UniformTypeIdentifiers

enum AppFiles {
    static let home = FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Iney",isDirectory:true)
    static let audio = home.appendingPathComponent("Tracks",isDirectory:true)
    static let fonts = home.appendingPathComponent("Fonts",isDirectory:true)
}
struct ImportedCopy {
    let path:URL
    let suffix:String
    let digest:String
}
enum StoredMedia {
    static let fontTypes = ["ttf","otf"]
    static let audioTypes = ["aac","ac3","aif","aiff","alac","amr","au","caf","flac","m4a","m4r","mp3","mp4","wav","wave"]
    static func place(_ id:UUID, _ suffix:String, _ folder:URL, allowed:[String]) -> URL? {
        guard allowed.contains(suffix) else { return nil }
        return folder.appendingPathComponent(id.uuidString.lowercased()).appendingPathExtension(suffix)
    }
    static func ingest(_ picked:URL, as id:UUID, to folder:URL, allowed:[String], limit:Int? = nil) throws -> ImportedCopy {
        let scope = picked.startAccessingSecurityScopedResource()
        defer { if scope { picked.stopAccessingSecurityScopedResource() } }
        let suffix = picked.pathExtension.lowercased()
        guard let destination = place(id,suffix,folder,allowed:allowed) else { throw MediaError.importType }
        let info = try picked.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey])
        guard info.isRegularFile == true,info.isSymbolicLink != true else { throw MediaError.importType }
        if let limit = limit,(info.fileSize ?? limit+1) > limit { throw MediaError.fontTooLarge }
        let fm = FileManager.default
        do {
            try fm.createDirectory(at:folder,withIntermediateDirectories:true)
            try fm.copyItem(at:picked,to:destination)
            let file = try FileHandle(forReadingFrom:destination); defer { try? file.close() }
            var hash = SHA256()
            while let data = try file.read(upToCount:262144),!data.isEmpty { hash.update(data:data) }
            let digest = hash.finalize().map { String(format:"%02x",Int($0)) }.joined()
            return ImportedCopy(path:destination,suffix:suffix,digest:digest)
        } catch { try? fm.removeItem(at:destination); throw error }
    }
}

final class FontShelf {
    static let shared = FontShelf()
    let index = AssetIndex<ImportedFont>(AppFiles.fonts.appendingPathComponent("index.json"))
    private(set) var available = Set<UUID>()
    var fonts:[ImportedFont] { index.entries.filter { available.contains($0.id) } }
    var hasUnavailable:Bool { index.damaged || available.count != index.entries.count }
    static var pickerTypes:[UTType] { [.font] + StoredMedia.fontTypes.compactMap { UTType(filenameExtension:$0) } }
    private init(){
        for entry in index.entries {
            guard let url = url(entry),FileManager.default.fileExists(atPath:url.path) else { continue }
            if CTFontManagerRegisterFontsForURL(url as CFURL,.process,nil), UIFont(name:entry.postScript,size:18) != nil { available.insert(entry.id) }
        }
    }
    func font(_ id:UUID) -> ImportedFont? { fonts.first { $0.id == id } }
    private func url(_ font:ImportedFont)->URL? { StoredMedia.place(font.id,font.suffix,AppFiles.fonts,allowed:StoredMedia.fontTypes) }
    static func stage(_ picked:URL) throws -> (ImportedFont,URL) {
        let id = UUID(), copy = try StoredMedia.ingest(picked,as:id,to:AppFiles.fonts,allowed:StoredMedia.fontTypes,limit:20*1024*1024)
        do {
            guard let desc = CTFontManagerCreateFontDescriptorsFromURL(copy.path as CFURL) as? [CTFontDescriptor],
                  desc.count == 1,let first = desc.first else {throw MediaError.brokenFont}
            let font = CTFontCreateWithFontDescriptor(first,18,nil)
            let ps = CTFontCopyPostScriptName(font) as String, name = CTFontCopyDisplayName(font) as String
            guard !ps.isEmpty,!name.isEmpty else {throw MediaError.brokenFont}
            let sample = Array("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя".utf16)
            var glyphs = Array(repeating:CGGlyph(0),count:sample.count)
            let russian = sample.withUnsafeBufferPointer { s in glyphs.withUnsafeMutableBufferPointer { g in
                CTFontGetGlyphsForCharacters(font,s.baseAddress!,g.baseAddress!,s.count)
            } }
            return (ImportedFont(id:id,title:name,postScript:ps,suffix:copy.suffix,digest:copy.digest,russian:russian),copy.path)
        } catch { try? FileManager.default.removeItem(at:copy.path); throw error }
    }
    func retain(_ font:ImportedFont, _ file:URL) throws {
        var registered = false
        do {
            guard !index.damaged else { throw MediaError.listUnreadable }
            guard !index.entries.contains(where:{ $0.digest == font.digest || $0.postScript.caseInsensitiveCompare(font.postScript) == .orderedSame }),
                  UIFont(name:font.postScript,size:18) == nil else { throw MediaError.duplicate }
            registered = CTFontManagerRegisterFontsForURL(file as CFURL,.process,nil)
            guard registered,UIFont(name:font.postScript,size:18) != nil else {throw MediaError.brokenFont}
            try index.addNewest(font); available.insert(font.id)
        } catch {
            if registered { CTFontManagerUnregisterFontsForURL(file as CFURL,.process,nil) }
            try? FileManager.default.removeItem(at:file)
            throw error
        }
    }
}