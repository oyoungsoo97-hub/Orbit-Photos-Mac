import Vision
import SwiftUI
import AppKit
import UniformTypeIdentifiers

@main struct PerformanceTests {
    static func main() throws {
        setbuf(stdout,nil)
        let options=CommandLine.arguments
        let dir=URL(fileURLWithPath:options[1],isDirectory:true)
        let root=URL(fileURLWithPath:options[2],isDirectory:true)
        let fm=FileManager.default
        let gb:UInt64=1_073_741_824
        precondition(ScanPipeline.workerCount(cores:8,ram:8*gb)==6)
        precondition(ScanPipeline.budget(5,thermal:.nominal,memory:.normal)==5)
        precondition(ScanPipeline.budget(5,thermal:.serious,memory:.normal)==2)
        precondition(ScanPipeline.budget(5,thermal:.nominal,memory:.warning)==2)
        precondition(ScanPipeline.budget(5,thermal:.critical,memory:.normal)==1)
        precondition(ScanPipeline.budget(5,thermal:.nominal,memory:.critical)==1)
        precondition(ScanPipeline.budget(6,thermal:.fair,memory:.normal)==5)
        print("PASS 8 GB worker budget and pressure limits")
        guard !fm.fileExists(atPath:root.path) else{throw ScanError("Pass a fresh output directory")}
        try fm.createDirectory(at:root,withIntermediateDirectories:true)
        let cache=root.appendingPathComponent("Cache",isDirectory:true)
        let subset=root.appendingPathComponent("Input",isDirectory:true)
        try fm.createDirectory(at:subset,withIntermediateDirectories:true)
        for url in try fm.contentsOfDirectory(at:dir,includingPropertiesForKeys:nil) where url.pathExtension=="jpg" {
            try fm.copyItem(at:url,to:subset.appendingPathComponent(url.lastPathComponent))
        }
        let start=ProcessInfo.processInfo.systemUptime
        let stop=Stopper()
        var paused=false
        let worker=Analyzer(stop,cacheRoot:cache){p in
            if !paused && p.n>0 && p.step==1 {
                paused=true;stop.pause(true)
                DispatchQueue.global().asyncAfter(deadline:.now()+0.2){stop.pause(false)}
            }
            if p.step==1 && p.n>=50 {stop.stop()}
        }
        do {_=try worker.load(folder:subset,span:.all,network:false);throw ScanError("missing cancellation")}
        catch is CancellationError {}
        precondition(paused && ProcessInfo.processInfo.systemUptime-start>0.2)
        var snap:Phase?
        let data=try Analyzer(Stopper(),cacheRoot:cache,workers:2){p in
            if p.step==1 && p.live?.kind != nil && p.live?.photo != nil && (snap==nil || p.active.count>=1 && p.rate>0 && p.n<222) && p.n<240 {snap=p}
        }.load(folder:subset,span:.all,network:false)
        print("resume",data.items.count,"reused",data.reused)
        precondition(data.reused>=50 && data.reused<240 && data.items.count==240)
        let updated=subset.appendingPathComponent("DSC-0001.jpg")
        try fm.setAttributes([.modificationDate:Date(timeIntervalSinceNow:-9000)],ofItemAtPath:updated.path)
        let next=try Analyzer(Stopper(),cacheRoot:cache){_ in}.load(folder:subset,span:.all,network:false)
        func labels(_ lib:Library)->[String:Kind] {
            Dictionary(uniqueKeysWithValues:lib.items.map{($0.input.name,$0.kind)})
        }
        let before=labels(data),after=labels(next)
        print("comparison",next.reused,before.keys.filter{before[$0] != after[$0]})
        precondition(next.reused==239 && before==after)
        print("PASS edited item rescanned, 239 hits; kept",next.items.filter{!$0.thumb.isEmpty}.count,"thumbnails")
        try identicalInput(updated,root)
        try consecutiveScreens(root)
        try quickMode(subset,root)
        let observations=try (1...16).map { i in
            let path=subset.appendingPathComponent(String(format:"DSC-%04d.jpg",i))
            let req=VNGenerateImageFeaturePrintRequest();req.revision=VNGenerateImageFeaturePrintRequestRevision2
            try VNImageRequestHandler(url:path,options:[:]).perform([req])
            return req.results!.first!
        }
        var error:Float=0
        for a in observations { for b in observations {
            var v:Float=0
            try a.computeDistance(&v,to:b)
            error=max(error,abs(v-Analyzer.distance(Analyzer.vector(a),Analyzer.vector(b))))
        }}
        print("Vision distance maximum difference",error)
        precondition(error<0.0001)
        try scaleTest()
        guard let snap else{throw ScanError("No visible preview")}
        try dashboard(snap,root)
        Language.current = .de
        let restored=try Analyzer(Stopper(),cacheRoot:cache){_ in}.load(folder:subset,span:.all,network:false)
        precondition(restored.reused==240 && restored.items.contains{$0.insight.hasPrefix("Bildmerkmale")})
        precondition(restored.suggested.count == next.suggested.count)
        print("PASS all 240 results reused in German")
        Language.current = .en
    }
    // Same decoded pixels, different files. The memo can share only inference.
    static func identicalInput(_ url:URL,_ root:URL)throws {
        let dir=root.appendingPathComponent("SamePixels")
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        let raw=try Data(contentsOf:url)
        let img=Input(url:url,name:"fixture").image(512)!
        let imageKey=RecognitionMemo.Key(img,screenshot:false)
        precondition(imageKey != nil && imageKey != RecognitionMemo.Key(img,screenshot:true))
        for i in 0..<18 {
            var bytes=raw
            // Same-size JPEG COM segments with independent payloads
            bytes.insert(contentsOf:[0xff,0xfe,0,3,UInt8(i)],at:2)
            try bytes.write(to:dir.appendingPathComponent("pic-\(i).jpg"))
        }
        let result=try Analyzer(Stopper(),workers:1){_ in}.load(folder:dir,span:.all,network:false)
        precondition(result.items.count==18 && result.shared>=15 && result.reused==0 && result.visionFailures==0)
        precondition(result.groups.count==1 && !result.groups[0].exact)
        precondition(result.proposals.allSatisfy{$0.reason != .equal})
        print("PASS",result.shared,"avoided requests, same pixels never proven identical without byte comparison")
    }
    // Alternate text and blank content on one Vision slot. A previous OCR
    // result must never leak into a later screenshot.
    @MainActor static func consecutiveScreens(_ root:URL)throws {
        let folder=root.appendingPathComponent("Screens")
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        let labels=[("BOOKING FLIGHT","예약·티켓"),("RECEIPT TOTAL","영수증·결제"),("","기타 캡처"),("MEETING","업무"),("CART","쇼핑"),("RECHNUNG","영수증·결제"),("BUCHUNG FLUG","예약·티켓")]
        for (i,pair) in labels.enumerated(){
            let ctx=CGContext(data:nil,width:900,height:520,bitsPerComponent:8,bytesPerRow:3600,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
            ctx.setFillColor(gray:1,alpha:1)
            ctx.fill(CGRect(x:0,y:0,width:900,height:520))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:false)
            let line=NSAttributedString(string:pair.0,attributes:[.font:NSFont.systemFont(ofSize:68,weight:.medium),.foregroundColor:NSColor.black])
            line.draw(at:NSPoint(x:42,y:215))
            NSGraphicsContext.restoreGraphicsState()
            let name=i<5 ? "Screenshot" : "Bildschirmfoto"
            let url=folder.appendingPathComponent("\(name)-\(i).png")
            let dst=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil)!
            CGImageDestinationAddImage(dst,ctx.makeImage()!,nil)
            precondition(CGImageDestinationFinalize(dst))
        }
        let lib=try Analyzer(Stopper(),workers:1){_ in}.load(folder:folder,span:.all,network:false)
        let found=lib.items.sorted{$0.input.name.suffix(5)<$1.input.name.suffix(5)}.map{$0.sub}
        print("Single-slot screenshot recognition",found)
        precondition(found==labels.map{$0.1} && lib.visionFailures==0 && lib.shared==0)
    }
    @MainActor static func quickMode(_ folder:URL,_ root:URL)throws {
        let fm=FileManager.default
        let input=root.appendingPathComponent("Quick")
        try fm.createDirectory(at:input,withIntermediateDirectories:true)
        let raw=try Data(contentsOf:folder.appendingPathComponent("DSC-0001.jpg"))
        var a=raw,b=raw
        a.insert(contentsOf:[0xff,0xfe,0,3,17],at:2)
        b.insert(contentsOf:[0xff,0xfe,0,3,18],at:2)
        try a.write(to:input.appendingPathComponent("a.jpg"))
        try b.write(to:input.appendingPathComponent("b.jpg"))
        do {
            _=try Analyzer(Stopper()){_ in}.load(folder:input,span:.all,network:false,exactOnly:true)
            throw ScanError("equal size and same pixels are not proof")
        }catch is NoVerifiedMatches {}
        for i in 1...8 {try a.write(to:input.appendingPathComponent("copy-\(i).jpg"))}
        let cache=root.appendingPathComponent("QuickCache")
        var proof:Phase?
        let runner=Analyzer(Stopper(),cacheRoot:cache,workers:5){p in
            if p.step==2 && p.live?.photo != nil && proof==nil {proof=p}
        }
        let lib=try runner.load(folder:input,span:.all,network:false,exactOnly:true)
        precondition(lib.exactScope==10 && lib.groups.count==1 && lib.groups[0].exact)
        precondition(lib.items.count==9 && lib.shared==8 && lib.items.allSatisfy{$0.input.name != "b.jpg"})
        if let proof {try dashboard(proof,root,prefix:"exact")}
        let full=try Analyzer(Stopper(),cacheRoot:cache){_ in}.load(folder:input,span:.all,network:false)
        precondition(full.exactScope==nil && full.items.count==10 && full.reused==9 && full.groups.allSatisfy{!$0.exact})
        let stop=Stopper()
        do {
            _=try Analyzer(stop){p in if p.step==2 {stop.stop()}}.load(folder:input,span:.all,network:false,exactOnly:true)
            throw ScanError("quick cancel")
        }catch is CancellationError {}
        print("PASS quick mode excludes same pixels with different bytes, protects full cache and cancels")
    }
    static func scaleTest() throws {
        let stop=Stopper()
        let log=ScanProgress("Test",cache:false,stop:stop,report:{_ in})
        let worker=Analyzer(stop){_ in}
        var shots=[Shot]()
        var seed:UInt64=123
        func rand()->UInt64 {seed=seed &* 6364136223846793005 &+ 1442695040888963407;return seed}
        for i in 0..<97000 {
            let item=Shot(Input(name:"test\(i)",w:4000,h:3000))
            item.dh=rand()
            item.tones=(0..<64).map{_ in UInt8(truncatingIfNeeded:rand() >> 20)}
            item.fingerprint=(0..<768).map{_ in Float(rand()>>40)/Float(1<<24)}
            if i>0 && i%1000==0 {
                let previous=shots[i-1]
                item.dh=previous.dh;item.tones=previous.tones;item.fingerprint=previous.fingerprint
                previous.digest=Data(repeating:1,count:32);item.digest=previous.digest
            }
            shots.append(item)
        }
        let t=stop.clock
        let matches=try worker.groups(shots,log,nil)
        var lib=Library(items:shots,groups:matches)
        lib.reindex();lib.assess()
        print("97000 synthetic precomputed feature vectors, matching and advice only",stop.clock-t,"s",matches.count,"pairs")
        precondition(matches.count==96 && lib.suggested.count==96)
    }
    @MainActor static func dashboard(_ p:Phase,_ root:URL,prefix:String="scan")throws {
        _=NSApplication.shared
        let icon=URL(fileURLWithPath:#filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/Orbit.icns")
        if let img=NSImage(contentsOf:icon) {NSApp.applicationIconImage=img}
        let model=Store()
        model.phase=p
        let screen=ScanDashboard(p:p).environmentObject(model).environment(\.colorScheme,.dark).tint(ice)
        for (i,size) in [CGSize(width:1170,height:785),CGSize(width:965,height:685)].enumerated(){
            let view=screen.frame(width:size.width,height:size.height)
            let renderer=ImageRenderer(content:view)
            renderer.scale=1
            guard let cg=renderer.cgImage else{throw ScanError("No preview")}
            let url=root.appendingPathComponent("\(prefix)-\(i).png")
            let d=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil)!
            CGImageDestinationAddImage(d,cg,nil);precondition(CGImageDestinationFinalize(d))
        }
    }
}
