import Foundation
import Vision
import Photos
import CryptoKit

// The number of these requests is bounded by the active readers. Resolve
// the original filename concurrently with PhotoKit's image request.
final class AssetFilename {
    private let done=DispatchGroup()
    private var name:String?
    init(_ asset:PHAsset) {
        DispatchQueue.global(qos:.userInitiated).async(group:done) {
            self.name=autoreleasepool {
                PHAssetResource.assetResources(for:asset).first(where:{$0.type == .photo})?.originalFilename
            }
        }
    }
    func resolve()->String?{done.wait();return name}
}

// Each slot owns its requests exclusively. A handler still belongs to just one image.
final class VisionSlot {
    let feature=VNGenerateImageFeaturePrintRequest()
    let identify=VNClassifyImageRequest()
    let faces=VNDetectFaceRectanglesRequest()
    lazy var text:VNRecognizeTextRequest={
        let r=VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages=["ko-KR","en-US","de-DE"]
        r.usesLanguageCorrection=false
        r.minimumTextHeight=0.018
        return r
    }()
    init(){feature.revision=VNGenerateImageFeaturePrintRequestRevision2}
}

// Readers prepare the next small images while Vision is busy. A reader must
// obtain a free slot before it can enqueue a job, so there is no growing queue.
final class ScanPipeline {
    let readers:Int
    private let gate=NSCondition(),group=DispatchGroup()
    private let queue=DispatchQueue(label:"studio.yoh.orbit.vision",qos:.userInitiated,attributes:.concurrent)
    private let pressure=DispatchSource.makeMemoryPressureSource(eventMask:[.normal,.warning,.critical],queue:.global(qos:.utility))
    private let maxJobs:Int
    private var memory:DispatchSource.MemoryPressureEvent = .normal
    private var free:[Int]
    private var slots:[VisionSlot]
    private var lastCheck = -1.0,limit:Int
    init(_ jobs:Int,photos:Bool){
        maxJobs=jobs;limit=jobs
        readers=min(jobs,photos ? 6:4)
        free=Array(0..<jobs)
        slots=(0..<jobs).map{_ in VisionSlot()}
        pressure.setEventHandler{[weak self] in
            guard let self else{return}
            self.gate.lock()
            self.memory=self.pressure.data
            self.lastCheck = -1
            self.gate.broadcast()
            self.gate.unlock()
        }
        pressure.activate()
    }
    deinit {pressure.cancel()}
    static func workerCount(cores:Int,ram:UInt64)->Int {
        let cap=ram<12*1024*1024*1024 ? 6:(ram<24*1024*1024*1024 ? 7:10)
        return min(cap,max(2,cores-2))
    }
    static func budget(_ maxJobs:Int,thermal:ProcessInfo.ThermalState,memory:DispatchSource.MemoryPressureEvent)->Int{
        if memory.contains(.critical) || thermal == .critical {return 1}
        if memory.contains(.warning) || thermal == .serious {return min(2,maxJobs)}
        if thermal == .fair {return min(5,maxJobs)}
        return maxJobs
    }
    func submit(_ stop:Stopper,work:@escaping(Int,VisionSlot)->Bool){
        gate.lock()
        while true {
            if stop.cancelled {gate.unlock();return}
            let t=ProcessInfo.processInfo.systemUptime
            if t-lastCheck>=1 {
                limit=Self.budget(maxJobs,thermal:ProcessInfo.processInfo.thermalState,memory:memory)
                lastCheck=t
            }
            if maxJobs-free.count<limit,let i=free.popLast() {
                let budget=limit,slot=slots[i]
                gate.unlock()
                queue.async(group:group){
                    let valid=autoreleasepool {stop.proceed() && work(budget,slot)}
                    self.gate.lock()
                    if !valid {self.slots[i]=VisionSlot()}
                    self.free.append(i)
                    self.gate.signal()
                    self.gate.unlock()
                }
                return
            }
            gate.wait()
        }
    }
    func drain(){
        group.wait()
        pressure.cancel()
        slots.removeAll()
    }
}

extension Input {
    static func options(_ network:Bool)->PHImageRequestOptions{
        let o=PHImageRequestOptions()
        o.isNetworkAccessAllowed=network
        o.isSynchronous=true
        o.deliveryMode = .highQualityFormat
        o.resizeMode = .fast
        return o
    }
}

// Reuse Vision work only for identical analysis input. Never infer that two
// originals match from the pixel key. Metadata and original digests stay separate.
final class RecognitionMemo {
    struct Key:Hashable {
        let bytes:SHA256.Digest
        let width,height,stride:Int
        let bitmap:UInt32
        let intent:Int32
        let wide:Bool,screenshot:Bool,interpolate:Bool
        init?(_ image:CGImage,screenshot:Bool){
            guard image.bitsPerComponent==8,image.bitsPerPixel==32,image.decode==nil,
                  image.width<=1200,image.height<=1200,image.bytesPerRow<=5120,
                  let space=image.colorSpace,let name=space.name,
                  name==CGColorSpace.sRGB || name==CGColorSpace.displayP3,
                  let data=image.dataProvider?.data,
                  CFDataGetLength(data)==image.bytesPerRow*image.height else{return nil}
            bytes=SHA256.hash(data:data as Data)
            width=image.width;height=image.height;stride=image.bytesPerRow
            bitmap=image.bitmapInfo.rawValue;wide=name==CGColorSpace.displayP3
            self.screenshot=screenshot
            intent=image.renderingIntent.rawValue
            interpolate=image.shouldInterpolate
        }
    }
    struct FileKey:Hashable {
        let bytes:Data
        let screenshot:Bool
        let width,height:Int
    }
    private let lock=NSCondition()
    private var running=Set<Key>()
    // These are references to completed shots already held by the library.
    // No frame buffers are retained. Clear before the grouping pass mutates shots.
    private var results=[Key:Shot](),files=[FileKey:Shot]()
    func restore(_ key:Key?,file:FileKey?=nil,into s:Shot,stop:Stopper)->Shot?{
        lock.lock()
        // An adjacent duplicate may arrive before the first Vision task
        // finishes. Only the owner runs detection. Cancellation wakes waiters
        // even if the request had not entered the worker queue yet.
        if let key {
            while running.contains(key) && !stop.cancelled {
                _=lock.wait(until:Date(timeIntervalSinceNow:0.1))
            }
        }
        let hit=file.flatMap{files[$0]} ?? key.flatMap{results[$0]}
        if hit==nil,let key {running.insert(key)}
        lock.unlock()
        guard let r=hit else{return nil}
        s.kind=r.kind;s.sub=r.sub;s.evidence=r.evidence;s.fingerprint=r.fingerprint
        s.quality=r.quality;s.dh=r.dh;s.tones=r.tones;s.edges=r.edges
        s.black=r.black;s.white=r.white;s.variation=r.variation;s.measured=true
        return r
    }
    func save(_ key:Key?,file:FileKey?,from s:Shot){
        lock.lock();defer{lock.unlock()}
        if let key,results.count<100000 {results[key]=s}
        if let file,files.count<100000 {files[file]=s}
    }
    func finish(_ key:Key?){
        guard let key else{return}
        lock.lock();running.remove(key);lock.broadcast();lock.unlock()
    }
    func clear(){lock.lock();results.removeAll();files.removeAll();running.removeAll();lock.unlock()}
}

// Vision's label vocabulary is small relative to a large library. Resolve
// substring rules once per distinct label, preserving the original priority.
final class SceneRules {
    private static let rules:[(Kind,[String])]=[
        (.paper,"document receipt handwriting invoice newspaper spreadsheet whiteboard business_card book_cover printed_text"),
        (.people,"portrait selfie"),(.pet,"animal dog cat puppy kitten bird reptile mammal fish insect wildlife"),
        (.food,"food meal fruit beverage drink bread plate dessert pizza salad dinner lunch breakfast coffee cake vegetable seafood restaurant pastry sushi cooking"),
        (.city,"city building monument architecture temple tower skyline street urban airplane airport bridge road train landmark vehicle night_view castle palace downtown"),
        (.scenes,"landscape nature outdoor beach sea ocean coast forest water lake mountain river sky tree flower sunset plant sunrise garden snow countryside waterfall cloud rock"),
        (.people,"person people human clothing")
    ].map { (k:Kind,words:String) in (k,words.components(separatedBy:" ")) }
    private static let lock=NSLock()
    private static var known=[String:Int]()
    static func best(_ labels:[String],faces:Int)->(Kind,[String])? {
        lock.lock();defer{lock.unlock()}
        var best=rules.count,terms=[String]()
        for label in labels {
            let priority:Int
            if let saved=known[label]{priority=saved}
            else {
                priority=rules.firstIndex{rule in rule.1.contains{label.contains($0)}} ?? rules.count
                if known.count<8192 {known[label]=priority}
            }
            if priority<best {best=priority;terms.removeAll(keepingCapacity:true)}
            if priority==best && terms.count<3 {terms.append(label)}
        }
        if faces>0 && best>0 {return (.people,[])}
        return best<rules.count ? (rules[best].0,terms):nil
    }
}
