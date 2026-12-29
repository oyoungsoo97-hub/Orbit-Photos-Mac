import SwiftUI
import AppKit
import Photos

enum Dialog: String,Identifiable { case source,save,help;var id:String{rawValue} }
struct Notice:Identifiable {let id=UUID();let head:String;let text:String}
enum Plan:String,CaseIterable {
    case kinds, dates, places, review
    var name:String { switch self {case .kinds:return L.byKind;case .dates:return L.date;case .places:return L.datePlace;case .review:return L.picksOnly} }
}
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
                    else {let label=shot.input.location.map{String(format:"%.2f°, %.2f°",$0.coordinate.latitude,$0.coordinate.longitude)} ?? L.noLocation
                        locs.append(Batch(name:day+" · "+label,items:[shot]))}
                }
                out+=locs
            }
            return out
        }
        let sets=Dictionary(grouping:shots.filter{plan != .review || marks.contains($0.id)}){s in
            switch plan {
            case .review: return L.pick
            case .dates: return s.dateName
            default: return s.kind.name+(s.sub.isEmpty ? "":" · "+s.subtitle)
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
        let f=DateFormatter();f.dateFormat="yyyy-MM-dd HHmmss";return L.prefix+f.string(from:Date())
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
                    guard let original=s.input.url, (try original.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey])).isRegularFile==true, (try original.resourceValues(forKeys:[.isSymbolicLinkKey])).isSymbolicLink != true else {throw ScanError(L.changed)}
                    try fm.copyItem(at:original,to:fresh(target,original.lastPathComponent))
                    count+=1
                    if count%10==0 {progress(count)}
                }
            }
        } catch {throw ScanError(L.copyStopped(count, dest.path, error.localizedDescription))}
        return dest
    }
    static func albums(_ batches:[Batch])throws ->String{
        guard PHPhotoLibrary.authorizationStatus(for:.readWrite) == .authorized else {throw ScanError(L.accessRequired)}
        let name=title()
        let prepared=batches.map{($0.name,$0.items.compactMap{$0.input.asset})}
        guard zip(prepared,batches).allSatisfy({$0.0.1.count==$0.1.items.count}) else {throw ScanError(L.cannotAdd)}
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
    @Published private(set) var language = Language.current
    func setLanguage(_ choice: Language, defaults: UserDefaults = .standard) {
        guard choice != language, !frozen else { return }
        Language.current = choice
        defaults.set(choice.rawValue, forKey: Language.preference)
        language = choice
        scanNote = ""
        if library.origin == .demo {
            library.label = L.samples
            let names = Library.sampleNames
            for shot in library.items {
                if let i = shot.input.sampleIndex {
                    let suffix = shot.input.name.hasSuffix(" 2.jpg") ? " 2.jpg" : ".jpg"
                    shot.input.name = names[i] + suffix
                }
            }
        } else if library.wholeLibrary {
            library.label = L.photoLibrary
        }
        // Only rebuild human-readable advice. Keep every selection and scan result.
        library.assess()
    }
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
            scanNote=L.cleared
        } catch {scanNote=L.clearFailed+error.localizedDescription}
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
    var summary:String { marks.isEmpty ? "0 KB" : (amount==0 ? L.unknownSize : byteText(amount)) }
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
        shot.kind=k;shot.sub="";shot.evidence = .manual;library.id=UUID();library.reindex();library.assess()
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
        panel.message=L.folderHint
        panel.prompt=L.analyze
        let quick=NSButton(checkboxWithTitle:L.fastOption,target:nil,action:nil)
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
                    self.notice=Notice(head:L.accessDenied,text:L.accessHelp);return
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
        phase=Phase(title:L.preparing)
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
                        let scanIssues=(data.skipped>0 || data.visionFailures>0) ? L.issues(data.skipped, data.visionFailures):""
                        let issue=useCache && !data.usedCache ? L.cacheFailure:""
                        self.notice=Notice(head:L.scanDone(data.items.count),text:scanIssues+issue)
                    }
                case .failure(let e as NoVerifiedMatches):
                    self.notice=Notice(head:L.quickDone,text:e.localizedDescription+L.oldResults)
                case .failure(let e): self.notice=Notice(head:L.scanFailed,text:e.localizedDescription)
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
                let p=NSOpenPanel();p.canChooseDirectories=true;p.canChooseFiles=false;p.canCreateDirectories=true;p.prompt=L.copyHere;p.message=L.copyHint
                guard p.runModal() == .OK,let u=p.url else{return}
                dest=u
            }
            let target=dest
            self.saving=true
            let count=batches.reduce(0){$0+$1.items.count}
            self.phase=Phase(title:origin == .folder ? L.copying:L.makingAlbums,total:count)
            self.go(.space)
            DispatchQueue.global(qos:.userInitiated).async {
                let result=Result { ()throws -> String in
                    if let target {
                        let output=try Writer.copy(batches,to:target){n in DispatchQueue.main.async{self.phase?.n=n}}
                        return output.path
                    }
                    return L.albumPath+(try Writer.albums(batches))
                }
                DispatchQueue.main.async {
                    self.saving=false;self.phase=nil
                    switch result {
                    case .success(let path):self.notice=Notice(head:L.savedCount(count),text:L.savedAt(path))
                    case .failure(let e):self.notice=Notice(head:L.saveError,text:e.localizedDescription)
                    }
                }
            }
        }
    }
}
