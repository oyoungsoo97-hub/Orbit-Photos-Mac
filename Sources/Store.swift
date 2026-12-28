import SwiftUI
import AppKit
import Photos

enum Dialog: String,Identifiable { case source,save,help;var id:String{rawValue} }
struct Notice:Identifiable {let id=UUID();let head:String;let text:String}
enum Plan:String,CaseIterable {case kinds="카테고리별", dates="날짜별",places="날짜와 장소별", review="정리 후보만"}
struct Batch {
    var name:String
    var items:[Shot]
}
struct Writer {
    static func batches(_ lib:Library,_ marks:Set<UUID>,_ plan:Plan)->[Batch]{
        let shots=lib.items
        if plan == .places {
            var out=[Batch]()
            for (day,list) in lib.byDay.sorted(by:{$0.key>$1.key}){
                var locs=[Batch]()
                for shot in list {
                    let i=locs.firstIndex {b in
                        let l=b.items[0].input.location
                        if let a=shot.input.location,let b=l{return a.distance(from:b)<20000}
                        return l==nil && shot.input.location==nil
                    }
                    if let i {locs[i].items.append(shot)}
                    else {let label=shot.input.location.map{String(format:"%.2f°, %.2f°",$0.coordinate.latitude,$0.coordinate.longitude)} ?? "위치 없음"
                        locs.append(Batch(name:day+" · "+label,items:[shot]))}
                }
                out+=locs
            }
            return out
        }
        let sets=Dictionary(grouping:shots.filter{plan != .review || marks.contains($0.id)}){s in
            switch plan {
            case .review: return "정리 후보"
            case .dates: return s.dateName
            default: return s.kind.name+(s.sub.isEmpty ? "":" · "+s.sub)
            }
        }
        return sets.keys.sorted().map{Batch(name:$0,items:sets[$0]!)}
    }
    static func fresh(_ parent:URL,_ name:String)->URL{
        var v=parent.appendingPathComponent(name)
        var i=2
        while FileManager.default.fileExists(atPath:v.path){
            let base=(name as NSString).deletingPathExtension,ext=(name as NSString).pathExtension
            v=parent.appendingPathComponent(base+" \(i)"+(ext.isEmpty ? "":"."+ext));i+=1
        }
        return v
    }
    static func title()->String{
        let f=DateFormatter();f.dateFormat="yyyy-MM-dd HHmmss";return "Orbit 정리 "+f.string(from:Date())
    }
    static func copy(_ batches:[Batch],to parent:URL,progress:(Int)->Void)throws ->URL{
        let fm=FileManager.default
        let dest=fresh(parent,title())
        try fm.createDirectory(at:dest,withIntermediateDirectories:false)
        var count=0
        do {
            for b in batches{
                let target=fresh(dest,b.name)
                try fm.createDirectory(at:target,withIntermediateDirectories:false)
                for s in b.items {
                    guard let original=s.input.url, (try original.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey])).isRegularFile==true, (try original.resourceValues(forKeys:[.isSymbolicLinkKey])).isSymbolicLink != true else {throw ScanError("원본이 변경되었습니다.")}
                    try fm.copyItem(at:original,to:fresh(target,original.lastPathComponent))
                    count+=1
                    if count%10==0 {progress(count)}
                }
            }
        } catch {throw ScanError("\(count)장까지 복사한 뒤 중단됐습니다. 원본은 그대로입니다.\n\(dest.path)\n\(error.localizedDescription)")}
        return dest
    }
    static func albums(_ batches:[Batch])throws ->String{
        guard PHPhotoLibrary.authorizationStatus(for:.readWrite) == .authorized else {throw ScanError("앨범 생성에는 사진 보관함 전체 접근 권한이 필요합니다.")}
        let name=title()
        let prepared=batches.map{($0.name,$0.items.compactMap{$0.input.asset})}
        guard zip(prepared,batches).allSatisfy({$0.0.1.count==$0.1.items.count}) else {throw ScanError("앨범에 추가할 수 없는 항목이 있습니다.")}
        try PHPhotoLibrary.shared().performChangesAndWait{
            let container=PHCollectionListChangeRequest.creationRequestForCollectionList(withTitle:name)
            var refs=[PHObjectPlaceholder]()
            for (name,assets) in prepared {
                let album=PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle:name)
                album.addAssets(assets as NSArray)
                refs.append(album.placeholderForCreatedAssetCollection)
            }
            container.addChildCollections(refs as NSArray)
        }
        return name
    }
}
final class Store:ObservableObject {
    @Published var library:Library
    @Published var page:Page = .space
    @Published var split=false
    @Published var playing=true
    @Published var replay=0
    @Published var story=0
    private var sequence:Task<Void,Never>?
    @Published var phase:Phase?
    @Published var saving=false
    @Published var dialog:Dialog?
    @Published var preview:Shot?
    @Published var notice:Notice?
    @Published var marks:Set<UUID>
    @Published var albums=[PHAssetCollection]()
    @Published var span:Span = .all
    @Published var cloud=false
    @Published var exactOnly=false
    @Published var sourceID=""
    @Published var plan:Plan = .kinds
    @Published var search=""
    @Published var waiting=false
    @Published var failedGPU:String?
    @Published var paused=false
    @Published var stopping=false
    @Published var cacheOn = UserDefaults.standard.object(forKey:"reuseAnalysisV11") as? Bool ?? true {
        didSet {UserDefaults.standard.set(cacheOn,forKey:"reuseAnalysisV11")}
    }
    @Published var scanNote=""
    func clearIndex(){
        guard !frozen else{return}
        do {
            try AnalysisCache.clear()
            scanNote="저장된 분석 기록을 비웠습니다. 사진은 그대로 유지됩니다."
        } catch {scanNote="기록을 비울 수 없어요. "+error.localizedDescription}
    }
    func pauseScan(){
        guard let stop,!stopping else{return}
        paused.toggle();stop.pause(paused)
    }
    func cancelScan(){
        stopping=true;paused=false;stop?.stop()
    }
    var stop:Stopper?
    init() {
        let demo=Library.sample()
        library=demo;marks=demo.suggested
    }
    var selected:[Shot] {library.items.filter{marks.contains($0.id)}}
    var amount:Int64 {selected.reduce(0){$0+$1.input.size}}
    var summary:String { marks.isEmpty ? "0 KB" : (amount==0 ? "크기 미상" : byteText(amount)) }
    var frozen:Bool {phase != nil || waiting || saving}
    func go(_ page:Page){stopReplay();search="";self.page=page}
    func stopReplay(){
        sequence?.cancel()
        sequence=nil
        story=0
    }
    func showResults(){
        stopReplay()
        split=false;playing=true;replay+=1;story=1
        sequence=Task { @MainActor [weak self] in
            do {
                for (delay,step) in [(2.35,2),(2.3,3),(1.6,4),(3.75,5),(3.1,0)]{
                    try await Task.sleep(nanoseconds:UInt64(delay*1e9))
                    try Task.checkCancellation()
                    guard let self else{return}
                    withAnimation(.easeInOut(duration:0.25)){
                        self.story=step
                        self.split=step==3 || step==4
                    }
                }
            } catch {}
        }
    }
    func reset(_ data:Library) {
        library=data;marks=data.suggested;go(.space);split=false;playing=true;replay+=1;plan = .kinds
    }
    func label(_ shot:Shot,as k:Kind){
        shot.kind=k;shot.sub="";shot.insight="직접 선택한 분류입니다.";library.id=UUID();library.reindex();library.assess()
        if shot.protection != nil || !library.proposals.contains(where:{$0.id==shot.id}) && !library.groups.contains(where:{$0.shots.contains(where:{$0.id==shot.id})}) {marks.remove(shot.id)}
    }
    func pick(_ shot:Shot,in group:Match){
        if marks.contains(shot.id){marks.remove(shot.id)}
        else if group.shots.contains(where:{$0.id != shot.id && !marks.contains($0.id)}) {marks.insert(shot.id)}
    }
    func folder(){
        stopReplay()
        let panel=NSOpenPanel()
        panel.canChooseDirectories=true;panel.canChooseFiles=false;panel.allowsMultipleSelection=false
        panel.message="하위 폴더의 사진도 함께 분석합니다. 원본은 그대로 유지됩니다."
        panel.prompt="분석 시작"
        let quick=NSButton(checkboxWithTitle:"동일 사진만 빠르게 찾기  ·  전체 분류와 유사 사진 비교 생략",target:nil,action:nil)
        quick.sizeToFit()
        panel.accessoryView=quick
        panel.isAccessoryViewDisclosed=true
        if panel.runModal() == .OK,let url=panel.url {scan(url,duplicates:quick.state == .on)}
    }
    func photos(){
        stopReplay()
        waiting=true
        PHPhotoLibrary.requestAuthorization(for:.readWrite){ status in
            DispatchQueue.main.async {
                self.waiting=false
                guard status == .authorized || status == .limited else {
                    self.notice=Notice(head:"사진 접근이 허용되지 않았어요",text:"시스템 설정 → 개인정보 보호 및 보안 → 사진에서 Orbit의 접근을 허용하거나, 일반 폴더를 선택해 주세요.");return
                }
                var list=[PHAssetCollection]()
                PHAssetCollection.fetchAssetCollections(with:.album,subtype:.any,options:nil).enumerateObjects{a,_,_ in list.append(a)}
                self.albums=list.sorted{($0.localizedTitle ?? "")<($1.localizedTitle ?? "")}
                self.sourceID="";self.exactOnly=false;self.dialog = .source
            }
        }
    }
    func scan(_ folder:URL?=nil,duplicates:Bool=false){
        dialog=nil
        paused=false;stopping=false;scanNote=""
        let job=Stopper();stop=job
        phase=Phase(title:"사진 목록을 준비하고 있어요")
        go(.space);split=false;replay+=1;playing=true
        let album=albums.first{$0.localIdentifier==sourceID}, range=span,network=cloud
        let useCache=cacheOn
        let engine=Analyzer(job,cacheRoot:useCache ? AnalysisCache.directory:nil){p in
            DispatchQueue.main.async{if self.stop===job && !job.cancelled {self.phase=p}}
        }
        DispatchQueue.global(qos:.userInitiated).async {
            let result=Result {try engine.load(folder:folder,span:range,network:network,album:album,exactOnly:duplicates)}
            DispatchQueue.main.async {
                guard self.stop===job else{return}
                self.phase=nil;self.stop=nil;self.paused=false;self.stopping=false
                if job.cancelled{return}
                switch result {
                case .success(let data):
                    self.reset(data)
                    if data.exactScope != nil {self.go(.review)}
                    if data.skipped>0 || data.visionFailures>0 || (useCache && !data.usedCache) {
                        let scanIssues=(data.skipped>0 || data.visionFailures>0) ? "건너뛴 파일 또는 폴더 \(data.skipped)개 · 일부 인식 실패 \(data.visionFailures)장\n로컬에 없는 iCloud 사진, 손상된 파일 또는 접근할 수 없는 폴더를 확인해 주세요.":""
                        let issue=useCache && !data.usedCache ? "\n기기에 분석 기록을 저장하지 못했습니다.":""
                        self.notice=Notice(head:"\(data.items.count)장 분석 완료",text:scanIssues+issue)
                    }
                case .failure(let e as NoVerifiedMatches):
                    self.notice=Notice(head:"동일 사진 검사 완료",text:e.localizedDescription+" 현재 화면은 이전 결과입니다.")
                case .failure(let e): self.notice=Notice(head:"분석을 완료하지 못했어요",text:e.localizedDescription)
                }
            }
        }
    }
    func openSave(){
        stopReplay()
        plan = (page == .review || page == .advice) && !marks.isEmpty ? .review : .kinds
        dialog = .save
    }
    func write(_ batches:[Batch]){
        dialog=nil
        guard !batches.isEmpty,library.origin != .demo else{return}
        let origin=library.origin
        DispatchQueue.main.asyncAfter(deadline:.now()+0.22){
            var dest:URL?
            if origin == .folder {
                let p=NSOpenPanel();p.canChooseDirectories=true;p.canChooseFiles=false;p.canCreateDirectories=true;p.prompt="여기에 복사";p.message="새 Orbit 정리 폴더를 만들고 원본의 복사본만 저장합니다."
                guard p.runModal() == .OK,let u=p.url else{return}
                dest=u
            }
            let target=dest
            self.saving=true
            let count=batches.reduce(0){$0+$1.items.count}
            self.phase=Phase(title:origin == .folder ? "새 폴더에 복사하고 있어요":"사진 앱에 앨범을 만들고 있어요",total:count)
            self.go(.space)
            DispatchQueue.global(qos:.userInitiated).async {
                let result=Result { ()throws -> String in
                    if let target {
                        let output=try Writer.copy(batches,to:target){n in DispatchQueue.main.async{self.phase?.n=n}}
                        return output.path
                    }
                    return "사진 앱 → 앨범 → "+(try Writer.albums(batches))
                }
                DispatchQueue.main.async {
                    self.saving=false;self.phase=nil
                    switch result {
                    case .success(let path):self.notice=Notice(head:"\(count)장 정리 완료",text:"\(path)\n\n원본은 그대로 보관됩니다.")
                    case .failure(let e):self.notice=Notice(head:"저장하지 못했어요",text:e.localizedDescription)
                    }
                }
            }
        }
    }
}
