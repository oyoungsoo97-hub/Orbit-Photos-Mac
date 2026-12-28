import Foundation
import AppKit
import UniformTypeIdentifiers
@main struct Benchmark {
    static func main() throws {
        let options=CommandLine.arguments
        let dir=URL(fileURLWithPath:options[1],isDirectory:true)
        if options.count>3 && ["prepare","prepare960"].contains(options[2]) {
            let large=options[2]=="prepare960"
            try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
            let url=URL(fileURLWithPath:options[3])
            let atlas=CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(url as CFURL,nil)!,0,nil)!
            let side=CGFloat(atlas.width)/4
            for i in 0..<(large ? 960:240) {
                try autoreleasepool {
                    let j=i%16
                    let frame=CGRect(x:CGFloat(j%4)*side+2,y:CGFloat(j/4)*side+2,width:side-4,height:side-4)
                    let pic=atlas.cropping(to:frame)!
                    let name=(i%21 == 0 ? "Screenshot-" : "DSC-")+String(format:"%04d.jpg",i)
                    let dstURL=dir.appendingPathComponent(name)
                    let ctx=CGContext(data:nil,width:1280,height:960,bitsPerComponent:8,bytesPerRow:1280*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
                    let zoom=Double(i/16)*(large ? 6:18)
                    ctx.draw(pic,in:CGRect(x:-zoom,y:-(Double(i*31%290)+zoom),width:1280+zoom*2,height:1280+zoom*2))
                    if large && i%21==0 {
                        let t=NSAttributedString(string:"회의 project meeting  \(i)   서울역 BUS TICKET 예약 2026년 12월",attributes:[.font:NSFont.systemFont(ofSize:47,weight:.bold),.foregroundColor:NSColor.black])
                        ctx.setFillColor(gray:0.98,alpha:1)
                        ctx.fill(CGRect(x:0,y:0,width:1280,height:440))
                        NSGraphicsContext.saveGraphicsState()
                        NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:false)
                        t.draw(at:NSPoint(x:35,y:80))
                        NSGraphicsContext.restoreGraphicsState()
                    }
                    let dst=CGImageDestinationCreateWithURL(dstURL as CFURL,UTType.jpeg.identifier as CFString,1,nil)!
                    CGImageDestinationAddImage(dst,ctx.makeImage()!,[kCGImageDestinationLossyCompressionQuality:0.87] as CFDictionary)
                    if !CGImageDestinationFinalize(dst){throw ScanError("jpeg error")}
                }
            }
            return
        }
        let proc=ProcessInfo.processInfo
        print("cores",proc.activeProcessorCount,"memory",proc.physicalMemory/1_073_741_824)
        let start=proc.systemUptime
        var prev=""
        #if LEGACY
        let task=Analyzer(Stopper()){p in
            if prev != p.title {
                print(String(format:"%.2fs",proc.systemUptime-start),p.title,p.total)
                prev=p.title
            }
        }
        #else
        var previews=0
        var active=false
        var last=0
        let cache=options.count>2 ? URL(fileURLWithPath:options[2]) : nil
        let task=Analyzer(Stopper(),cacheRoot:cache,workers:options.count>3 ? Int(options[3]):nil){p in
            if prev != p.title {
                print(String(format:"%.2fs",proc.systemUptime-start),p.title,p.total,"workers",p.workers)
                prev=p.title
                last=0
            }
            if p.step==1 && p.live?.photo != nil {previews+=1}
            if p.step==1 && !p.active.isEmpty{active=true}
            precondition(last<=p.n)
            last=p.n
        }
        #endif
        #if LEGACY
        let data=try task.load(folder:dir,span:.all,network:false)
        let inspected=data.items.count
        #else
        let quick=proc.environment["ORBIT_EXACT"]=="1"
        let data=try task.load(folder:dir,span:.all,network:false,exactOnly:quick)
        let inspected=data.exactScope ?? data.items.count
        if quick {
            precondition(!data.groups.isEmpty && data.groups.allSatisfy{$0.exact})
            print("inspected",inspected,"confirmed",data.items.count)
        }
        #endif
        let time=proc.systemUptime-start
        print(String(format:"%.3fs %.1f photos/s",time,Double(inspected)/time),"images",data.items.count,"groups",data.groups.count,"visionFailures",data.visionFailures,"skipped",data.skipped)
        print(data.byKind.map{($0.key.name,$0.value.count)}.sorted{$0.1>$1.1})
        if let file=ProcessInfo.processInfo.environment["ORBIT_REPORT"] {
            let labels=data.items.map{[$0.input.name,$0.kind.name,$0.sub].joined(separator:"|")}.sorted()
            let bins=data.groups.map{($0.exact ? "E":"S")+" "+$0.shots.map{$0.input.name}.sorted().joined(separator:",")}.sorted()
            let suggestions=data.proposals.map{[$0.shot.input.name,$0.reason.rawValue,$0.compare?.input.name ?? ""].joined(separator:"|")}.sorted()
            try (labels+bins+suggestions).joined(separator:"\n").write(toFile:file,atomically:true,encoding:.utf8)
        }
        #if !LEGACY
        print("cached",data.reused,"shared",data.shared,"working",data.usedCache,"live samples",previews,"active",active)
        if cache != nil && !data.usedCache {exit(4)}
        if previews==0 {exit(5)}
        #endif
        let expected=ProcessInfo.processInfo.environment["ORBIT_EXPECTED"].flatMap{Int($0)} ?? 240
        guard inspected==expected && data.visionFailures==0 && data.skipped==0 else {exit(2)}
    }
}
