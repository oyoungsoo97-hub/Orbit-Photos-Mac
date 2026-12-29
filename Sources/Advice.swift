import Foundation
import CoreGraphics
import Photos
import UniformTypeIdentifiers

enum Reason:String,CaseIterable {
    case equal, similar, light, capture, protect
    var name:String {
        switch self {
        case .equal:return L.exact
        case .similar:return L.similar
        case .light:return L.quality
        case .capture:return L.oldCapture
        case .protect:return L.protected
        }
    }
}
struct Advice:Identifiable {
    let shot:Shot
    var id:UUID {shot.id}
    var compare:Shot?
    var group:Match?
    let reason:Reason
    let notes:[String]
    var autoMark:Bool { reason == .equal || reason == .similar }
    var title:String {
        switch reason {
        case .equal:return L.exactTitle
        case .similar:return L.similarTitle
        case .light:return L.qualityTitle
        case .capture:return L.oldTitle
        case .protect:return L.protectedTitle
        }
    }
}
extension Shot {
    var protection:String? {
        if incomplete {return L.incomplete}
        if input.favorite {return L.favorite}
        if let a=input.asset {
            if a.mediaSubtypes.contains(.photoLive) {return L.live}
            if a.hasAdjustments {return L.edited}
            if a.representsBurst || a.burstIdentifier != nil {return L.burst}
        }
        let ext=(input.name as NSString).pathExtension.lowercased()
        if UTType(filenameExtension:ext)?.conforms(to:.rawImage)==true {return L.raw}
        if kind == .paper {return L.document}
        if input.screenshot && captureType?.sensitive == true {return L.captureProtect(subtitle)}
        return nil
    }
    func measureDetails(_ image:CGImage){
        let size=192
        var px=[UInt8](repeating:0,count:size*size)
        let success=px.withUnsafeMutableBytes {p ->Bool in
            guard let c=CGContext(data:p.baseAddress,width:size,height:size,bitsPerComponent:8,bytesPerRow:size,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0) else{return false}
            c.interpolationQuality = .high
            c.draw(image,in:CGRect(x:0,y:0,width:size,height:size))
            return true
        }
        guard success else{return}
        var total=0,squares=0,dark=0,bright=0,strength=0
        for v in px {
            let b=Int(v)
            total+=b;squares+=b*b
            if b<19 {dark+=1}
            if b>239 {bright+=1}
        }
        for y in 1..<(size-1) {
            for x in 1..<(size-1){
                let i=y*size+x
                let h=2*Int(px[i])-Int(px[i-1])-Int(px[i+1])
                let v=2*Int(px[i])-Int(px[i-size])-Int(px[i+size])
                strength+=min(120,abs(h+v))
            }
        }
        let n=Double(px.count)
        let mean=Double(total)/n
        variation=sqrt(max(0,Double(squares)/n-mean*mean))
        black=Double(dark)/n;white=Double(bright)/n
        edges=Double(strength)/Double((size-2)*(size-2))
        measured=true
    }
    var qualityHints:[String] {
        guard measured, !input.screenshot,kind != .paper else{return []}
        var notes=[String]()
        if black>=0.88 {notes.append(L.black(Int(black*100)))}
        if white>=0.92 {notes.append(L.white(Int(white*100)))}
        if notes.isEmpty && variation<5 {notes.append(L.flat)}
        if notes.isEmpty && edges<2.6 && variation>=5 {notes.append(L.blur)}
        if min(input.w,input.h)>0 && max(input.w,input.h)<480 {notes.append(L.small(max(input.w,input.h)))}
        return notes
    }
    var age:Int? {input.date.map{max(0,Calendar.current.dateComponents([.day],from:$0,to:Date()).day ?? 0)}}
    var captureHint:String?{
        guard input.screenshot,let days=age,days>=90 else{return nil}
        return L.aged(days, sub.isEmpty ? L.screenshots : subtitle)
    }
    var resolution:Int {input.w*input.h}
    var details:String {
        if !measured {return L.demoNote}
        let level=edges<2.6 ? L.low:(edges<12 ? L.medium:L.high)
        return L.details(level, Int(black*100), Int(white*100))
    }
}
extension Library {
    mutating func assess(){
        var seen=Set<UUID>()
        var alerts=[Advice]()
        for group in groups {
            guard let keeper=group.shots.first else{continue}
            for s in group.shots {seen.insert(s.id)}
            for s in group.shots.dropFirst() {
                let why=s.protection ?? (keeper.incomplete ? L.keeperFailed:nil)
                var notes=[String]()
                if let why {notes.append(why)}
                if group.exact {
                    notes.append(L.identical(group.shots.count))
                } else {
                    notes.append(L.compare)
                }
                if keeper.input.favorite {notes.append(L.keepFavorite)}
                else if keeper.resolution>s.resolution {notes.append(L.resolution(keeper.pixels, s.pixels))}
                else if keeper.measured && keeper.edges>s.edges*1.14 && keeper.quality>s.quality {
                    notes.append(L.sharper)
                } else if !group.exact {notes.append(L.tie)}
                notes+=s.qualityHints
                alerts.append(Advice(shot:s,compare:keeper,group:group,reason:why != nil ? .protect : (group.exact ? .equal:.similar),notes:notes))
            }
        }
        for s in items where !seen.contains(s.id) {
            var notes=s.qualityHints
            let capture=s.captureHint
            if let capture {notes.append(capture)}
            if notes.isEmpty {continue}
            let protect=s.protection
            if let protect {notes.insert(protect,at:0)}
            alerts.append(Advice(shot:s,reason:protect != nil ? .protect : (capture != nil ? .capture:.light),notes:notes))
        }
        proposals=alerts.sorted {a,b in
            if a.reason==b.reason {return a.shot.input.size>b.shot.input.size}
            return Reason.allCases.firstIndex(of:a.reason)! < Reason.allCases.firstIndex(of:b.reason)!
        }
    }
}
