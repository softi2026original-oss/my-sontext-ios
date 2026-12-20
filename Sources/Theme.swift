import UIKit
import Darwin
import CoreText

extension UIColor {
    convenience init(rgb:Int, shift:Double = 1) {
        self.init(red:CGFloat(min(255,Double(rgb >> 16 & 255)*shift)/255),
                  green:CGFloat(min(255,Double(rgb >> 8 & 255)*shift)/255),
                  blue:CGFloat(min(255,Double(rgb & 255)*shift)/255),alpha:1)
    }
}
enum Night {
    struct Shades {
        let start:Int, middle:Int, base:Int, panel:Int, stroke:Int, accent:Int
        init(_ start:Int,_ middle:Int,_ base:Int,_ panel:Int,_ stroke:Int,_ accent:Int) {
            self.start=start; self.middle=middle; self.base=base; self.panel=panel; self.stroke=stroke; self.accent=accent
        }
    }
    static var palette:Shades {
        switch Preferences.shared.value.theme {
        case .frost: return Shades(0x1C334D,0x112237,0x0B1524,0x17283D,0x334A64,0x8DE4D9)
        case .graphite: return Shades(0x34363D,0x212329,0x15161B,0x272A32,0x434853,0xE2E6EE)
        case .dusk: return Shades(0x3B2E50,0x271C39,0x191426,0x312542,0x584670,0xD6B2FF)
        case .pine: return Shades(0x28443F,0x182C2B,0x101F21,0x203535,0x3A5653,0xA9E3BE)
        }
    }
    static var light:Double { 0.44 + 0.70 * Preferences.shared.value.luminance }
    static var base:UIColor { UIColor(rgb:palette.base,shift:light) }
    static var panel:UIColor { UIColor(rgb:palette.panel,shift:light) }
    static var line:UIColor { UIColor(rgb:palette.stroke,shift:light) }
    static let white = UIColor(rgb:0xEEF4FF), muted = UIColor(rgb:0xB4C3D7), green = UIColor(rgb:0x7CE6A7), red = UIColor(rgb:0xB93452)
    static var teal:UIColor {
        switch Preferences.shared.value.accent {
        case .theme:return UIColor(rgb:palette.accent)
        case .ice:return UIColor(rgb:0x93CEFF)
        case .mint:return UIColor(rgb:0x88E6BC)
        case .lilac:return UIColor(rgb:0xD7B5FF)
        case .amber:return UIColor(rgb:0xF9D39B)
        }
    }
    static var device:String {
        #if targetEnvironment(simulator)
        return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? "simulator"
        #else
        var info = utsname(); uname(&info)
        return withUnsafeBytes(of:&info.machine) { raw in String(decoding:raw.prefix{$0 != 0},as:UTF8.self) }
        #endif
    }
    static let day:DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier:"ru_RU"); f.setLocalizedDateFormatFromTemplate("d MMMM y"); return f }()
    static let editTime:DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier:"ru_RU"); f.setLocalizedDateFormatFromTemplate("d MMM y HH:mm"); return f }()
    static func label(_ size:CGFloat,_ weight:UIFont.Weight = .regular,_ color:UIColor = Night.white) -> UILabel {
        let l = UILabel(); l.textColor = color; l.font = UIFontMetrics.default.scaledFont(for:.systemFont(ofSize:size,weight:weight)); l.adjustsFontForContentSizeCategory = true; return l
    }
    static func navigation(_ nav:UINavigationController?){
        guard let nav = nav else {return}
        let ap = UINavigationBarAppearance(); ap.configureWithTransparentBackground(); ap.backgroundEffect = UIBlurEffect(style:.systemUltraThinMaterialDark)
        ap.backgroundColor = base.withAlphaComponent(0.76); ap.titleTextAttributes = [.foregroundColor:white]; ap.shadowColor = .clear
        nav.navigationBar.standardAppearance = ap; nav.navigationBar.scrollEdgeAppearance = ap; nav.navigationBar.compactAppearance = ap; nav.navigationBar.tintColor = teal; nav.view.tintColor = teal
    }
    static func panelize(_ surface:UIView, radius:CGFloat = 18) {
        surface.backgroundColor = panel; surface.layer.cornerRadius = radius; surface.layer.cornerCurve = .continuous
        surface.layer.borderWidth = 1; surface.layer.borderColor = line.cgColor
    }
}
final class Sky:UIView {
    override class var layerClass:AnyClass { CAGradientLayer.self }
    override init(frame:CGRect){
        super.init(frame:frame); isUserInteractionEnabled = false; accessibilityElementsHidden = true
        let l = layer as! CAGradientLayer; l.locations = [0,0.46,1]; l.startPoint = CGPoint(x:0.14,y:0); l.endPoint = CGPoint(x:0.86,y:1); l.contentsScale = UIScreen.main.scale
        updateColors()
    }
    required init?(coder:NSCoder){fatalError()}
    func updateColors(){
        let c = Night.palette,s = Night.light
        CATransaction.begin(); CATransaction.setDisableActions(true)
        (layer as! CAGradientLayer).colors = [UIColor(rgb:c.start,shift:s).cgColor,UIColor(rgb:c.middle,shift:s).cgColor,Night.base.cgColor]
        CATransaction.commit()
    }
    override func draw(_ rect:CGRect){
        guard let c = UIGraphicsGetCurrentContext() else { return }; let w = bounds.width,h = bounds.height
        c.setFillColor(UIColor.white.withAlphaComponent(0.18).cgColor)
        for i in 1...28 {
            let x = w*CGFloat((i*197+31)%991)/991,y = h*CGFloat((i*173+13)%929)/929,d:CGFloat = i%4==0 ? 1.8:1
            c.fillEllipse(in:CGRect(x:x,y:y,width:d,height:d))
        }
    }
}
extension UIViewController {
    func sky(){
        view.backgroundColor = Night.base; view.tintColor = Night.teal
        if let sky = view.subviews.first as? Sky { sky.updateColors(); return }
        let bg = Sky(frame:view.bounds); bg.autoresizingMask = [.flexibleWidth,.flexibleHeight]; view.insertSubview(bg,at:0)
    }
    func problem(_ error:Error, title:String = "Не удалось сохранить"){ notice(title,error.localizedDescription) }
    func notice(_ title:String,_ message:String){
        guard viewIfLoaded?.window != nil else { return }
        let a = UIAlertController(title:title,message:message,preferredStyle:.alert)
        a.addAction(UIAlertAction(title:"Понятно",style:.default)); present(a,animated:true)
    }
    func importReport(_ issues:[String],successes:Int) {
        if issues.isEmpty { return }
        let headline = successes == 0 ? "Не удалось добавить" : "Добавлено: \(successes)"
        let details = Array(issues.prefix(3)).joined(separator:"\n") + (issues.count > 3 ? "\nИ ещё: \(issues.count - 3)" : "")
        notice(headline,details)
    }
}
extension Hue {
    var color:UIColor {
        switch self {
        case .frost:return Night.white
        case .mint:return UIColor(rgb:0x86DFCB)
        case .sky:return UIColor(rgb:0x90CBFF)
        case .amber:return UIColor(rgb:0xF5C988)
        case .rose:return UIColor(rgb:0xFF9DB8)
        case .lilac:return UIColor(rgb:0xCDB3FF)
        }
    }
}
extension Face {
    var title:String {
        switch self {
        case .manrope:return "Manrope"
        case .literata:return "Literata"
        case .oswald:return "Oswald"
        case .exo:return "Exo 2"
        case .rubik:return "Rubik Mono One"
        case .imported(let id):return FontShelf.shared.font(id)?.title ?? "Недоступный шрифт"
        }
    }
    var name:String? {
        switch self {
        case .manrope:return "Manrope-ExtraLight"
        case .literata:return "Literata-Regular"
        case .oswald:return "Oswald-Regular"
        case .exo:return "Exo2-Regular"
        case .rubik:return "RubikMonoOne-Regular"
        case .imported(let id):return FontShelf.shared.font(id)?.postScript
        }
    }
    func font(_ level:Level)->UIFont {
        let size:CGFloat = level == .heading ? 28 : 18
        var base = name.flatMap { UIFont(name:$0,size:size) } ?? UIFont.systemFont(ofSize:size,weight:level == .heading ? .bold : .regular)
        if Self.bundled.contains(self),self != .rubik,name.flatMap({UIFont(name:$0,size:size)}) != nil {
            let weight:Double = level == .heading ? 670 : (self == .manrope ? 450 : 400)
            let desc = base.fontDescriptor.addingAttributes([UIFontDescriptor.AttributeName(rawValue:kCTFontVariationAttribute as String):[NSNumber(value:0x77676874):NSNumber(value:weight)]])
            base = UIFont(descriptor:desc,size:size)
        }
        return UIFontMetrics(forTextStyle:level == .heading ? .title2 : .body).scaledFont(for:base,maximumPointSize:level == .heading ? 54 : 40)
    }
}
extension NSAttributedString.Key {
    static let fv = Self("IneyFace"),hv = Self("IneyHue"),lv = Self("IneyLevel")
}
extension Ink {
    var attrs:[NSAttributedString.Key:Any] { [.fv:face.rawValue,.hv:hue.rawValue,.lv:level.rawValue,.font:face.font(level),.foregroundColor:hue.color] }
    init(attrs:[NSAttributedString.Key:Any]) { self.init(face:Face(rawValue:attrs[.fv] as? String ?? "") ?? .manrope,hue:Hue(rawValue:attrs[.hv] as? String ?? "") ?? .frost,level:Level(rawValue:attrs[.lv] as? String ?? "") ?? .text) }
}
enum RichText {
    static func render(_ lyrics:Lyrics)->NSAttributedString {
        let text = NSMutableAttributedString(string:lyrics.text,attributes:Ink().attrs)
        for run in lyrics.spans where run.location >= 0 && run.length > 0 && run.location <= text.length && run.length <= text.length-run.location { text.addAttributes(run.style.attrs,range:NSRange(location:run.location,length:run.length)) }
        return text
    }
    static func capture(_ value:NSAttributedString)->Lyrics {
        var spans:[Span] = []
        value.enumerateAttributes(in:NSRange(location:0,length:value.length)) { attrs,range,_ in
            let style = Ink(attrs:attrs)
            if let last = spans.last,last.style == style && last.location+last.length == range.location { spans[spans.count-1].length += range.length } else { spans.append(Span(location:range.location,length:range.length,style:style)) }
        }
        return Lyrics(text:value.string,spans:spans)
    }
}