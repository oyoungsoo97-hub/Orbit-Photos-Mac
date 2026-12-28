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
    @MainActor static func dashboard(_ p:Phase,_ root:URL)throws {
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
            let url=root.appendingPathComponent("scan-\(i).png")
            let d=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil)!
            CGImageDestinationAddImage(d,cg,nil);precondition(CGImageDestinationFinalize(d))
        }
    }
}
