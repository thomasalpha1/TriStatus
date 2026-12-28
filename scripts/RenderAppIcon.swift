// Reproducible app identity artwork. Does not read hardware or alter menu bar rendering.
import AppKit
let root = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
func c(_ h: UInt32, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: CGFloat((h >> 16)&255)/255, green: CGFloat((h >> 8)&255)/255, blue: CGFloat(h&255)/255, alpha:a) }
func lineArc(_ center:NSPoint,_ radius:CGFloat,_ start:CGFloat,_ end:CGFloat,_ width:CGFloat,_ color:NSColor){
 let p=NSBezierPath();p.appendArc(withCenter:center,radius:radius,startAngle:start,endAngle:end,clockwise:false);p.lineWidth=width;p.lineCapStyle = .round;color.setStroke();p.stroke()
}
func icon(size:Int)->NSBitmapImageRep {
 let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size,pixelsHigh:size,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
 NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:rep)
 let t=AffineTransform(scale:CGFloat(size)/512);(t as NSAffineTransform).concat()
 let box=NSRect(x:38,y:38,width:436,height:436)
 let shape=NSBezierPath(roundedRect:box,xRadius:98,yRadius:98)
 NSGraphicsContext.saveGraphicsState();let sh=NSShadow();sh.shadowColor=NSColor.black.withAlphaComponent(0.17);sh.shadowBlurRadius=18;sh.shadowOffset=NSSize(width:0,height:-8);sh.set();c(0x0D1D36).setFill();shape.fill();NSGraphicsContext.restoreGraphicsState()
 NSGradient(starting:c(0x0D1D36),ending:c(0x24476F))!.draw(in:shape,angle:90)
 c(0xFFFFFF,0.32).setStroke();shape.lineWidth=1.5;shape.stroke()
 // TriStatus's existing visual vocabulary, expressed as a fixed app identity.
 lineArc(NSPoint(x:256,y:264),143,-30,210,24,NSColor.white)
 lineArc(NSPoint(x:256,y:221),78,44,136,22,NSColor.white)
 lineArc(NSPoint(x:256,y:221),46,44,136,21,NSColor.white)
 NSColor.white.setFill();NSBezierPath(ovalIn:NSRect(x:245,y:219,width:22,height:22)).fill()
 for (x,y) in [(193.0,135.0),(235.0,122.0),(277.0,122.0),(319.0,135.0)] {
  NSColor.white.setFill();NSBezierPath(ovalIn:NSRect(x:x-11.5,y:y-11.5,width:23,height:23)).fill()
 }
 NSGraphicsContext.restoreGraphicsState();return rep
}
for pt in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(pt)x\(pt)" + (scale == 2 ? "@2x" : "") + ".png"
        let data = icon(size: pt * scale).representation(using: .png, properties: [:])!
        try data.write(to: root.appendingPathComponent(name))
    }
}
