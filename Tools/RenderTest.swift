import MetalKit
import UniformTypeIdentifiers
import AppKit
import AVFoundation
@main struct ValidateMetal {
    @MainActor static func main() throws {
        let lib=Library.sample()
        guard lib.items.count==19,let device=MTLCreateSystemDefaultDevice() else {throw ScanError("sample or device not found")}
        let stage=Cosmos(frame:NSRect(x:0,y:0,width:900,height:530),device:device)
        stage.isPaused=true
        guard stage.loadError==nil else{throw ScanError(stage.loadError!)}
        stage.update(lib,nil,1,false,false,0.16)
        let w=1440,h=848
        let td=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:w,height:h,mipmapped:false)
        td.storageMode = .shared;td.usage = [.renderTarget]
        let texture=device.makeTexture(descriptor:td)!
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        let movie=CommandLine.arguments.contains("--movie")
        let writer=try AVAssetWriter(outputURL:URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent("Orbit-Preview.mp4"),fileType:.mp4)
        let input=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:w,AVVideoHeightKey:h,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:10500000,AVVideoAllowFrameReorderingKey:false]])
        let adapter=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:w,kCVPixelBufferHeightKey as String:h])
        if movie {writer.add(input);guard writer.startWriting() else{throw ScanError("encoder failed")};writer.startSession(atSourceTime:.zero)}
        for i in 0..<(movie ? 393:3) {
            try autoreleasepool {
            let t=Double(i)/30.0
            let f=min(1.0,t/2.25)
            let n=max(0.0,min(1.0,min((t-4.65)*0.52,(11.042-t)*0.96)))
            let p=movie ? n*n*(3-2*n) : [0.0,0.49,1.0][i]
            stage.time=movie ? t:3.0
            stage.yaw=movie ? 1.96+t*0.051 : 1.94
            stage.story=movie && t>2.35 && t<4.65 ? 2:0
            let buf=stage.queue.makeCommandBuffer()!
            let enc=buf.makeRenderCommandEncoder(descriptor:pass)!
            stage.encode(enc,form:movie ? f:1.0,m:p)
            enc.endEncoding();buf.commit();buf.waitUntilCompleted()
            if let error=buf.error {throw error}
            if movie {
                guard let pool=adapter.pixelBufferPool else {throw ScanError("no pool")}
                var frame:CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil,pool,&frame)
                guard let frame else {throw ScanError("missing frame")}
                CVPixelBufferLockBaseAddress(frame,[])
                texture.getBytes(CVPixelBufferGetBaseAddress(frame)!,bytesPerRow:CVPixelBufferGetBytesPerRow(frame),from:MTLRegionMake2D(0,0,w,h),mipmapLevel:0)
                CVPixelBufferUnlockBaseAddress(frame,[])
                while !input.isReadyForMoreMediaData && writer.status == .writing {Thread.sleep(forTimeInterval:0.005)}
                guard adapter.append(frame,withPresentationTime:CMTime(value:Int64(i),timescale:30)) else {throw ScanError("append failed")}
                return
            }
            var data=[UInt8](repeating:0,count:w*h*4)
            data.withUnsafeMutableBytes {p in texture.getBytes(p.baseAddress!,bytesPerRow:w*4,from:MTLRegionMake2D(0,0,w,h),mipmapLevel:0)}
            let prov=CGDataProvider(data:Data(data) as CFData)!
            let img=CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue),provider:prov,decode:nil,shouldInterpolate:false,intent:.defaultIntent)!
            let path=URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent("scene-\(i).png")
            let d=CGImageDestinationCreateWithURL(path as CFURL,UTType.png.identifier as CFString,1,nil)!
            CGImageDestinationAddImage(d,img,nil);guard CGImageDestinationFinalize(d) else{throw ScanError("write failed")}
            print("PASS",path.lastPathComponent)
            }
        }
        if movie {
            input.markAsFinished()
            let signal=DispatchSemaphore(value:0)
            writer.finishWriting {signal.signal()}
            _=signal.wait(timeout:.now()+20)
            guard writer.status == .completed else {throw ScanError("movie not finished")}
            print("PASS preview")
        }
    }
}
