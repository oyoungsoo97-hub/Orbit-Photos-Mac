import AppKit
import Photos
import CoreLocation
import Vision
import CryptoKit
import ImageIO
import UniformTypeIdentifiers
import Accelerate

final class Analyzer {
    let stop:Stopper
    let report:(Phase)->Void
    let cacheRoot:URL?
    let lanes:Int
    private let sampleLock=NSLock()
    private var thumbs=[Kind:Int]()
    init(_ stop:Stopper,cacheRoot:URL?=nil,workers:Int?=nil,_ report:@escaping (Phase)->Void) {
        self.stop=stop;self.report=report;self.cacheRoot=cacheRoot
        let hw=ProcessInfo.processInfo
        lanes=max(1,min(16,workers ?? ScanPipeline.workerCount(cores:hw.activeProcessorCount,ram:hw.physicalMemory)))
    }
    func check() throws {if !stop.proceed() {throw CancellationError()}}
    private func reserve(_ kind:Kind)->Bool{
        sampleLock.lock();defer{sampleLock.unlock()}
        guard thumbs[kind,default:0]<36 else{return false}
        thumbs[kind,default:0]+=1
        return true
    }
    private func inputs(_ folder:URL?,_ span:Span,_ network:Bool,_ album:PHAssetCollection?,_ log:ScanProgress)throws->(Int,Int,PHFetchResult<PHAsset>?,(Int)->Input) {
        if let folder {
            var files=[Input]()
            let keys:[URLResourceKey]=[.isRegularFileKey,.isSymbolicLinkKey,.isPackageKey,.fileSizeKey,.creationDateKey,.contentModificationDateKey,.contentTypeKey,.isDirectoryKey]
            var unreadable=0
            guard !["photoslibrary","photolibrary"].contains(folder.pathExtension.lowercased()),let walker=FileManager.default.enumerator(at:folder,includingPropertiesForKeys:keys,options:[.skipsHiddenFiles,.skipsPackageDescendants],errorHandler:{_,_ in unreadable+=1;return true}) else {throw ScanError("일반 사진 폴더를 선택해 주세요. 사진 보관함은 ‘사진 앱’으로 연결해 주세요.")}
            let set=Set(keys)
            for case let url as URL in walker {
                try check()
                guard let v=try? url.resourceValues(forKeys:set) else {unreadable+=1;continue}
                if v.isSymbolicLink==true || v.isPackage==true || url.pathExtension.lowercased()=="photoslibrary" || (v.isDirectory==true && url.lastPathComponent.hasPrefix("Orbit 정리 ")) {walker.skipDescendants();continue}
                guard v.isRegularFile==true, v.contentType?.conforms(to:.image)==true else{continue}
                let name=url.lastPathComponent
                let screen=["screenshot","screen shot","스크린샷","화면 캡처","화면 캡쳐"].contains{ name.lowercased().contains($0) }
                files.append(Input(url:url,name:name,date:v.creationDate,size:Int64(v.fileSize ?? 0),screenshot:screen,changed:v.contentModificationDate))
                if files.count%64==0 {log.list(files.count)}
            }
            return (files.count,unreadable,nil,{files[$0]})
        }
        let opt=PHFetchOptions()
        opt.sortDescriptors=[NSSortDescriptor(key:"creationDate",ascending:false)]
        if let d=span.start { opt.predicate=NSPredicate(format:"mediaType == %d AND creationDate >= %@",PHAssetMediaType.image.rawValue,d as NSDate) }
        else {opt.predicate=NSPredicate(format:"mediaType == %d",PHAssetMediaType.image.rawValue)}
        let assets = album.map{PHAsset.fetchAssets(in:$0,options:opt)} ?? PHAsset.fetchAssets(with:opt)
        // Do not fetch 97,000 resource lists (or originals) just to show the first image.
        return (assets.count,0,assets,{i in
            let a=assets.object(at:i)
            return Input(asset:a,name:"사진 \(i+1)",date:a.creationDate,location:a.location,favorite:a.isFavorite,w:a.pixelWidth,h:a.pixelHeight,screenshot:a.mediaSubtypes.contains(.photoScreenshot),network:network,changed:a.modificationDate)
        })
    }
    private func fileInfo(_ input:inout Input)->CGImageSource? {
        guard let url=input.url,let s=CGImageSourceCreateWithURL(url as CFURL,[kCGImageSourceShouldCache:false] as CFDictionary) else{return nil}
        if let p=CGImageSourceCopyPropertiesAtIndex(s,0,nil) as? [CFString:Any] {
            input.w=p[kCGImagePropertyPixelWidth] as? Int ?? 0;input.h=p[kCGImagePropertyPixelHeight] as? Int ?? 0
            if let e=p[kCGImagePropertyExifDictionary] as? [CFString:Any],let ds=e[kCGImagePropertyExifDateTimeOriginal] as? String {
                let key="orbit.exifDate"
                let f:DateFormatter
                if let existing=Thread.current.threadDictionary[key] as? DateFormatter {f=existing}
                else {f=DateFormatter();f.locale=Locale(identifier:"en_US_POSIX");f.dateFormat="yyyy:MM:dd HH:mm:ss";Thread.current.threadDictionary[key]=f}
                if let d=f.date(from:ds){input.date=d}
            }
            if let g=p[kCGImagePropertyGPSDictionary] as? [CFString:Any],let a=g[kCGImagePropertyGPSLatitude] as? Double,let b=g[kCGImagePropertyGPSLongitude] as? Double {
                input.location=CLLocation(latitude:(g[kCGImagePropertyGPSLatitudeRef] as? String == "S" ? -a:a),longitude:(g[kCGImagePropertyGPSLongitudeRef] as? String == "W" ? -b:b))
            }
        }
        return s
    }
    func load(folder:URL?, span:Span, network:Bool,album:PHAssetCollection?=nil) throws -> Library {
        let began=stop.clock
        var lib=Library(origin:folder == nil ? .photos:.folder,label:folder?.lastPathComponent ?? (album?.localizedTitle ?? "사진 보관함"),root:folder)
        let cache=cacheRoot.flatMap{AnalysisCache(directory:$0)}
        defer {cache?.flush()}
        let log=ScanProgress(lib.label,cache:cache != nil,stop:stop,report:report)
        log.start(0,"사진 목록을 확인하고 있어요",0)
        let (count,unreadable,assets,source)=try inputs(folder,span,network,album,log)
        try check()
        guard count>0 else {throw ScanError("선택한 범위에 읽을 수 있는 사진이 없어요. 기간이나 폴더, 사진 접근 권한을 확인해 주세요.")}
        let jobs=min(lanes,count)
        let manager:PHCachingImageManager?=folder==nil ? PHCachingImageManager():nil
        let preheater:PhotoWindow?
        if !network,let manager,let assets {preheater=PhotoWindow(manager,assets:assets,width:jobs*5)}
        else {preheater=nil}
        log.start(1,"사진 분류와 화질 분석",count,lanes:jobs)
        let memo=RecognitionMemo()
        let pipeline=ScanPipeline(jobs,photos:folder==nil)
        lib.items=WorkList<Shot>(count).run(pipeline.readers,stop:stop){_,i in
            var input=source(i)
            let file=self.fileInfo(&input)
            if input.url != nil && file==nil {log.classified(i,nil);return nil}
            let s=Shot(input)
            if let cache {
                s.key=AnalysisCache.key(input)
                if cache.restore(s) {
                    let preview=log.claim(s)
                    let globe=self.reserve(s.kind)
                    if preview || globe {
                        let pic=s.input.image(preview ? 400:180)
                        if let pic,globe {s.thumb=thumbData(pic)}
                        if preview {log.inspecting(s,pic,"기록 확인","사진이 변경되지 않아 이전 분류를 사용합니다.")}
                    }
                    log.classified(i,s,reused:true)
                    return s
                }
            }
            preheater?.advance(i)
            if let a=input.asset {
                if let name=PHAssetResource.assetResources(for:a).first(where:{$0.type == .photo})?.originalFilename{s.input.name=name}
            }
            log.foreground(i,s.input.name)
            let side=input.screenshot ? 1000:512
            let pic=file.map{readSmall($0,side)} ?? input.image(side,manager:manager ?? PHImageManager.default())
            guard let image=pic else {log.classified(i,nil);return nil}
            self.measure(s,image)
            let key=RecognitionMemo.Key(image,screenshot:s.input.screenshot)
            if let key,s.measured,memo.restore(key,into:s) {
                if log.claim(s){log.inspecting(s,scaled(image,480),"분석 결과 공유","이전 사진과 분석용 이미지가 일치합니다. 원본은 따로 비교합니다.")}
                if self.reserve(s.kind) {s.thumb=thumbData(image)}
                cache?.save(s)
                log.classified(i,s,shared:true)
                return s
            }
            pipeline.submit(self.stop){budget,slot in
                log.processing(i,budget)
                if log.claim(s) {
                    let action=s.input.screenshot ? "스크린샷 문자 인식":"장면과 얼굴 분석"
                    log.inspecting(s,scaled(image,480),action,s.input.screenshot ? "기기 안에서 한글과 영문을 읽고 용도를 구분합니다.":"피사체와 얼굴을 찾고 밝기 분포와 윤곽을 측정합니다.")
                }
                do {try self.recognize(s,image,slot)} catch {s.incomplete=true}
                if s.fingerprint.isEmpty || !s.measured {s.incomplete=true}
                if self.reserve(s.kind) {s.thumb=thumbData(image)}
                if !s.incomplete {
                    if let key {memo.save(key,from:s)}
                    cache?.save(s)
                }
                log.classified(i,s,failed:s.incomplete)
                return !s.incomplete
            }
            return s
        }
        manager?.stopCachingImagesForAllAssets()
        pipeline.drain()
        memo.clear()
        try check()
        cache?.flush()
        lib.visionFailures=log.failures;lib.skipped=unreadable+log.snapshot.skipped;lib.reused=log.snapshot.reused;lib.shared=log.snapshot.shared
        guard !lib.items.isEmpty else {throw ScanError("사진을 불러오지 못했어요. 파일 권한을 확인하거나 iCloud 사진 다운로드를 허용해 주세요.")}
        lib.items.sort{($0.input.date ?? .distantPast) > ($1.input.date ?? .distantPast)}
        lib.groups=try groups(lib.items,log,cache)
        try check()
        log.start(4,"보관할 사진과 추천 이유 정리",0)
        lib.reindex();lib.assess()
        cache?.flush();lib.usedCache=cache?.healthy==true
        for s in lib.items {s.digest=nil;s.key=nil}
        try check();lib.elapsed=stop.clock-began
        return lib
    }
    private func recognize(_ item:Shot,_ im:CGImage,_ slot:VisionSlot) throws {
        let handler=VNImageRequestHandler(cgImage:im,options:[:])
        let printJob=slot.feature,identify=slot.identify,faces=slot.faces
        if item.input.screenshot {
            let text=slot.text
            try handler.perform([printJob,text])
            let body=(text.results ?? []).compactMap{$0.topCandidates(1).first?.string}.joined(separator:" ").lowercased()
            let rules=[("예약·티켓",["예약","탑승","항공","티켓","booking","flight","체크인","승차권"]),("영수증·결제",["거래","영수증","승인","결제","합계","송금","receipt","total"]),("쇼핑",["배송","구매","할인","쇼핑","쿠폰","cart","주문"]),("대화",["채팅","메시지","카카오톡","답장","보낸","읽음"]),("업무",["회의","프로젝트","일정","자료","meeting","메일"])]
            item.sub=rules.first{r in r.1.contains{body.contains($0)}}?.0 ?? "기타 캡처"
            item.insight=item.sub=="기타 캡처" ? "스크린샷 형식은 확인했지만 용도를 구분할 문구가 없어요.":"캡처 속 문구를 읽어 ‘\(item.sub)’로 분류했어요."
        } else {
            try handler.perform([printJob,identify,faces])
            let labels=(identify.results ?? []).prefix(14).filter{$0.confidence>0.20}.map{$0.identifier.lowercased()}
            let faceCount=(faces.results ?? []).filter{$0.boundingBox.width>0.055}.count
            let rules:[(Kind,String)]=[
                (.paper,"document receipt handwriting invoice newspaper spreadsheet whiteboard business_card book_cover printed_text"),
                (.people,"portrait selfie"),(.pet,"animal dog cat puppy kitten bird reptile mammal fish insect wildlife"),
                (.food,"food meal fruit beverage drink bread plate dessert pizza salad dinner lunch breakfast coffee cake vegetable seafood restaurant pastry sushi cooking"),
                (.city,"city building monument architecture temple tower skyline street urban airplane airport bridge road train landmark vehicle night_view castle palace downtown"),
                (.scenes,"landscape nature outdoor beach sea ocean coast forest water lake mountain river sky tree flower sunset plant sunrise garden snow countryside waterfall cloud rock"),
                (.people,"person people human clothing")]
            for (k,words) in rules {
                if k == .people && faceCount>0 {item.kind=k;item.insight="화면에서 뚜렷한 얼굴 \(faceCount)개를 찾았어요.";break}
                let terms=words.components(separatedBy:" ")
                let hits=labels.filter{l in terms.contains{l.contains($0)}}
                if !hits.isEmpty {
                    item.kind=k
                    item.insight="장면 인식 단서  "+hits.prefix(3).map{Self.display($0)}.joined(separator:" · ")
                    break
                }
            }
        }
        if let observation=printJob.results?.first {
            item.fingerprint=Self.vector(observation)
        }
    }
    private static let words=[
        "vegetable":"채소","pizza":"피자","meal":"식사","seafood":"해산물","beverage":"음료","salad":"샐러드","pastry":"페이스트리","restaurant":"식당","breakfast":"아침 식사","lunch":"점심 식사","dinner":"저녁 식사","sushi":"초밥","cooking":"요리",
        "sunrise":"일출","sunset":"노을","forest":"숲","garden":"정원","snow":"눈","nature":"자연","sea":"바다","coast":"해안","cloud":"구름","rock":"바위","waterfall":"폭포","countryside":"시골","plant_flower":"꽃",
        "city":"도시","architecture":"건축물","bridge":"다리","road":"도로","urban":"도시","monument":"기념물","airplane":"비행기","airport":"공항","vehicle":"차량","train":"기차","skyline":"스카이라인","night_view":"야경","selfie":"셀카","human":"사람","puppy":"강아지","kitten":"새끼 고양이","insect":"곤충","fish":"물고기","wildlife":"야생 동물","reptile":"파충류",
        "newspaper":"신문","spreadsheet":"표","book_cover":"책 표지","printed_text":"인쇄된 글자","whiteboard":"화이트보드","invoice":"청구서","business_card":"명함",
        "dog":"강아지","animal":"동물","cat":"고양이","mammal":"포유류","pet":"반려동물","food":"음식","dessert":"디저트","plate":"접시","drink":"음료","fruit":"과일","bread":"빵","cake":"케이크","coffee":"커피","portrait":"인물","people":"사람","person":"사람","clothing":"옷","cityscape":"도시 전경","street":"거리","building":"건물","tower":"타워","sky":"하늘","outdoor":"야외","tree":"나무","plant":"식물","sunset_sunrise":"노을","landscape":"풍경","mountain":"산","ocean":"바다","beach":"해변","water":"물","water_body":"수면","flower":"꽃","blue_sky":"푸른 하늘","document":"문서","receipt":"영수증","handwriting":"손글씨","bird":"새"]
    private static func display(_ key:String)->String {words[key] ?? key.replacingOccurrences(of:"_",with:" ")}
    static func vector(_ f:VNFeaturePrintObservation)->[Float]{
        let d=f.data
        guard f.elementType == .float,d.count==f.elementCount*4 else{return []}
        return [Float](unsafeUninitializedCapacity:f.elementCount){buf,n in
            _=d.copyBytes(to:UnsafeMutableRawBufferPointer(buf));n=buf.count
        }
    }
    static func distance(_ a:[Float],_ b:[Float])->Float {
        guard !a.isEmpty,a.count==b.count else{return .greatestFiniteMagnitude}
        var d:Float=0
        vDSP_distancesq(a,1,b,1,&d,vDSP_Length(a.count))
        return sqrt(d)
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
                while let data=try stream.read(upToCount:1024*1024),!data.isEmpty {if !stop.proceed(){return};h.update(data:data)}
                shot.digest=Data(h.finalize())
            } catch {}
        } else if let asset=shot.input.asset {
            let o=PHImageRequestOptions();o.version = .current;o.isSynchronous=true;o.isNetworkAccessAllowed=shot.input.network
            PHImageManager.default().requestImageDataAndOrientation(for:asset,options:o){d,_,_,info in
                guard let d,!d.isEmpty,info?[PHImageErrorKey] == nil,info?[PHImageCancelledKey] as? Bool != true,
                      info?[PHImageResultIsDegradedKey] as? Bool != true else{return}
                shot.input.size=Int64(d.count);shot.digest=Data(SHA256.hash(data:d))
            }
        }
    }
    func groups(_ items:[Shot],_ log:ScanProgress,_ cache:AnalysisCache?) throws -> [Match] {
        log.start(2,"비슷한 장면 비교",items.count)
        var bins=[Int:[Int]](),piles=[[Shot]](),matches=0
        var visited=[Int](repeating:-1,count:items.count)
        var bySignature=[UInt64:Int]()
        var candidates=[Int]()
        for (i,s) in items.enumerated() {
            try check()
            candidates.removeAll(keepingCapacity:true)
            if let j=bySignature[s.dh] {visited[j]=i;candidates.append(j)}
            for k in max(0,piles.count-10)..<piles.count where visited[k] != i {visited[k]=i;candidates.append(k)}
            for lane in 0..<4 {
                let key=lane*65536 + Int((s.dh >> (16*lane)) & 65535)
                if let list=bins[key]{for v in list.suffix(32) where visited[v] != i {visited[v]=i;candidates.append(v)}}
            }
            var found:Int?
            var best:Float=Float.greatestFiniteMagnitude
            let limit:Float = s.kind == .screen || s.kind == .paper ? 0.095 : 0.31
            for j in candidates {
                let a=piles[j][0]
                let bits=(s.dh ^ a.dh).nonzeroBitCount
                if bits>20 {continue}
                var delta=0
                for l in 0..<64 {delta+=abs(Int(s.tones[l])-Int(a.tones[l]))}
                if delta>64*38 {continue}
                var dist:Float = .greatestFiniteMagnitude
                if !s.fingerprint.isEmpty && !a.fingerprint.isEmpty {dist=Self.distance(s.fingerprint,a.fingerprint)}
                else if bits==0 && delta==0 {dist=0}
                else if bits<5 && delta<64*6 {dist=0.12}
                if dist<limit && (dist<best || (dist==best && j<(found ?? Int.max))) {best=dist;found=j;if best==0{break}}
            }
            if let found {
                if piles[found].count==1 {matches+=1}
                piles[found].append(s)
                s.fingerprint=[];s.tones=[]
            } else {
                let j=piles.count;piles.append([s]);bySignature[s.dh]=j
                for lane in 0..<4 {
                    let k=lane*65536 + Int((s.dh >> (16*lane)) & 65535)
                    bins[k,default:[]].append(j)
                }
            }
            if i%64==0 || i+1==items.count {
                let sampled=log.claim(s)
                if sampled && s.thumb.isEmpty,let img=s.input.image(250) {s.thumb=thumbData(img)}
                log.compared(i+1,matched:matches,shot:sampled ? s:nil,similar:found != nil)
            }
        }
        for a in piles {a[0].fingerprint=[];a[0].tones=[]}
        let targets=piles.filter{$0.count>1}
        // Different byte lengths already disprove whole-group equality. Never
        // discard a group with an unknown size (e.g. a Photos asset).
        let candidatesForHash=targets.filter { group in
            let bytes=group[0].input.size
            return bytes<=0 || group.contains{$0.input.size<=0} || group.allSatisfy{$0.input.size==bytes}
        }.flatMap{$0}.filter{$0.digest==nil}
        if !candidatesForHash.isEmpty {
            let jobs=min(3,lanes,candidatesForHash.count)
            log.start(3,"동일 파일과 용량 확인",candidatesForHash.count,lanes:jobs)
            _=WorkList<Bool>(candidatesForHash.count).run(jobs,stop:stop){lane,i in
                let s=candidatesForHash[i]
                log.foreground(lane,s.input.name)
                if log.claim(s) {
                    let preview=s.preview ?? s.input.image(380)
                    log.inspecting(s,preview,"파일 내용 대조","후보 사진의 데이터와 용량을 확인합니다.")
                }
                self.hashAndSize(s);cache?.saveDigest(s)
                log.hashed(lane,s)
                return true
            }
        }
        try check()
        var exact=[Match](),similar=[Match]()
        for var pile in targets{
            pile.sort{$0.weight > $1.weight}
            let same = pile[0].digest != nil && pile.allSatisfy{$0.input.size==pile[0].input.size && $0.digest==pile[0].digest}
            let result=Match(shots:pile,exact:same)
            if same {exact.append(result)} else {similar.append(result)}
        }
        return exact+similar
    }
}

// Prefetch a small sliding window of on-device images only. Do not warm the
// library on hits: a resumed scan can skip straight to unprocessed assets.
private final class PhotoWindow {
    let manager:PHCachingImageManager,assets:PHFetchResult<PHAsset>,width:Int
    private let lock=NSLock()
    private var next=0
    private var batches=[([PHAsset],[PHAsset])]()
    init(_ manager:PHCachingImageManager,assets:PHFetchResult<PHAsset>,width:Int){
        self.manager=manager;self.assets=assets;self.width=width
    }
    func advance(_ i:Int){
        guard lock.try() else{return}
        defer{lock.unlock()}
        guard i>=next else{return}
        let count=assets.count,start=min(count,i+width/2)
        next=i+width
        var pictures=[PHAsset](),screens=[PHAsset]()
        for asset in assets.objects(at:IndexSet(integersIn:start..<min(count,start+width))) {
            if asset.mediaSubtypes.contains(.photoScreenshot){screens.append(asset)}else{pictures.append(asset)}
        }
        let o=Input.options(false)
        func apply(_ sets:([PHAsset],[PHAsset]),start:Bool) {
            for (assets,n) in [(sets.0,512),(sets.1,1000)] where !assets.isEmpty {
                let size=CGSize(width:n,height:n)
                if start {manager.startCachingImages(for:assets,targetSize:size,contentMode:.aspectFit,options:o)}
                else {manager.stopCachingImages(for:assets,targetSize:size,contentMode:.aspectFit,options:o)}
            }
        }
        batches.append((pictures,screens))
        if batches.count>2 {apply(batches.removeFirst(),start:false)}
        apply((pictures,screens),start:true)
    }
}
