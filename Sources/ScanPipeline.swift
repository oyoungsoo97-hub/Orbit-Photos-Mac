import Foundation
import Vision
import Photos
import CryptoKit

// Each slot owns its requests exclusively. A handler still belongs to just one image.
final class VisionSlot {
    let feature=VNGenerateImageFeaturePrintRequest()
    let identify=VNClassifyImageRequest()
    let faces=VNDetectFaceRectanglesRequest()
    lazy var text:VNRecognizeTextRequest={
        let r=VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.recognitionLanguages=["ko-KR","en-US"]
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
        let cap=ram<12*1024*1024*1024 ? 5:(ram<24*1024*1024*1024 ? 7:10)
        return min(cap,max(2,cores-2))
    }
    static func budget(_ maxJobs:Int,thermal:ProcessInfo.ThermalState,memory:DispatchSource.MemoryPressureEvent)->Int{
        if memory.contains(.critical) || thermal == .critical {return 1}
        if memory.contains(.warning) || thermal == .serious {return min(2,maxJobs)}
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
// originals match from this key. Keep each item's quality, metadata and digest.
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
    private struct Result {
        let kind:Kind,sub:String,insight:String,vector:[Float]
    }
    private let lock=NSLock()
    private var results=[Key:Result]()
    func restore(_ key:Key,into s:Shot)->Bool{
        lock.lock();let r=results[key];lock.unlock()
        guard let r else{return false}
        s.kind=r.kind;s.sub=r.sub;s.insight=r.insight;s.fingerprint=r.vector
        return true
    }
    func save(_ key:Key,from s:Shot){
        lock.lock();defer{lock.unlock()}
        guard results.count<100000 else{return}
        results[key]=Result(kind:s.kind,sub:s.sub,insight:s.insight,vector:s.fingerprint)
    }
    func clear(){lock.lock();results.removeAll();lock.unlock()}
}
