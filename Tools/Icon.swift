import AppKit
import CoreGraphics
import UniformTypeIdentifiers
let root=URL(fileURLWithPath:CommandLine.arguments[1])
func draw(_ n:Int,_ name:String) throws{
    let c=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:4*n,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
    func color(_ h:Int,_ a:CGFloat=1)->CGColor{CGColor(red:CGFloat(h>>16)/255,green:CGFloat((h>>8)&255)/255,blue:CGFloat(h&255)/255,alpha:a)}
    let white=color(0xf6ffff)
    func gradient(_ list:[CGColor])->CGGradient { CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:list as CFArray,locations:nil)! }
    let rect=CGRect(x:94,y:98,width:836,height:836)
    let path=CGPath(roundedRect:rect,cornerWidth:194,cornerHeight:194,transform:nil)
    c.saveGState();c.setShadow(offset:CGSize(width:0,height:-12),blur:20,color:color(0x001227,0.42));c.addPath(path);c.fillPath();c.restoreGState()
    c.addPath(path);c.clip()
    c.drawLinearGradient(gradient([color(0x23509a),color(0x102453),color(0x070b28)]),start:CGPoint(x:165,y:965),end:CGPoint(x:756,y:122),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    c.setStrokeColor(color(0xbde2ff,0.45));c.setLineWidth(13);c.addPath(path);c.strokePath()
    c.translateBy(x:512,y:515)
    c.rotate(by:0.38)
    func orbit(){
        c.setStrokeColor(white);c.setLineWidth(30);c.strokeEllipse(in:CGRect(x:-382,y:-122,width:764,height:244))
    }
    orbit()
    c.saveGState()
    c.setShadow(offset:.zero,blur:65,color:color(0x53bdff,0.9));c.setFillColor(color(0x80eaff));c.fillEllipse(in:CGRect(x:-257,y:-257,width:514,height:514))
    c.restoreGState()
    c.saveGState()
    c.addEllipse(in:CGRect(x:-251,y:-251,width:502,height:502));c.clip()
    c.drawRadialGradient(gradient([color(0xdaffff),color(0x6ce1ff),color(0x2483ff),color(0x3132af),color(0x151145)]),startCenter:CGPoint(x:-80,y:166),startRadius:0,endCenter:CGPoint(x:-80,y:166),endRadius:447,options:.drawsAfterEndLocation)
    c.restoreGState()
    c.saveGState();c.clip(to:CGRect(x:-410,y:-200,width:820,height:202));orbit();c.restoreGState()
    c.setFillColor(color(0xffcd6e));c.fillEllipse(in:CGRect(x:231,y:-137,width:99,height:99))
    c.rotate(by:-0.38)
    func star(_ x:CGFloat,_ y:CGFloat,_ s:CGFloat){
        c.saveGState();c.translateBy(x:x,y:y);c.setFillColor(white)
        c.move(to:CGPoint(x:0,y:s));for _ in 0..<4{c.addQuadCurve(to:CGPoint(x:s,y:0),control:CGPoint(x:0.10*s,y:0.10*s));c.rotate(by:-.pi/2)}
        c.fillPath();c.restoreGState()
    }
    star(242,246,79);star(-265,-225,36)
    let dst=CGImageDestinationCreateWithURL(root.appendingPathComponent(name) as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(dst,c.makeImage()!,nil);CGImageDestinationFinalize(dst)
}
for n in [16,32,128,256,512] {
    try draw(n,"icon_\(n)x\(n).png");try draw(2*n,"icon_\(n)x\(n)@2x.png")
}
