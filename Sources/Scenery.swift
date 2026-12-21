import UIKit
import ImageIO

// Transcode selected images to local, bounded JPEG without original metadata.
enum BackdropFiles {
    private static let previews=NSCache<NSUUID,UIImage>()
    private static func url(_ id:UUID)->URL{
        AppFiles.home.appendingPathComponent("Backdrops",isDirectory:true).appendingPathComponent(id.uuidString+".jpg")
    }
    static func image(_ id:UUID)->UIImage?{
        if let result=previews.object(forKey:id as NSUUID){return result}
        guard let result=UIImage(contentsOfFile:url(id).path) else{return nil}
        previews.setObject(result,forKey:id as NSUUID); return result
    }
    static func install(_ file:URL)throws->UUID{
        let scoped=file.startAccessingSecurityScopedResource()
        defer{if scoped{file.stopAccessingSecurityScopedResource()}}
        let props=try file.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey])
        guard props.isRegularFile==true,props.isSymbolicLink != true,(props.fileSize ?? Int.max)<=40*1024*1024,
              let source=CGImageSourceCreateWithURL(file as CFURL,[kCGImageSourceShouldCache:false] as CFDictionary),
              let image=CGImageSourceCreateThumbnailAtIndex(source,0,[
                kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,
                kCGImageSourceThumbnailMaxPixelSize:1900,
                kCGImageSourceShouldCacheImmediately:true
              ] as CFDictionary),let data=UIImage(cgImage:image).jpegData(compressionQuality:0.87) else {
            throw NSError(domain:"MySonText.Backdrop",code:1,userInfo:[NSLocalizedDescriptionKey:"Выбери обычное изображение размером до 40 МБ."])
        }
        let id=UUID(), target=url(id)
        try FileManager.default.createDirectory(at:target.deletingLastPathComponent(),withIntermediateDirectories:true)
        try data.write(to:target,options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
        return id
    }
    static func discard(_ id:UUID?){
        guard let id=id else{return}
        previews.removeObject(forKey:id as NSUUID); try? FileManager.default.removeItem(at:url(id))
    }
}

// One static vector background and 43 independent CA keyframes; no redraw timer.
final class Sky:UIView {
    private let landscape=Landscape(), picture=UIImageView(), veil=CAGradientLayer(), flakes=SnowField()
    private var shownImage:UUID?, shownTheme:ThemeChoice?,shownLight:Double?
    override init(frame:CGRect){
        super.init(frame:frame)
        isUserInteractionEnabled=false; accessibilityElementsHidden=true; clipsToBounds=true
        landscape.contentMode = .redraw
        picture.contentMode = .scaleAspectFill; picture.clipsToBounds=true; picture.isHidden=true
        addSubview(landscape); addSubview(picture)
        layer.addSublayer(veil); layer.addSublayer(flakes)
        veil.locations=[0,0.52,1]; veil.startPoint=CGPoint(x:0.5,y:0); veil.endPoint=CGPoint(x:0.5,y:1)
        let n=NotificationCenter.default
        n.addObserver(self,selector:#selector(changed),name:Preferences.changed,object:Preferences.shared)
        n.addObserver(self,selector:#selector(motionChanged),name:UIAccessibility.reduceMotionStatusDidChangeNotification,object:nil)
        n.addObserver(self,selector:#selector(motionChanged),name:UIApplication.didBecomeActiveNotification,object:nil)
        n.addObserver(self,selector:#selector(stopMotion),name:UIApplication.willResignActiveNotification,object:nil)
        updateColors()
    }
    required init?(coder:NSCoder){fatalError()}
    override func layoutSubviews(){
        super.layoutSubviews()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        landscape.frame=bounds; picture.frame=bounds; veil.frame=bounds; flakes.frame=bounds
        CATransaction.commit(); motionChanged()
    }
    override func didMoveToWindow(){super.didMoveToWindow(); motionChanged()}
    @objc private func changed(){updateColors()}
    @objc private func motionChanged(){
        let settings=Preferences.shared.value
        let live=window != nil && UIApplication.shared.applicationState == .active
        flakes.reconcile(size:bounds.size,enabled:live && settings.theme.isWinter && settings.snowEnabled && !UIAccessibility.isReduceMotionEnabled)
    }
    @objc private func stopMotion(){flakes.reconcile(size:bounds.size,enabled:false)}
    func updateColors(){
        let options=Preferences.shared.value
        if shownTheme != options.theme || shownLight != options.luminance {
            landscape.preset=options.theme; landscape.setNeedsDisplay()
            shownTheme=options.theme; shownLight=options.luminance
        }
        if shownImage != options.backgroundID {
            shownImage=options.backgroundID; picture.image=options.backgroundID.flatMap{BackdropFiles.image($0)}
            picture.isHidden=picture.image==nil
        }
        let custom = picture.image != nil
        let customDark = 0.72-0.21*options.luminance
        CATransaction.begin(); CATransaction.setDisableActions(true)
        veil.isHidden = !custom
        veil.colors = [Night.base.withAlphaComponent(customDark).cgColor,
                       UIColor.black.withAlphaComponent(customDark*0.75).cgColor,
                       Night.base.withAlphaComponent(customDark+0.12).cgColor]
        CATransaction.commit()
        motionChanged()
    }
}

private final class Landscape:UIView {
    var preset=ThemeChoice.frost
    override func draw(_ rect:CGRect){
        guard let g=UIGraphicsGetCurrentContext(),bounds.width>0,bounds.height>0 else{return}
        let w=bounds.width,h=bounds.height,s=Night.colors(preset),light=Night.light
        let cs=CGColorSpaceCreateDeviceRGB()
        let upper=UIColor(rgb:s.start,shift:light),mid=UIColor(rgb:s.middle,shift:light),base=UIColor(rgb:s.base,shift:light),mist=UIColor(rgb:s.mist)
        if let gradient=CGGradient(colorsSpace:cs,colors:[upper.cgColor,mid.cgColor,base.cgColor] as CFArray,locations:[0,0.55,1]){
            g.drawLinearGradient(gradient,start:CGPoint(x:w*0.12,y:0),end:CGPoint(x:w*0.65,y:h),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        }
        let lightPoint=CGPoint(x:w*0.76,y:h*0.248)
        let haloColor=preset.isWinter ? UIColor(rgb:s.accent):UIColor(rgb:0xFFCCB1)
        if let glow=CGGradient(colorsSpace:cs,colors:[haloColor.withAlphaComponent(0.35).cgColor,haloColor.withAlphaComponent(0).cgColor] as CFArray,locations:[0,1]){
            g.drawRadialGradient(glow,startCenter:lightPoint,startRadius:0,endCenter:lightPoint,endRadius:w*0.37,options:[])
        }
        g.setFillColor(haloColor.withAlphaComponent(preset.isWinter ? 0.70:0.63).cgColor)
        let moon=w*(preset.isWinter ? 0.068:0.104)
        g.fillEllipse(in:CGRect(x:lightPoint.x-moon/2,y:lightPoint.y-moon/2,width:moon,height:moon))
        if preset == .aurora {
            let beam=UIBezierPath(); beam.move(to:CGPoint(x:-20,y:h*0.29))
            beam.addCurve(to:CGPoint(x:w+20,y:h*0.19),controlPoint1:CGPoint(x:w*0.35,y:h*0.37),controlPoint2:CGPoint(x:w*0.68,y:h*0.16))
            beam.addCurve(to:CGPoint(x:-20,y:h*0.34),controlPoint1:CGPoint(x:w*0.67,y:h*0.23),controlPoint2:CGPoint(x:w*0.34,y:h*0.39))
            haloColor.withAlphaComponent(0.16).setFill(); beam.close(); beam.fill()
        }
        if preset.isWinter{
            for i in 1...31 {
                let x=w*CGFloat((i*193+79)%997)/997, y=h*CGFloat((i*103+39)%731)/1150
                let d:CGFloat=i%5==0 ? 1.8:0.85
                g.setFillColor(UIColor.white.withAlphaComponent(i%5==0 ? 0.63:0.29).cgColor)
                g.fillEllipse(in:CGRect(x:x,y:y,width:d,height:d))
            }
        }
        func p(_ x:CGFloat,_ y:CGFloat)->CGPoint{CGPoint(x:x*w,y:y*h)}
        func sweep(_ y:CGFloat,_ variant:Int,_ color:UIColor){
            let t=CGFloat(variant), b=UIBezierPath(); b.move(to:p(0,y+0.03+t*0.003))
            b.addCurve(to:p(0.35,y+0.03-t*0.006),controlPoint1:p(0.10,y-0.03-t*0.012),controlPoint2:p(0.24,y-0.009+t*0.018))
            b.addCurve(to:p(0.68,y+0.028),controlPoint1:p(0.49,y+0.062-t*0.015),controlPoint2:p(0.57,y-0.069+t*0.011))
            b.addCurve(to:p(1,y-0.036+t*0.007),controlPoint1:p(0.77,y+0.09-t*0.023),controlPoint2:p(0.92,y-0.067+t*0.01))
            b.addLine(to:p(1,1)); b.addLine(to:p(0,1)); b.close(); color.setFill(); b.fill()
        }
        if preset.isWinter{
            let mountain=UIBezierPath(); mountain.move(to:p(0,0.724))
            for (x,y) in [(0.12,0.654),(0.196,0.694),(0.345,0.609),(0.42,0.664),(0.51,0.622),(0.635,0.704),(0.75,0.638),(0.86,0.704),(1.0,0.632)] as [(CGFloat,CGFloat)] {mountain.addLine(to:p(x,y))}
            mountain.addLine(to:p(1,1)); mountain.addLine(to:p(0,1)); mountain.close()
            mist.withAlphaComponent(0.29).setFill(); mountain.fill()
            sweep(0.746,1,mist.withAlphaComponent(0.43)); sweep(0.831,2,base.withAlphaComponent(0.81))
            sweep(0.878,3,mist.withAlphaComponent(0.38)); sweep(0.949,4,mist.withAlphaComponent(0.28))
            for (x,y,scale) in [(0.04,0.889,0.62),(0.09,0.876,0.79),(0.16,0.868,0.37),(0.83,0.899,0.45),(0.90,0.920,0.76),(0.963,0.921,0.96)] as [(CGFloat,CGFloat,CGFloat)]{
                let b=p(x,y),length=w*0.18*scale,width=length*0.54
                let tree=UIBezierPath(); tree.move(to:CGPoint(x:b.x,y:b.y-length))
                for (offset,wide) in [(0.39,0.31),(0.39,0.20),(0.62,0.44),(0.62,0.27),(0.86,0.58)] as [(CGFloat,CGFloat)] {tree.addLine(to:CGPoint(x:b.x+width*wide,y:b.y-length*(1-offset)))}
                tree.addLine(to:CGPoint(x:b.x+width*0.065,y:b.y)); tree.addLine(to:CGPoint(x:b.x-width*0.065,y:b.y))
                for (offset,wide) in [(0.86,0.58),(0.62,0.27),(0.62,0.44),(0.39,0.20),(0.39,0.31)] as [(CGFloat,CGFloat)] {tree.addLine(to:CGPoint(x:b.x-width*wide,y:b.y-length*(1-offset)))}
                tree.close(); base.withAlphaComponent(0.87).setFill(); tree.fill()
                let cap=UIBezierPath(); cap.move(to:CGPoint(x:b.x,y:b.y-length))
                cap.addLine(to:CGPoint(x:b.x+width*0.31,y:b.y-length*0.61)); cap.addLine(to:CGPoint(x:b.x,y:b.y-length*0.70)); cap.addLine(to:CGPoint(x:b.x-width*0.31,y:b.y-length*0.61)); cap.close()
                mist.withAlphaComponent(0.50).setFill(); cap.fill()
            }
        } else {
            sweep(0.68,0,mist.withAlphaComponent(0.20)); sweep(0.756,1,mist.withAlphaComponent(0.21))
            sweep(0.83,2,base.withAlphaComponent(0.74)); sweep(0.922,3,mist.withAlphaComponent(0.25))
            g.setFillColor(haloColor.withAlphaComponent(0.53).cgColor)
            for i in 1...12 {
                let delta=CGFloat(i)/12, x=w*(0.39+0.04*sin(delta*20)),y=h*(0.79+0.15*delta)
                g.fill(CGRect(x:x,y:y,width:w*(0.035+0.09*delta),height:1.2))
            }
        }
    }
}

private final class SnowField:CALayer {
    private var activeSize:CGSize?
    private static let sprites:[CGImage] = [0.50,0.79,1.0].compactMap { opacity in
        let format=UIGraphicsImageRendererFormat(); format.scale=2
        let img=UIGraphicsImageRenderer(size:CGSize(width:8,height:8),format:format).image { context in
            let cg=context.cgContext
            if let halo=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[UIColor.white.withAlphaComponent(CGFloat(opacity)).cgColor,UIColor.white.withAlphaComponent(0).cgColor] as CFArray,locations:[0,1]){
                cg.drawRadialGradient(halo,startCenter:CGPoint(x:4,y:4),startRadius:0,endCenter:CGPoint(x:4,y:4),endRadius:4,options:[])
            }
            cg.setFillColor(UIColor.white.withAlphaComponent(CGFloat(opacity)*0.82).cgColor); cg.fillEllipse(in:CGRect(x:2.8,y:2.8,width:2.4,height:2.4))
        }
        return img.cgImage
    }
    func reconcile(size:CGSize,enabled:Bool){
        guard enabled,size.width>0,size.height>0 else {
            if activeSize != nil{sublayers=nil; activeSize=nil}; return
        }
        guard size != activeSize else{return}
        activeSize=size; sublayers=nil
        let h=size.height,w=size.width,sprites=Self.sprites
        guard sprites.count==3 else{return}
        CATransaction.begin(); CATransaction.setDisableActions(true)
        let particleSizes: [CGFloat] = [3.5, 5.4, 8.0]
        let particleOpacities: [Float] = [0.35, 0.57, 0.79]
        let fallTimes: [Double] = [32, 23, 15]
        for i in 0..<43 {
            let depth=i%3, unit=CGFloat((i*193+113)%997)/997, phase=Double((i*359+57)%997)/997
            let flake=CALayer(); flake.contents=sprites[depth]; flake.contentsGravity = .resizeAspectFill
            let diam=particleSizes[depth]*(0.68+0.56*unit)
            flake.bounds=CGRect(x:0,y:0,width:diam,height:diam)
            flake.opacity=particleOpacities[depth]
            let x=(w+46)*unit-23
            let wind=(CGFloat((i*87)%21)-10)*CGFloat(depth+1)
            let points=(0...8).map { j -> NSValue in
                let t=CGFloat(j)/8
                let swing=CGFloat(depth+1)*3.2*sin(t*CGFloat.pi*3.2+unit*CGFloat.pi*2)
                return NSValue(cgPoint:CGPoint(x:x+t*wind+swing,y:-15+(h+30)*t))
            }
            flake.position=points[0].cgPointValue; addSublayer(flake)
            let fall=CAKeyframeAnimation(keyPath:"position"); fall.values=points
            fall.calculationMode = .linear; fall.repeatCount = .infinity
            fall.duration=fallTimes[depth]*(0.86+0.34*Double(unit))
            fall.beginTime=flake.convertTime(CACurrentMediaTime(),from:nil)-fall.duration*phase
            flake.add(fall,forKey:"drift")
        }
        CATransaction.commit()
    }
}
