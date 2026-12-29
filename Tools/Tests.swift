import AppKit
import MetalKit
import Vision
import UniformTypeIdentifiers
@main struct Check {
 static func main() throws {
    let dir=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
    let src=dir.appendingPathComponent("Input"),target=dir.appendingPathComponent("Result")
    let fm=FileManager.default
    let res=URL(fileURLWithPath:CommandLine.arguments[2],isDirectory:true)
    let shader=try String(contentsOf:res.appendingPathComponent("Orbit.metal"),encoding:.utf8)
    if let dev=MTLCreateSystemDefaultDevice() {
        do {let lib=try dev.makeLibrary(source:shader,options:nil);print("Metal",lib.functionNames)}
        catch{print("Metal error",error.localizedDescription)}
    }
    try fm.createDirectory(at:src,withIntermediateDirectories:true)
    try fm.createDirectory(at:target,withIntermediateDirectories:true)
    let s=CGImageSourceCreateWithURL(res.appendingPathComponent("Demo.png") as CFURL,nil)!
    let atlas=CGImageSourceCreateImageAtIndex(s,0,nil)!
    let side=CGFloat(atlas.width)/4
    for i in 0..<16 {
        let frame=CGRect(x:CGFloat(i%4)*side+2,y:CGFloat(i/4)*side+2,width:side-4,height:side-4)
        let pic=atlas.cropping(to:frame)!
        let file=src.appendingPathComponent("\(i).jpg")
        let dst=CGImageDestinationCreateWithURL(file as CFURL,UTType.jpeg.identifier as CFString,1,nil)!
        CGImageDestinationAddImage(dst,pic,nil);CGImageDestinationFinalize(dst)
        let req=VNClassifyImageRequest()
        try VNImageRequestHandler(cgImage:pic,options:[:]).perform([req])
        print(i,req.results!.prefix(10).filter{$0.confidence>0.15}.map{$0.identifier})
    }
    let sub=src.appendingPathComponent("nested")
    try fm.createDirectory(at:sub,withIntermediateDirectories:true)
    try fm.copyItem(at:src.appendingPathComponent("1.jpg"),to:sub.appendingPathComponent("1.jpg"))
    let dup=src.appendingPathComponent("cat.jpg")
    let dst=CGImageDestinationCreateWithURL(dup as CFURL,UTType.jpeg.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(dst,atlas.cropping(to:CGRect(x:side+7,y:side*3+7,width:side-14,height:side-14))!,nil)
    CGImageDestinationFinalize(dst)
    try Data("invalid".utf8).write(to:src.appendingPathComponent("bad.jpg"))
    let old=try Data(contentsOf:src.appendingPathComponent("1.jpg"))
    let analyzer=Analyzer(Stopper()){_ in}
    let lib=try analyzer.load(folder:src,span:.all,network:false)
    print(lib.items.map{($0.input.name,$0.kind.name)})
    print(lib.items.count,lib.groups.count,lib.skipped,lib.visionFailures)
    for g in lib.groups {print(g.exact,g.shots.map{$0.input.name})}
    let plans=Writer.batches(lib,lib.suggested,.kinds)
    let url=try Writer.copy(plans,to:target){_ in}
    let fresh=try Data(contentsOf:src.appendingPathComponent("1.jpg"))
    let saved=fm.enumerator(at:url,includingPropertiesForKeys:nil)!.allObjects.compactMap{$0 as? URL}.filter{$0.pathExtension=="jpg"}
    guard fresh==old,saved.count==18,lib.skipped==1,lib.groups.contains(where:{$0.exact}),lib.items.count==18 else {print("test failed");exit(1)}
    print("OK",saved.count,"copies")
    guard lib.proposals.contains(where:{$0.reason == .equal}),lib.proposals.contains(where:{$0.reason == .similar}) else {throw ScanError("missing duplicate or near duplicate advice")}
    let c=CGContext(data:nil,width:600,height:600,bitsPerComponent:8,bytesPerRow:2400,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.setFillColor(gray:0.01,alpha:1);c.fill(CGRect(x:0,y:0,width:600,height:600))
    let black=c.makeImage()!
    let q=Shot(Input(name:"black.jpg",w:600,h:600),black,.other)
    q.measureDetails(black)
    let screen=Shot(Input(name:"screenshot.png",date:Date(timeIntervalSinceNow:-100*86400),screenshot:true),black,.screen)
    let receipt=Shot(Input(name:"receipt.png",date:Date(timeIntervalSinceNow:-160*86400),screenshot:true),black,.screen,"영수증·결제")
    let favorite=Shot(Input(name:"heart.jpg",favorite:true),black,.other)
    var review=Library(items:[q,screen,receipt,favorite],groups:[Match(shots:[lib.items[0],favorite],exact:true)])
    review.assess()
    guard review.proposals.filter({$0.reason == .protect}).count==2,review.proposals.contains(where:{$0.reason == .light}),review.proposals.contains(where:{$0.reason == .capture}),review.suggested.isEmpty else {throw ScanError("review safeguards failed")}
    print("PASS dark shot | old screenshot | receipt caution | favorite excluded")
    let failed=Shot(Input(name:"unverified.jpg"),black,.other)
    failed.incomplete=true
    var uncertain=Library(items:[q,failed],groups:[Match(shots:[q,failed],exact:false)])
    uncertain.assess()
    guard uncertain.suggested.isEmpty else {throw ScanError("incomplete candidate")}
    uncertain.groups=[Match(shots:[failed,q],exact:false)]
    uncertain.assess()
    guard uncertain.suggested.isEmpty else {throw ScanError("incomplete comparison")}
    print("PASS incomplete analysis cannot trigger automatic selection")
    let model=Store()
    model.reset(lib)
    let g=lib.groups[0]
    model.pick(g.shots[0],in:g)
    guard !model.marks.contains(g.shots[0].id) else {throw ScanError("keeper flag")}
    for mode in Plan.allCases {
        let output=Writer.batches(lib,model.marks,mode)
        let n=output.reduce(0){$0+$1.items.count}
        guard n==(mode == .review ? model.marks.count:lib.items.count) else {throw ScanError("missing export items")}
    }
    let second=try Writer.copy(plans,to:target){_ in}
    guard url != second,try Data(contentsOf:src.appendingPathComponent("1.jpg"))==old else {throw ScanError("overwrite")}
    print("PASS keeper, all plans, no overwrites on repeat")
    let defaults=UserDefaults(suiteName:"orbit.test."+UUID().uuidString)!
    defer { defaults.removeObject(forKey:Language.preference) }
    precondition(Language.preferred(in:defaults) == .en)
    defaults.set("unsupported",forKey:Language.preference)
    precondition(Language.preferred(in:defaults) == .en)
    let selected=model.marks, ids=model.library.items.map(\.id)
    let previous=Evidence(legacy:"장면 인식 단서  산 · 바다",sub:"")
    for lang in [Language.en,.de,.ko,.en] {
        model.setLanguage(lang,defaults:defaults)
        precondition(Language.preferred(in:defaults) == lang)
        precondition(model.marks == selected && model.library.items.map(\.id) == ids)
        precondition(receipt.protection != nil && receipt.captureType == .receipt)
        precondition(Kind.allCases.allSatisfy{!$0.name.isEmpty})
        if lang == .de {
            precondition(L.allPhotos=="Alle Fotos" && previous.explanation("").contains("Berg"))
            precondition(receipt.subtitle == "Belege & Zahlungen")
            precondition(Evidence.scene(["citrus_fruit","night_sky"]).explanation("").contains("Zitrusfrucht"))
            precondition(CaptureType.classify("rechnung").sensitive && CaptureType.classify("buchung").sensitive)
        } else if lang == .en {
            precondition(L.allPhotos=="All Photos" && previous.explanation("").contains("mountain"))
        } else { precondition(L.allPhotos=="모든 사진") }
    }
    for prefix in ["Orbit 정리 ","Orbit Sorted ","Orbit Sortiert "] {
        let path=src.appendingPathComponent(prefix+"2026-01-01 000000")
        try fm.createDirectory(at:path,withIntermediateDirectories:true)
        try old.write(to:path.appendingPathComponent("copy.jpg"))
    }
    let rescanned=try analyzer.load(folder:src,span:.all,network:false)
    precondition(rescanned.items.count==lib.items.count)
    print("PASS English default, language changes preserve marks, legacy evidence, localized exports excluded")
 }
}
