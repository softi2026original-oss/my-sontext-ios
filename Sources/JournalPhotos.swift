import UIKit
import ImageIO

enum JournalPhotos {
    static func url(_ id: UUID) -> URL {
        AppFiles.home.appendingPathComponent("MomentPhotos", isDirectory: true)
            .appendingPathComponent(id.uuidString + ".jpg")
    }
    static func importFile(_ file: URL) throws -> UUID {
        let scoped = file.startAccessingSecurityScopedResource()
        defer { if scoped { file.stopAccessingSecurityScopedResource() } }
        let info = try file.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard info.isRegularFile == true, (info.fileSize ?? Int.max) <= 32 * 1024 * 1024,
              let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: 1600,
                kCGImageSourceCreateThumbnailWithTransform: true
              ] as CFDictionary),
              let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.84) else {
            throw NSError(domain: "MySonText.Photo", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Выбери корректное фото размером до 32 МБ."
            ])
        }
        let id = UUID(), target = url(id)
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: target, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return id
    }
    static func discard(_ ids: Set<UUID>, keeping live: Set<UUID>) {
        for id in ids.subtracting(live) { try? FileManager.default.removeItem(at: url(id)) }
    }
}

final class JournalAttachment: NSTextAttachment {
    let placement: PhotoPlacement
    init(_ placement: PhotoPlacement) {
        self.placement = placement
        super.init(data: nil, ofType: nil)
        let loaded = UIImage(contentsOfFile: JournalPhotos.url(placement.id).path)
        let original = loaded ?? UIImage(systemName: "photo.badge.exclamationmark") ?? UIImage(systemName: "photo")
        guard let original = original, original.size.width > 0, original.size.height > 0 else { return }
        let ratio = min(1, 960 / max(original.size.width, original.size.height))
        let size = CGSize(width: original.size.width * ratio, height: original.size.height * ratio)
        let degrees = placement.rotation.isFinite ? min(180, max(-180, placement.rotation)) : 0
        let radians = CGFloat(degrees) * .pi / 180
        let rotated = CGRect(origin: .zero, size: size).applying(CGAffineTransform(rotationAngle: radians)).standardized
        let canvas = CGSize(width: max(1, ceil(rotated.width)), height: max(1, ceil(rotated.height)))
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        image = UIGraphicsImageRenderer(size: canvas, format: format).image { context in
            context.cgContext.translateBy(x: canvas.width / 2, y: canvas.height / 2)
            context.cgContext.rotate(by: radians)
            original.draw(in: CGRect(x: -size.width/2, y: -size.height/2, width: size.width, height: size.height))
        }
    }
    required init?(coder: NSCoder) { return nil }
    override func attachmentBounds(for textContainer: NSTextContainer?, proposedLineFragment lineFrag: CGRect,
                                   glyphPosition position: CGPoint, characterIndex charIndex: Int) -> CGRect {
        let width = lineFrag.width.isFinite ? max(1, lineFrag.width - 12) : 320
        let natural = image?.size ?? CGSize(width: 84, height: 60)
        let fit = min(width / max(1, natural.width), 370 / max(1, natural.height))
        let scale = placement.scale.isFinite ? min(1, max(0.25, placement.scale)) : 0.8
        return CGRect(x: 0, y: -4, width: natural.width * fit * scale, height: natural.height * fit * scale)
    }
}
