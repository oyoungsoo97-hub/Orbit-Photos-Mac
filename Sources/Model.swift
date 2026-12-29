import AppKit
import Photos
import SwiftUI
import CoreLocation
import ImageIO
import UniformTypeIdentifiers
import Vision
import CryptoKit

enum Kind: Int, CaseIterable, Identifiable {
    case scenes, city, people, food, pet, screen, paper, other
    var id:Int { rawValue }
    var name:String { [L.nature,L.city,L.people,L.food,L.pets,L.screenshots,L.documents,L.other][rawValue] }
    var icon:String { ["mountain.2.fill","airplane","person.2.fill","fork.knife","pawprint.fill","rectangle.dashed","doc.text.fill","square.grid.2x2.fill"][rawValue] }
    var rgb:SIMD3<Float> { [SIMD3<Float>(0.28,0.87,0.76),SIMD3(0.37,0.67,1),SIMD3(1,0.48,0.68),SIMD3(1,0.68,0.28),SIMD3(0.8,0.62,1),SIMD3(0.57,0.85,1),SIMD3(0.82,0.9,0.44),SIMD3(0.68,0.73,0.9)][rawValue] }
    var color: Color { Color(red:Double(rgb.x),green:Double(rgb.y),blue:Double(rgb.z)) }
}
enum Origin { case demo, folder, photos }
enum Page:Equatable { case space, grid, review, kind(Kind), days, advice }
enum Span: CaseIterable {
    case month, year, all
    var name:String { switch self {case .month:return L.lastMonth;case .year:return L.thisYear;case .all:return L.allDates} }
    var start:Date? { switch self {case .month: return Calendar.current.date(byAdding:.day,value:-30,to:Date())
    case .year:return Calendar.current.dateInterval(of:.year,for:Date())?.start
    case .all:return nil} }
}
func byteText(_ bytes:Int64)->String { ByteCountFormatter.string(fromByteCount:bytes,countStyle:.file) }
func dayText(_ d: Date?) -> String {
    guard let d else { return L.undated }
    let c=Calendar.current.dateComponents([.year,.month,.day],from:d)
    return String(format:"%04d.%02d.%02d",c.year ?? 0,c.month ?? 0,c.day ?? 0)
}
struct Input {
    var url:URL? = nil
    var asset:PHAsset? = nil
    var name:String
    var date:Date? = nil
    var location:CLLocation? = nil
    var favorite=false
    var size:Int64=0
    var w=0, h=0
    var screenshot=false
    var demo:CGImage? = nil
    var sampleIndex:Int?
    var network=false
    var changed:Date?
    var repeatedSize=false
    func image(_ maxSide:Int,manager:PHImageManager = .default())->CGImage? {
        if let demo {return demo}
        if let url,let s=CGImageSourceCreateWithURL(url as CFURL,nil) {
            return readSmall(s,maxSide)
        }
        guard let asset else {return nil}
        var value:CGImage?
        let o=Self.options(network)
        manager.requestImage(for:asset,targetSize:CGSize(width:maxSide,height:maxSide),contentMode:.aspectFit,options:o) { pic,info in
            guard info?[PHImageErrorKey] == nil,info?[PHImageCancelledKey] as? Bool != true,
                  info?[PHImageResultIsDegradedKey] as? Bool != true else{return}
            value=pic?.cgImage(forProposedRect:nil,context:nil,hints:nil)
        }
        return value
    }
}
func readSmall(_ s:CGImageSource,_ side:Int)-> CGImage? {
    CGImageSourceCreateThumbnailAtIndex(s,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:side,kCGImageSourceShouldCacheImmediately:true] as CFDictionary)
}
func scaled(_ image:CGImage,_ side:Int)->CGImage {
    let factor=min(1,CGFloat(side)/CGFloat(max(image.width,image.height)))
    let w=max(1,Int(CGFloat(image.width)*factor)),h=max(1,Int(CGFloat(image.height)*factor))
    guard let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:4*w,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else{return image}
    c.interpolationQuality = .high
    c.draw(image,in:CGRect(x:0,y:0,width:w,height:h))
    return c.makeImage() ?? image
}
func thumbData(_ image:CGImage)->Data {
    let data=NSMutableData()
    if let dst=CGImageDestinationCreateWithData(data,UTType.jpeg.identifier as CFString,1,nil){
        CGImageDestinationAddImage(dst,scaled(image,236),[kCGImageDestinationLossyCompressionQuality:0.77] as CFDictionary)
        CGImageDestinationFinalize(dst)
    }
    return data as Data
}
final class Shot:Identifiable {
    let id=UUID()
    var input:Input
    var kind:Kind
    var sub:String
    var thumb:Data
    var evidence: Evidence = .none
    var insight: String { evidence.explanation(subtitle) }
    var incomplete=false
    var key:Data?
    var quality:Double=0
    var edges:Double=0, black:Double=0, white:Double=0, variation:Double=0
    var measured=false
    var fingerprint=[Float]()
    var dh:UInt64=0
    var tones=[UInt8]()
    var digest:Data?
    init(_ input: Input,_ image:CGImage,_ kind:Kind,_ sub:String="") {
        self.input=input;self.kind=kind;self.sub=sub;thumb=thumbData(image)
    }
    init(_ input:Input) {
        self.input=input;kind=input.screenshot ? .screen:.other;sub="";thumb=Data()
    }
    var preview:CGImage? { guard !thumb.isEmpty,let s=CGImageSourceCreateWithData(thumb as CFData,nil) else{return nil};return CGImageSourceCreateImageAtIndex(s,0,nil) }
    private lazy var dated:String = dayText(input.date)
    var dateName:String { input.date == nil ? L.undated : dated }
    var pixels:String { "\(input.w) × \(input.h)" }
    var weight:Double { (input.favorite ? 10000 : 0) + log2(Double(max(1,input.w*input.h))) * 2.4 + log(1+quality)*4 }
}
struct Match:Identifiable {
    let id=UUID()
    var shots:[Shot]
    var exact:Bool
}
struct Library {
    var id=UUID()
    var origin:Origin = .demo
    var label=L.samples
    var wholeLibrary=false
    var items=[Shot]()
    var groups=[Match]()
    var proposals=[Advice]()
    var skipped=0
    var visionFailures=0
    var reused=0,shared=0
    var exactScope:Int?
    var elapsed:Double=0
    var usedCache=false
    var root:URL?
    private(set) var index:[Kind:[Shot]]?=nil
    mutating func reindex(){index=Dictionary(grouping:items,by:\.kind)}
    var byKind:[Kind:[Shot]] { index ?? Dictionary(grouping:items,by:\.kind) }
    var kinds:[Kind] { let k = byKind;return Kind.allCases.filter{k[$0] != nil} }
    var byDay:[String:[Shot]] { Dictionary(grouping:items,by:\.dateName) }
    var suggested:Set<UUID> {Set(proposals.filter{$0.autoMark}.map(\.id))}
    static var sampleNames: [String] { [L.jeju,L.fuji,L.seoulSunset,L.summer,L.spring,L.sea,L.camera,L.flowers,L.cake,L.rice,L.morning,L.citrus,L.walk,L.nap,L.trail,L.seoul] }
    static func sample()->Library {
        var data=Library()
        guard let url=Bundle.main.url(forResource:"Demo",withExtension:"png"),let s=CGImageSourceCreateWithURL(url as CFURL,nil),let atlas=CGImageSourceCreateImageAtIndex(s,0,nil) else {return data}
        let cats:[Kind]=[.scenes,.scenes,.city,.scenes,.people,.people,.people,.people,.food,.food,.food,.food,.pet,.pet,.city,.city]
        let names=sampleNames
        let side=CGFloat(atlas.width)/4
        for i in 0..<16 {
            let frame=CGRect(x:CGFloat(i%4)*side+2,y:CGFloat(i/4)*side+2,width:side-4,height:side-4)
            guard let pic=atlas.cropping(to:frame) else {continue}
            let d=Date(timeIntervalSince1970:1782432000-Double(i/4)*86400)
            var input=Input(name:names[i]+".jpg",date:d,w:pic.width,h:pic.height,demo:pic,sampleIndex:i)
            let shot=Shot(input,pic,cats[i]);shot.input.size=Int64(shot.thumb.count);data.items.append(shot)
            if [1,6,12].contains(i) {
                let exact=i==1
                let img=exact ? pic : (pic.cropping(to:CGRect(x:16,y:16,width:270,height:270)) ?? pic)
                input.name=names[i]+" 2.jpg";input.demo=img;input.w=img.width;input.h=img.height
                let b=Shot(input,img,cats[i]);b.input.size=Int64(b.thumb.count)
                data.items.append(b)
                data.groups.append(Match(shots:[shot,b],exact:exact))
            }
        }
        data.assess()
        return data
    }
}
final class Stopper {
    private let lock=NSCondition()
    private var stopped=false
    private var held:Double?
    private var pausedSeconds:Double=0
    func stop(){lock.lock();stopped=true;lock.broadcast();lock.unlock()}
    func pause(_ value:Bool){
        lock.lock();defer{lock.unlock()}
        if value && held == nil {held=ProcessInfo.processInfo.systemUptime}
        if !value,let start=held {
            pausedSeconds+=ProcessInfo.processInfo.systemUptime-start;held=nil
            lock.broadcast()
        }
    }
    var clock:Double {lock.lock();defer{lock.unlock()};return (held ?? ProcessInfo.processInfo.systemUptime)-pausedSeconds}
    func proceed()->Bool {
        lock.lock();defer{lock.unlock()}
        while !stopped && held != nil {lock.wait()}
        return !stopped
    }
    var cancelled:Bool {lock.lock();defer{lock.unlock()};return stopped}
}
struct ScanError:LocalizedError {
    let note:String
    init(_ s:String){note=s}
    var errorDescription:String?{note}
}
struct Phase {
    var title:String
    var n=0
    var total=0
    var tiles:[Data]=[]
    var step=0
    var rate:Double=0
    var reused=0,shared=0,skipped=0,workers=1,matched=0
    var counts=[Kind:Int]()
    var active=[String]()
    var processing=0
    var exactScope:Int?
    var recent=[Sample]()
    var live:Sample?
    var cacheEnabled=false
    var source=""
    var progress:Double { total>0 ? Double(n)/Double(total):0 }
}
struct Sample:Identifiable {
    let id:UUID
    let photo:CGImage?
    let name:String,day:String,size:String
    let kind:Kind?
    let action:String,explain:String,detail:String
    init(_ s:Shot,photo:CGImage?,action:String,explain:String,detail:String,ready:Bool=true){
        id=s.id;self.photo=photo;name=s.input.name;day=dayText(s.input.date)
        size=s.input.w>0 && s.input.h>0 ? s.pixels:(s.input.size>0 ? byteText(s.input.size):L.checkingSize)
        kind=ready ? s.kind:nil;self.action=action;self.explain=explain;self.detail=detail
    }
}

