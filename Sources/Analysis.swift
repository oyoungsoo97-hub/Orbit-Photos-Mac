import AppKit
import Photos
import CoreLocation
import Vision
import CryptoKit
import ImageIO
import UniformTypeIdentifiers

final class Analyzer {
    let stop:Stopper
    let report:(Phase)->Void
    let dateFormatter:DateFormatter = {
        let f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX");f.dateFormat="yyyy:MM:dd HH:mm:ss";return f
    }()
    init(_ stop:Stopper,_ report:@escaping (Phase)->Void){self.stop=stop;self.report=report}
    func check() throws {if stop.cancelled {throw CancellationError()}}
    func load(folder:URL?, span:Span, network:Bool,album:PHAssetCollection?=nil) throws -> Library {
        var lib=Library(origin:folder == nil ? .photos:.folder,label:folder?.lastPathComponent ?? (album?.localizedTitle ?? "사진 보관함"),root:folder)
        var sources=[Input]()
        report(Phase(title:"사진 목록을 확인하고 있어요"))
        if let folder {
            let keys:[URLResourceKey]=[.isRegularFileKey,.isSymbolicLinkKey,.isPackageKey,.fileSizeKey,.creationDateKey,.contentTypeKey,.isDirectoryKey]
            var unreadable=0
            guard !["photoslibrary","photolibrary"].contains(folder.pathExtension.lowercased()),let walker=FileManager.default.enumerator(at:folder,includingPropertiesForKeys:keys,options:[.skipsHiddenFiles,.skipsPackageDescendants],errorHandler:{_,_ in unreadable+=1;return true}) else {throw ScanError("일반 사진 폴더를 선택해 주세요. 사진 보관함은 ‘사진 앱’으로 연결해 주세요.")}
            for case let url as URL in walker {
                try check()
                guard let v=try? url.resourceValues(forKeys:Set(keys)) else {unreadable+=1;continue}
                if v.isSymbolicLink==true || v.isPackage==true || url.pathExtension.lowercased()=="photoslibrary" || (v.isDirectory==true && url.lastPathComponent.hasPrefix("Orbit 정리 ")) {walker.skipDescendants();continue}
                guard v.isRegularFile==true, v.contentType?.conforms(to:.image)==true else{continue}
                let name=url.lastPathComponent
                let screen=["screenshot","screen shot","스크린샷","화면 캡처","화면 캡쳐"].contains{ name.lowercased().contains($0) }
                sources.append(Input(url:url,name:name,date:v.creationDate,size:Int64(v.fileSize ?? 0),screenshot:screen))
            }
            lib.skipped=unreadable
        } else {
            let opt=PHFetchOptions()
            opt.sortDescriptors=[NSSortDescriptor(key:"creationDate",ascending:false)]
            if let d=span.start { opt.predicate=NSPredicate(format:"mediaType == %d AND creationDate >= %@",PHAssetMediaType.image.rawValue,d as NSDate) }
            else {opt.predicate=NSPredicate(format:"mediaType == %d",PHAssetMediaType.image.rawValue)}
            let assets = album.map{PHAsset.fetchAssets(in:$0,options:opt)} ?? PHAsset.fetchAssets(with:opt)
            assets.enumerateObjects { asset,_,end in
                if self.stop.cancelled {end.pointee=true;return}
                let name=PHAssetResource.assetResources(for:asset).first(where:{$0.type == .photo})?.originalFilename ?? "사진 \(sources.count+1)"
                sources.append(Input(asset:asset,name:name,date:asset.creationDate,location:asset.location,favorite:asset.isFavorite,w:asset.pixelWidth,h:asset.pixelHeight,screenshot:asset.mediaSubtypes.contains(.photoScreenshot),network:network))
            }
        }
        try check()
        guard !sources.isEmpty else {throw ScanError("선택한 범위에 읽을 수 있는 사진이 없어요. 기간이나 폴더, 사진 접근 권한을 확인해 주세요.")}
        var tiles=[Data]()
        var last=0.0
        for (i,var input) in sources.enumerated(){
            try check()
            autoreleasepool {
                var image:CGImage?
                if let url=input.url,let s=CGImageSourceCreateWithURL(url as CFURL,[kCGImageSourceShouldCache:false] as CFDictionary) {
                    if let p=CGImageSourceCopyPropertiesAtIndex(s,0,nil) as? [CFString:Any] {
                        input.w=p[kCGImagePropertyPixelWidth] as? Int ?? 0;input.h=p[kCGImagePropertyPixelHeight] as? Int ?? 0
                        if let e=p[kCGImagePropertyExifDictionary] as? [CFString:Any],let ds=e[kCGImagePropertyExifDateTimeOriginal] as? String,let d=dateFormatter.date(from:ds) {input.date=d}
                        if let g=p[kCGImagePropertyGPSDictionary] as? [CFString:Any],let a=g[kCGImagePropertyGPSLatitude] as? Double,let b=g[kCGImagePropertyGPSLongitude] as? Double {
                            input.location=CLLocation(latitude:(g[kCGImagePropertyGPSLatitudeRef] as? String == "S" ? -a:a),longitude:(g[kCGImagePropertyGPSLongitudeRef] as? String == "W" ? -b:b))
                        }
                    }
                    image=readSmall(s,input.screenshot ? 1000:512)
                } else {image=input.image(input.screenshot ? 1000:512)}
                guard let image else {lib.skipped+=1;return}
                let shot=Shot(input,image,.other)
                measure(shot,image)
                do {try recognize(shot,image)} catch {lib.visionFailures+=1;if input.screenshot{shot.kind = .screen}}
                lib.items.append(shot)
                if tiles.count<80 {tiles.append(shot.thumb)}
            }
            let now=Date.timeIntervalSinceReferenceDate
            if now-last>0.15 || i==sources.count-1 {
                report(Phase(title:"사진을 분류하고 있어요",n:i+1,total:sources.count,tiles:tiles));last=now
            }
        }
        try check()
        guard !lib.items.isEmpty else {throw ScanError("사진을 불러오지 못했어요. 파일 권한을 확인하거나 iCloud 원본 다운로드를 허용해 주세요.")}
        lib.items.sort{($0.input.date ?? .distantPast) > ($1.input.date ?? .distantPast)}
        lib.groups=try groups(lib.items,tiles)
        lib.assess()
        for s in lib.items { s.fingerprint=nil;s.tones=[];s.digest=nil }
        return lib
    }
    private func recognize(_ item:Shot,_ im:CGImage) throws {
        let handler=VNImageRequestHandler(cgImage:im,options:[:])
        let printJob=VNGenerateImageFeaturePrintRequest()
        let identify=VNClassifyImageRequest()
        let faces=VNDetectFaceRectanglesRequest()
        if item.input.screenshot {
            item.kind = .screen
            try handler.perform([printJob])
            item.fingerprint=printJob.results?.first
            let text=VNRecognizeTextRequest()
            text.recognitionLevel = .accurate
            text.recognitionLanguages=["ko-KR","en-US"]
            text.usesLanguageCorrection=false
            text.minimumTextHeight=0.018
            try handler.perform([text])
            let body=(text.results ?? []).compactMap{$0.topCandidates(1).first?.string}.joined(separator:" ").lowercased()
            let rules=[("예약·티켓",["예약","탑승","항공","티켓","booking","flight","체크인","승차권"]),("영수증·결제",["거래","영수증","승인","결제","합계","송금","receipt","total"]),("쇼핑",["배송","구매","할인","쇼핑","쿠폰","cart","주문"]),("대화",["채팅","메시지","카카오톡","답장","보낸","읽음"]),("업무",["회의","프로젝트","일정","자료","meeting","메일"])]
            item.sub=rules.first{r in r.1.contains{body.contains($0)}}?.0 ?? "기타 캡처"
            return
        }
        try handler.perform([printJob,identify,faces])
        item.fingerprint=printJob.results?.first
        let labels=(identify.results ?? []).prefix(14).filter{$0.confidence>0.20}.map{$0.identifier.lowercased()}
        func any(_ s:String)->Bool {let words=s.components(separatedBy:" ");return labels.contains{l in words.contains{l.contains($0)}}}
        if any("document receipt handwriting invoice newspaper spreadsheet whiteboard business_card book_cover printed_text") {item.kind = .paper}
        else if (faces.results ?? []).contains(where:{$0.boundingBox.width>0.055}) || any("portrait selfie") {item.kind = .people}
        else if any("animal dog cat puppy kitten bird reptile mammal fish insect wildlife") {item.kind = .pet}
        else if any("food meal fruit beverage drink bread plate dessert pizza salad dinner lunch breakfast coffee cake vegetable seafood restaurant pastry sushi cooking") {item.kind = .food}
        else if any("city building monument architecture temple tower skyline street urban airplane airport bridge road train landmark vehicle night_view castle palace downtown") {item.kind = .city}
        else if any("landscape nature outdoor beach sea ocean coast forest water lake mountain river sky tree flower sunset plant sunrise garden snow countryside waterfall cloud rock") {item.kind = .scenes}
        else if any("person people human clothing") {item.kind = .people}
    }
    private func measure(_ shot:Shot,_ image:CGImage) {
        shot.measureDetails(image)
        var a=[UInt8](repeating:0,count:32*32)
        a.withUnsafeMutableBytes {p in
            guard let c=CGContext(data:p.baseAddress,width:32,height:32,bitsPerComponent:8,bytesPerRow:32,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0) else{return}
            c.interpolationQuality = .high;c.draw(image,in:CGRect(x:0,y:0,width:32,height:32))
        }
        var sharp=0
        for y in 1...30 {for x in 1...30 {
            let i=y*32+x
            sharp+=abs(4*Int(a[i])-Int(a[i+1])-Int(a[i-1])-Int(a[i+32])-Int(a[i-32]))
        }}
        shot.quality=Double(sharp)/900
        var hash:UInt64=0
        for y in 0..<8 {for x in 0..<8 {
            let i=(4*y+2)*32+4*x
            hash=(hash << 1) | (a[i]>a[i+3] ? 1:0)
            shot.tones.append(a[i+1])
        }}
        shot.dh=hash
    }
    private func hashAndSize(_ shot:Shot) {
        if shot.digest != nil {return}
        if let url=shot.input.url,let stream=try? FileHandle(forReadingFrom:url) {
            defer {try? stream.close()}
            var h=SHA256()
            do {
                while let data=try stream.read(upToCount:1024*1024),!data.isEmpty {if stop.cancelled{return};h.update(data:data)}
                shot.digest=Data(h.finalize())
            } catch {}
        } else if let asset=shot.input.asset {
            let o=PHImageRequestOptions();o.version = .current;o.isSynchronous=true;o.isNetworkAccessAllowed=shot.input.network
            PHImageManager.default().requestImageDataAndOrientation(for:asset,options:o){d,_,_,_ in
                if let d {shot.input.size=Int64(d.count);shot.digest=Data(SHA256.hash(data:d))}
            }
        }
    }
    private func groups(_ items:[Shot],_ tiles:[Data]) throws -> [Match] {
        var bins=[Int:[Int]](), anchors=[Int](), piles=[[Shot]](), last=0.0
        for (i,s) in items.enumerated() {
            try check()
            let keys=(0..<4).map { $0*65536 + Int((s.dh >> (16*$0)) & 65535) }
            var candidates=Set(anchors.suffix(10))
            for k in keys {if let list=bins[k]{candidates.formUnion(list.suffix(32))}}
            var found:Int?
            var best:Float=Float.greatestFiniteMagnitude
            for j in candidates.sorted(){
                let a=piles[j][0]
                let bits=(s.dh ^ a.dh).nonzeroBitCount
                if bits>20 {continue}
                var delta=0
                for l in 0..<64 {delta+=abs(Int(s.tones[l])-Int(a.tones[l]))}
                if delta>64*38 {continue}
                var dist:Float = .greatestFiniteMagnitude
                if bits==0 && delta==0 {dist=0}
                else if let f=s.fingerprint,let g=a.fingerprint {try? f.computeDistance(&dist,to:g)}
                else if bits<5 && delta<64*6 {dist=0.12}
                let limit:Float = s.kind == .screen || s.kind == .paper ? 0.095 : 0.31
                if dist<limit && dist<best {best=dist;found=j;if best==0{break}}
            }
            if let found {piles[found].append(s)}
            else {
                let key=piles.count;anchors.append(key);piles.append([s])
                for k in keys {bins[k,default:[]].append(key)}
            }
            if Date.timeIntervalSinceReferenceDate-last>0.15 { report(Phase(title:"비슷한 장면을 찾고 있어요",n:i+1,total:items.count,tiles:tiles));last=Date.timeIntervalSinceReferenceDate }
        }
        let matches=piles.filter{$0.count>1}
        var result=[Match]()
        for (i,var pile) in matches.enumerated(){
            for shot in pile {try check();autoreleasepool{hashAndSize(shot)}}
            pile.sort{$0.weight > $1.weight}
            let exact = pile[0].digest != nil && pile.allSatisfy{$0.digest==pile[0].digest}
            result.append(Match(shots:pile,exact:exact))
            if Date.timeIntervalSinceReferenceDate-last>0.15 {report(Phase(title:"중복 파일과 크기를 대조하고 있어요",n:i+1,total:matches.count,tiles:tiles));last=Date.timeIntervalSinceReferenceDate}
        }
        return result.sorted{$0.exact && !$1.exact}
    }
}
