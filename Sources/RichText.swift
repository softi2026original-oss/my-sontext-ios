import UIKit

extension NSAttributedString.Key {
    static let fv = Self("IneyFace"), hv = Self("IneyHue"), lv = Self("IneyLevel"), finish = Self("SonTextFinish")
}
extension Ink {
    var attrs: [NSAttributedString.Key: Any] {
        [.fv:face.rawValue, .hv:hue.rawValue, .lv:level.rawValue, .finish:finish.rawValue,
         .font:face.font(level), .foregroundColor:hue.color, .shadow:NSShadow()]
    }
    init(attrs: [NSAttributedString.Key: Any]) {
        self.init(face:Face(rawValue:attrs[.fv] as? String ?? "") ?? .manrope,
                  hue:Hue(rawValue:attrs[.hv] as? String ?? "") ?? .frost,
                  level:Level(rawValue:attrs[.lv] as? String ?? "") ?? .text)
        finish = Finish(rawValue:attrs[.finish] as? String ?? "") ?? .plain
    }
}
enum RichText {
    private static let rainbowColors: [UIColor] = [
        UIColor(rgb:0xFFA9C3), UIColor(rgb:0xFFCA9C), UIColor(rgb:0xFFF2A5),
        UIColor(rgb:0xACF1B9), UIColor(rgb:0xA1EEEF), UIColor(rgb:0xAFCEFF),
        UIColor(rgb:0xE3BFFF)
    ]
    static func style(_ ink: Ink, on text: NSMutableAttributedString, range: NSRange) {
        guard range.length > 0 else { return }
        text.addAttributes(ink.attrs, range: range)
        let rainbow = ink.finish == .rainbow || ink.finish == .rainbowGlow
        let glow = ink.finish == .glow || ink.finish == .rainbowGlow
        guard rainbow || glow else { return }
        func add(_ color: UIColor, _ segment: NSRange) {
            text.addAttribute(.foregroundColor, value: color, range: segment)
            if glow {
                let shadow = NSShadow(); shadow.shadowColor = color.withAlphaComponent(0.65)
                shadow.shadowBlurRadius = 3; shadow.shadowOffset = .zero
                text.addAttribute(.shadow, value: shadow, range: segment)
            }
        }
        if !rainbow { add(ink.hue.color, range); return }
        let source = text.string as NSString
        var position = range.location
        while position < NSMaxRange(range) {
            let cluster = NSIntersectionRange(source.rangeOfComposedCharacterSequence(at: position), range)
            add(rainbowColors[position % rainbowColors.count], cluster)
            position = NSMaxRange(cluster)
        }
    }
    static func render(_ lyrics: Lyrics, allowPhotos: Bool = false) -> NSAttributedString {
        let text = NSMutableAttributedString(string: lyrics.text, attributes: Ink().attrs)
        for run in lyrics.spans where run.location >= 0 && run.length > 0 && run.location <= text.length && run.length <= text.length - run.location {
            style(run.style, on: text, range: NSRange(location:run.location,length:run.length))
        }
        if allowPhotos {
            for photo in lyrics.photos where photo.location >= 0 && photo.location < text.length {
                if (text.string as NSString).character(at:photo.location) == 0xFFFC {
                    text.addAttribute(.attachment,value:JournalAttachment(photo),range:NSRange(location:photo.location,length:1))
                }
            }
        }
        return text
    }
    static func capture(_ value: NSAttributedString, allowPhotos: Bool = false) -> Lyrics {
        var spans: [Span] = []
        var photos: [PhotoPlacement] = []
        value.enumerateAttributes(in: NSRange(location:0,length:value.length)) { attrs, range, _ in
            let style = Ink(attrs:attrs)
            if let last = spans.last, last.style == style && last.location + last.length == range.location {
                spans[spans.count-1].length += range.length
            } else { spans.append(Span(location:range.location,length:range.length,style:style)) }
            if allowPhotos, let attached = attrs[.attachment] as? JournalAttachment {
                let photo = attached.placement
                photos.append(PhotoPlacement(id:photo.id,location:range.location,scale:photo.scale,rotation:photo.rotation))
            }
        }
        var result = Lyrics(text:value.string,spans:spans)
        result.photos = photos
        return result
    }
}
