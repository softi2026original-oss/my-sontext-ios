import UIKit
import Darwin
import CoreText

extension UIColor {
    convenience init(rgb:Int, shift:Double = 1) {
        self.init(red:CGFloat(max(0,min(255,Double(rgb >> 16 & 255)*shift))/255),
                  green:CGFloat(max(0,min(255,Double(rgb >> 8 & 255)*shift))/255),
                  blue:CGFloat(max(0,min(255,Double(rgb & 255)*shift))/255),alpha:1)
    }
}

func applySoft(_ constraint:NSLayoutConstraint) {
    constraint.priority=UILayoutPriority(999); constraint.isActive=true
}

enum Night {
    struct Shades {
        let start:Int, middle:Int, base:Int, panel:Int, stroke:Int, accent:Int, mist:Int
        init(_ start:Int,_ middle:Int,_ base:Int,_ panel:Int,_ stroke:Int,_ accent:Int,_ mist:Int){
            self.start=start; self.middle=middle; self.base=base; self.panel=panel; self.stroke=stroke; self.accent=accent; self.mist=mist
        }
    }
    static func colors(_ theme:ThemeChoice)->Shades {
        switch theme {
        case .frost:     return Shades(0x42658F,0x263F5F,0x10233B,0x19304A,0x435C76,0xB6F1F3,0x9CCDE8)
        case .graphite:  return Shades(0x4C586A,0x303B4A,0x192331,0x222E3E,0x586579,0xF0F5FD,0xB1BDCF)
        case .dusk:      return Shades(0x6E536F,0x3D2F50,0x21172E,0x352A45,0x654E76,0xF0C8FF,0xC6A0D5)
        case .pine:      return Shades(0x355D5D,0x214444,0x102C31,0x193638,0x436463,0xB1F2DA,0x96C8C3)
        case .aurora:    return Shades(0x366260,0x304B6E,0x172550,0x213856,0x477082,0x9DEED9,0x86E8C8)
        case .blueHour:  return Shades(0x4C5DA5,0x314372,0x192847,0x293759,0x576F98,0xB7C7FF,0x9DAEEB)
        case .glacier:   return Shades(0x3F7A91,0x235268,0x0F2B41,0x1B3B50,0x447180,0xA7E8FC,0xB0DDE8)
        case .silverSnow:return Shades(0x687D96,0x3C536F,0x20364F,0x2B4258,0x5D7792,0xE2F8FF,0xD5E6F3)
        case .alpine:    return Shades(0x416A69,0x2B505F,0x153139,0x213D49,0x4B6575,0xDFF7DA,0xC6E0D4)
        case .violetSnow:return Shades(0x645192,0x473669,0x272043,0x37294D,0x675988,0xDED1FF,0xD2C6EE)
        case .mulberry:  return Shades(0x8B516E,0x5B355E,0x34213D,0x4C2B46,0x795372,0xFFC1D9,0xE0A7C9)
        case .amberDusk: return Shades(0x8C5D49,0x5D3C41,0x392631,0x4C322F,0x755754,0xFFD49D,0xE0A47D)
        case .lavender:  return Shades(0x766391,0x553F73,0x322843,0x412F54,0x6F5C83,0xF3CFFF,0xC9A6E5)
        case .seaGlass:  return Shades(0x4E7A80,0x355964,0x193A45,0x29434A,0x4E7579,0xB3F5E5,0x97D6CB)
        case .deepSea:   return Shades(0x345D87,0x213C65,0x132745,0x263953,0x4C618A,0xB3E6FF,0x9FCDED)
        case .leaf:      return Shades(0x587647,0x355843,0x1D382F,0x293E33,0x5B7259,0xD1ECB2,0xA8CA87)
        case .dune:      return Shades(0x906C51,0x644B40,0x382C28,0x462F2B,0x755849,0xFFE0A4,0xD8BD87)
        case .orchard:   return Shades(0x736D46,0x4E593F,0x30372B,0x3C4430,0x6A7151,0xF2EFBA,0xD1D59B)
        case .lagoon:    return Shades(0x39787A,0x245E63,0x143B44,0x20444A,0x4A747E,0x9BFBDD,0x9ADACD)
        case .tropical:  return Shades(0x925D74,0x563C67,0x362943,0x473452,0x765A78,0xFFD1BB,0xD9A9BB)
        }
    }
    static var palette:Shades {colors(Preferences.shared.value.theme)}
    static var light:Double {0.64 + 0.39*Preferences.shared.value.luminance}
    static var base:UIColor {UIColor(rgb:palette.base,shift:light)}
    static var panel:UIColor {UIColor(rgb:palette.panel,shift:light)}
    static var line:UIColor {UIColor(rgb:palette.stroke,shift:light)}
    static let white = UIColor(rgb:0xF3F7FF), muted = UIColor(rgb:0xC9D8E9), green = UIColor(rgb:0x92E9BB), red = UIColor(rgb:0xB73754)
    static var teal:UIColor {
        switch Preferences.shared.value.accent {
        case .theme:return UIColor(rgb:palette.accent)
        case .ice:return UIColor(rgb:0xA5DBFF)
        case .mint:return UIColor(rgb:0xA5EFC9)
        case .lilac:return UIColor(rgb:0xE4C6FF)
        case .amber:return UIColor(rgb:0xFADEA3)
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
    static let day:DateFormatter = {let f=DateFormatter(); f.locale=Locale(identifier:"ru_RU"); f.setLocalizedDateFormatFromTemplate("d MMMM y"); return f}()
    static let editTime:DateFormatter = {let f=DateFormatter(); f.locale=Locale(identifier:"ru_RU"); f.setLocalizedDateFormatFromTemplate("d MMM HH:mm"); return f}()
    static func label(_ size:CGFloat,_ weight:UIFont.Weight = .regular,_ color:UIColor = Night.white)->UILabel {
        let l=UILabel(); l.textColor=color; l.font=UIFontMetrics.default.scaledFont(for:.systemFont(ofSize:size,weight:weight)); l.adjustsFontForContentSizeCategory=true; return l
    }
    static func navigation(_ nav:UINavigationController?){
        guard let nav=nav else{return}
        let ap=UINavigationBarAppearance(); ap.configureWithTransparentBackground()
        ap.backgroundEffect=UIBlurEffect(style:.systemUltraThinMaterialDark)
        ap.backgroundColor=base.withAlphaComponent(0.65)
        ap.titleTextAttributes=[.foregroundColor:white,.font:UIFont.systemFont(ofSize:18,weight:.semibold)]
        ap.shadowColor = .clear
        nav.navigationBar.standardAppearance=ap; nav.navigationBar.scrollEdgeAppearance=ap; nav.navigationBar.compactAppearance=ap
        nav.navigationBar.tintColor=teal; nav.view.tintColor=teal
    }
    static func panelize(_ surface:UIView, radius:CGFloat=18,opacity:CGFloat=0.93){
        surface.backgroundColor=panel.withAlphaComponent(opacity)
        surface.layer.cornerRadius=radius; surface.layer.cornerCurve = .continuous
        surface.layer.borderWidth=1; surface.layer.borderColor=line.withAlphaComponent(0.80).cgColor
    }
    static func swatch(_ theme:ThemeChoice)->UIImage {
        let d=colors(theme)
        return UIGraphicsImageRenderer(size:CGSize(width:23,height:23)).image{ctx in
            UIBezierPath(roundedRect:CGRect(x:0,y:0,width:23,height:23),cornerRadius:7).addClip()
            UIColor(rgb:d.start).setFill(); ctx.fill(CGRect(x:0,y:0,width:23,height:23))
            UIColor(rgb:d.panel).setFill(); ctx.fill(CGRect(x:0,y:12,width:23,height:11))
            let circle=UIBezierPath(ovalIn:CGRect(x:13,y:4,width:6,height:6)); UIColor(rgb:d.accent).setFill(); circle.fill()
        }.withRenderingMode(.alwaysOriginal)
    }
}

extension UIViewController {
    func sky(){
        view.backgroundColor=Night.base; view.tintColor=Night.teal
        if let layer=view.subviews.first as? Sky {layer.updateColors(); return}
        let scenery=Sky(frame:view.bounds); scenery.autoresizingMask=[.flexibleWidth,.flexibleHeight]; view.insertSubview(scenery,at:0)
    }
    func problem(_ error:Error, title:String="Не удалось сохранить"){notice(title,error.localizedDescription)}
    func notice(_ title:String,_ message:String){
        guard viewIfLoaded?.window != nil else{return}
        let a=UIAlertController(title:title,message:message,preferredStyle:.alert)
        a.addAction(UIAlertAction(title:"Понятно",style:.default)); present(a,animated:true)
    }
    func importReport(_ issues:[String],successes:Int){
        if issues.isEmpty{return}
        let headline=successes==0 ? "Не удалось добавить" : "Добавлено: \(successes)"
        let details=Array(issues.prefix(3)).joined(separator:"\n")+(issues.count>3 ? "\nИ ещё: \(issues.count-3)" : "")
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
        case .whiteGold:return UIColor(rgb:0xFFF0CB)
        case .coral:return UIColor(rgb:0xFFA590)
        case .lavender:return UIColor(rgb:0xDACBFA)
        case .rosewood:return UIColor(rgb:0xC6A4BC)
        case .cyan:return UIColor(rgb:0x88E4FF)
        case .iceBlue:return UIColor(rgb:0xAEDFFF)
        case .periwinkle:return UIColor(rgb:0xADB8FF)
        case .peach:return UIColor(rgb:0xFFBA93)
        case .lime:return UIColor(rgb:0xD3ED9D)
        case .pink:return UIColor(rgb:0xFF9EEF)
        case .gold:return UIColor(rgb:0xF6DB8B)
        case .aqua:return UIColor(rgb:0x99F7E5)
        }
    }
}

private enum BundledTypeface {
    struct Row:Decodable {let id:String,display:String,postscript:String}
    static let rows:[Row] = {
        guard let url=Bundle.main.url(forResource:"Credits",withExtension:"json",subdirectory:"Fonts"),
              let data=try? Data(contentsOf:url), let entries=try? JSONDecoder().decode([Row].self,from:data) else{return []}
        return entries
    }()
    static let legacy=["Manrope","Literata","Oswald","Exo2","RubikMonoOne"]
}
extension Face {
    static var allBundled:[Face] {
        Face.bundled+BundledTypeface.rows.filter{!BundledTypeface.legacy.contains($0.id)}.map{.builtIn($0.id)}
    }
    var title:String {
        switch self {
        case .manrope:return "Manrope"
        case .literata:return "Literata"
        case .oswald:return "Oswald"
        case .exo:return "Exo 2"
        case .rubik:return "Rubik Mono One"
        case .builtIn(let id):return BundledTypeface.rows.first{$0.id==id}?.display ?? id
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
        case .builtIn(let id):return BundledTypeface.rows.first{$0.id==id}?.postscript
        case .imported(let id):return FontShelf.shared.font(id)?.postScript
        }
    }
    func font(_ level:Level, size:CGFloat?=nil)->UIFont {
        let point=size ?? (level == .heading ? 28 : 18)
        var base=name.flatMap{UIFont(name:$0,size:point)} ?? .systemFont(ofSize:point,weight:level == .heading ? .bold : .regular)
        if Self.bundled.contains(self),self != .rubik,name.flatMap({UIFont(name:$0,size:point)}) != nil {
            let weight:Double=level == .heading ? 670 : (self == .manrope ? 460:400)
            let descriptor=base.fontDescriptor.addingAttributes([UIFontDescriptor.AttributeName(rawValue:kCTFontVariationAttribute as String):[NSNumber(value:0x77676874):NSNumber(value:weight)]])
            base=UIFont(descriptor:descriptor,size:point)
        }
        return UIFontMetrics(forTextStyle:level == .heading ? .title2:.body).scaledFont(for:base,maximumPointSize:level == .heading ? 54 : 40)
    }
}
