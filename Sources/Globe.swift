import SwiftUI
import MetalKit
import QuartzCore

struct Node {
    var xy:SIMD4<Float>
    var tint:SIMD4<Float>
}
struct Uniforms {
    var view,world,meta:SIMD4<Float>
}
func slot(_ size:CGSize,_ count:Int,_ i:Int) -> (CGFloat,CGFloat,CGFloat) {
    let columns=count<=3 ? count : 3
    let rows=(count+columns-1)/columns
    let row=i/columns
    let here=min(columns,count-row*columns)
    let w=size.width/CGFloat(columns),h=(size.height-16)/CGFloat(rows)
    let r=min(w*0.302,(h-45)*0.406,138)
    let x=size.width/2+w*(CGFloat(i%columns)-CGFloat(here-1)/2)
    return (x,8+h*(CGFloat(row)+0.5)-18,r)
}

final class Cosmos:MTKView,MTKViewDelegate {
    var errorHandler:((String)->Void)?
    var loadError:String?
    var queue:MTLCommandQueue!
    var earth:MTLBuffer!
    var sky,tiles,ring:MTLRenderPipelineState!
    var texture:MTLTexture!
    var nodes=[Node]()
    var tileCount=0
    var libraryID:UUID?, progressTiles = -1
    var started=CACurrentMediaTime(),last=CACurrentMediaTime(),time=0.0
    var replay=0,playing=true,planets=false,scanning=false
    var yaw=1.96,tilt=0.36,zoom=1.0,morph=0.0,review:Float=0
    var dragging=false, story=0
    override init(frame:NSRect,device:MTLDevice?){
        super.init(frame:frame,device:device)
        guard let device else {loadError="이 Mac에서 Metal을 시작할 수 없어요.";return}
        do {
            guard let url=Bundle.main.url(forResource:"Orbit",withExtension:"metal"),
                  let land=Bundle.main.url(forResource:"Earth",withExtension:"bin") else {throw ScanError("그래픽 파일이 없습니다.")}
            let data=try Data(contentsOf:land)
            earth=data.withUnsafeBytes { p in device.makeBuffer(bytes:p.baseAddress!,length:data.count,options:[]) }
            let lib=try device.makeLibrary(source:String(contentsOf:url,encoding:.utf8),options:nil)
            func pipe(_ vs:String,_ fs:String,_ blend:Bool)throws->MTLRenderPipelineState {
                let d=MTLRenderPipelineDescriptor()
                d.vertexFunction=lib.makeFunction(name:vs);d.fragmentFunction=lib.makeFunction(name:fs)
                let c=d.colorAttachments[0]!
                c.pixelFormat = .bgra8Unorm;c.isBlendingEnabled=blend
                c.sourceRGBBlendFactor = .sourceAlpha
                c.destinationRGBBlendFactor = .oneMinusSourceAlpha
                c.sourceAlphaBlendFactor = .one
                c.destinationAlphaBlendFactor = .oneMinusSourceAlpha
                return try device.makeRenderPipelineState(descriptor:d)
            }
            sky=try pipe("sky","background",false)
            tiles=try pipe("photos","pixel",true)
            ring=try pipe("ring","pixel",true)
            queue=device.makeCommandQueue()
            colorPixelFormat = .bgra8Unorm
            preferredFramesPerSecond=30
            delegate=self;isPaused=false
        } catch {loadError=error.localizedDescription}
    }
    required init(coder:NSCoder){fatalError()}
    override var acceptsFirstResponder:Bool {true}
    override func mouseDown(with event:NSEvent){dragging=true}
    override func mouseUp(with event:NSEvent){dragging=false}
    override func mouseDragged(with event:NSEvent){
        yaw-=Double(event.deltaX)*0.009;tilt=max(-1.3,min(1.3,tilt+Double(event.deltaY)*0.009))
    }
    override func scrollWheel(with event:NSEvent){zoom=max(0.65,min(1.26,zoom+Double(event.scrollingDeltaY)*0.006))}
    override func magnify(with event:NSEvent){zoom=max(0.65,min(1.26,zoom+Double(event.magnification)))}
    override func resetCursorRects(){addCursorRect(bounds,cursor: .openHand)}
    func update(_ data:Library,_ phase:Phase?,_ token:Int,_ run:Bool,_ split:Bool,_ ratio:Float){
        let n=phase?.tiles.count ?? -1
        scanning=phase != nil;planets=split && !scanning;playing=run;review=ratio
        if replay != token || data.id != libraryID {
            yaw=1.96;tilt=0.36;zoom=1;time=0;morph=0;started=CACurrentMediaTime();replay=token
        }
        if libraryID == data.id && (n==progressTiles || (n>0 && progressTiles>0 && n<progressTiles+10)){return}
        guard let device else{return}
        libraryID=data.id;progressTiles=n
        var pictures=[Data]();nodes=[]
        let by=data.byKind
        for kind in data.kinds {
            let group=(by[kind] ?? []).filter{!$0.thumb.isEmpty}
            let count=min(256/max(1,by.count),group.count)
            nodes.append(Node(xy:SIMD4(0,0,0,Float(pictures.count)),tint:SIMD4(kind.rgb,Float(count))))
            for i in 0..<count {pictures.append(group[i*group.count/count].thumb)}
        }
        for i in nodes.indices where nodes[i].tint.w==0 {
            nodes[i].xy.w=0;nodes[i].tint.w=1
        }
        if pictures.isEmpty,let img=Bundle.main.url(forResource:"Orbit",withExtension:"icns"),let data=try? Data(contentsOf:img){pictures=[data]}
        if let phase,!phase.tiles.isEmpty {pictures=phase.tiles}
        tileCount=pictures.count
        let side=1024
        var bytes=[UInt8](repeating:0,count:side*side*4)
        bytes.withUnsafeMutableBytes{p in
            guard let c=CGContext(data:p.baseAddress,width:side,height:side,bitsPerComponent:8,bytesPerRow:4*side,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{return}
            c.interpolationQuality = .high
            for (i,d) in pictures.enumerated(){
                guard let src=CGImageSourceCreateWithData(d as CFData,nil),let pic=CGImageSourceCreateImageAtIndex(src,0,nil) else{continue}
                let x=(i%16)*64,y=side-(i/16+1)*64, w=CGFloat(pic.width),h=CGFloat(pic.height),s=64/min(w,h)
                c.saveGState();c.clip(to:CGRect(x:x,y:y,width:64,height:64))
                c.draw(pic,in:CGRect(x:CGFloat(x+32)-w*s/2,y:CGFloat(y+32)-h*s/2,width:w*s,height:h*s))
                c.restoreGState()
            }
        }
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:side,height:side,mipmapped:false)
        d.usage = .shaderRead
        texture=device.makeTexture(descriptor:d)
        bytes.withUnsafeBytes{p in texture?.replace(region:MTLRegionMake2D(0,0,side,side),mipmapLevel:0,withBytes:p.baseAddress!,bytesPerRow:side*4)}
    }
    func mtkView(_ view:MTKView,drawableSizeWillChange size:CGSize){}
    func draw(in view:MTKView){
        let now=CACurrentMediaTime(),dt=min(0.08,now-last);last=now
        guard bounds.width>1,bounds.height>1,texture != nil,earth != nil,!nodes.isEmpty,let queue,let buf=queue.makeCommandBuffer(),let pass=currentRenderPassDescriptor,let drawable=currentDrawable,let enc=buf.makeRenderCommandEncoder(descriptor:pass) else{return}
        if playing && !dragging {time+=dt;yaw+=dt*0.051}
        let form=min(1,(now-started)/2.25)
        morph=min(1,max(0,morph+dt*(planets ? (story==3 ? 0.52:0.79) : -0.96)))
        let m=morph*morph*(3-2*morph)
        encode(enc,form:form,m:m)
        enc.endEncoding();buf.present(drawable);buf.commit()
    }
    func encode(_ enc:MTLRenderCommandEncoder,form:Double,m:Double){
        let scanTime = scanning ? Float(time+1) : (story==2 ? Float(4.4+max(0,time-2.35)*1.65) : 0)
        var un=Uniforms(view:SIMD4(Float(bounds.width),Float(bounds.height),Float(time),Float(yaw)),
                        world:SIMD4(Float(tilt),Float(form),Float(m),Float(zoom)),
                        meta:SIMD4(Float(tileCount),Float(nodes.count),scanTime,review))
        for i in nodes.indices {
            let (x,y,r)=slot(bounds.size,nodes.count,i)
            nodes[i].xy.x=Float(x-bounds.width/2);nodes[i].xy.y=Float(bounds.height/2-y);nodes[i].xy.z=Float(r)
        }
        enc.setVertexBytes(&un,length:MemoryLayout<Uniforms>.stride,index:0)
        enc.setFragmentBytes(&un,length:MemoryLayout<Uniforms>.stride,index:0)
        nodes.withUnsafeBytes {p in
            enc.setVertexBytes(p.baseAddress!,length:p.count,index:1);enc.setFragmentBytes(p.baseAddress!,length:p.count,index:1)
        }
        enc.setRenderPipelineState(sky)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6)
        enc.setVertexBuffer(earth,offset:0,index:2)
        enc.setFragmentTexture(texture,index:0)
        enc.setRenderPipelineState(tiles)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6,instanceCount:earth.length/8)
        if m<1 {
            enc.setRenderPipelineState(ring)
            enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:6,instanceCount:450)
        }
    }
}
struct PlanetStage:NSViewRepresentable {
    let library:Library,phase:Phase?,token:Int,run:Bool,split:Bool,ratio:Float,story:Int
    @Binding var failure:String?
    func makeNSView(context:Context)->Cosmos {
        let c=Cosmos(frame:.zero,device:MTLCreateSystemDefaultDevice())
        if let e=c.loadError {DispatchQueue.main.async{failure=e}}
        return c
    }
    func updateNSView(_ v:Cosmos,context:Context){v.story=story;v.update(library,phase,token,run,split,ratio)}
    static func dismantleNSView(_ v:Cosmos,coordinator:()){v.isPaused=true;v.delegate=nil}
}
