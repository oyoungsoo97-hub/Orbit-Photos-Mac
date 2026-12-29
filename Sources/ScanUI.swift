import SwiftUI
import AppKit

func durationLabel(_ t:Double)->String{
    guard t.isFinite,t>=0 else{return L.estimating}
    let seconds=max(1,Int(t.rounded()))
    if seconds>=3600 {return L.hours(seconds/3600, (seconds%3600)/60)}
    if seconds>=60 {return L.minutes(seconds/60, seconds%60)}
    return L.seconds(seconds)
}

struct CacheSettings:View {
    @EnvironmentObject var m:Store
    var body:some View {
        VStack(alignment:.leading,spacing:6){
            HStack{
                Toggle(L.reuse,isOn:$m.cacheOn)
                Spacer()
                Button(L.clearCache){m.clearIndex()}.controlSize(.small)
            }
            Text(L.cacheHint).foregroundStyle(subdued).font(.caption).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
            if !m.scanNote.isEmpty {Text(m.scanNote).font(.caption).foregroundStyle(ice)}
        }.padding(12).surface()
    }
}

// Bound background reads, including during rapid scrolling. Never keep a decoded
// image for every asset or synchronously fetch a PhotoKit thumbnail on main.
struct LoadedPhoto:View {
    private static let queue:OperationQueue={
        let q=OperationQueue();q.maxConcurrentOperationCount=4;q.qualityOfService = .userInitiated;return q
    }()
    let shot:Shot,crop:Bool
    @State private var pic:CGImage?
    @State private var operation:BlockOperation?
    @State private var missing=false
    var body:some View{
        ZStack{
            if let pic {
                Image(decorative:pic,scale:1).resizable().aspectRatio(contentMode:crop ? .fill:.fit)
            } else if missing {Image(systemName:"icloud.slash").foregroundStyle(subdued)}
            else {ProgressView().controlSize(.small)}
        }.onAppear{
            let op=BlockOperation()
            let source=shot.input
            let bytes=shot.thumb
            op.addExecutionBlock{[weak op] in
                guard op?.isCancelled==false else{return}
                let photo=autoreleasepool { ()->CGImage? in
                    if !bytes.isEmpty,let s=CGImageSourceCreateWithData(bytes as CFData,nil){return CGImageSourceCreateImageAtIndex(s,0,nil)}
                    return source.image(300)
                }
                DispatchQueue.main.async{[weak op] in
                    guard let op,operation===op,!op.isCancelled else{return}
                    pic=photo;missing=photo==nil;operation=nil
                }
            }
            operation=op;Self.queue.addOperation(op)
        }.onDisappear{operation?.cancel();operation=nil;pic=nil;missing=false}
    }
}
private let mintGlow=Color(red:0.36,green:0.87,blue:0.75)
struct ScanDashboard:View {
    @EnvironmentObject var m:Store
    let p:Phase
    @State private var pinned:Sample?
    @State private var hide=false
    var current:Sample? {pinned ?? p.live ?? p.recent.first}
    var eta:String {
        if m.paused{return L.paused}
        if m.stopping{return L.stopping}
        if p.total>0 && p.n>=p.total {return L.done}
        if p.total==0 || p.rate<=0 || p.n<6 {return L.estimating}
        return durationLabel(Double(p.total-p.n)/p.rate)
    }
    var body:some View{
        VStack(spacing:18){
            HStack(spacing:12){
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:44,height:44)
                VStack(alignment:.leading,spacing:4){
                    Text(p.exactScope==nil ? L.scanning:L.fastScan).font(.system(size:22,weight:.bold))
                    Text(p.source.isEmpty ? L.loading:p.source).foregroundStyle(subdued).lineLimit(1)
                }
                Spacer()
                Button{hide.toggle()}label:{Image(systemName:hide ? "eye.slash":"eye").frame(width:32,height:32).surface(9)}.buttonStyle(.plain).help(L.hidePreview)
                Button{m.pauseScan()}label:{Tag(m.paused ? L.resume:L.pause,m.paused ? "play.fill":"pause.fill")}.buttonStyle(Push(strong:m.paused)).disabled(m.stopping)
                Button{m.cancelScan()}label:{Text(m.stopping ? L.stopPending:L.stop)}.buttonStyle(Push()).disabled(m.stopping)
            }
            HStack(spacing:19){
                VStack(alignment:.leading,spacing:14){
                    HStack{
                        Text(pinned==nil ? L.livePreview:L.pinned).font(.headline)
                        Spacer()
                        if pinned != nil {Button(L.returnLive){pinned=nil}.buttonStyle(.link)}
                        else {Circle().fill(m.paused ? Color.yellow:mintGlow).frame(width:7,height:7);Text(m.paused ? L.paused:(p.live?.action ?? L.readying)).font(.caption.weight(.medium)).foregroundStyle(subdued)}
                    }
                    GeometryReader {geo in
                        ZStack{
                            RoundedRectangle(cornerRadius:12).fill(Color.black.opacity(0.42))
                            if hide {Image(systemName:"eye.slash").font(.title).foregroundStyle(subdued)}
                            else if let pic=current?.photo {
                                Image(decorative:pic,scale:1).resizable().scaledToFit()
                                    .frame(width:geo.size.width,height:geo.size.height)
                            } else if current==nil {
                                VStack(spacing:12){ProgressView().controlSize(.regular);Text(L.first).foregroundStyle(subdued)}
                            } else {Tag(L.noPreview,"icloud.slash").foregroundStyle(subdued)}
                        }.frame(width:geo.size.width,height:geo.size.height).clipShape(RoundedRectangle(cornerRadius:12))
                    }
                    if let s=current,!hide {
                        VStack(alignment:.leading,spacing:7){
                            HStack{
                                Text(s.name).lineLimit(1).truncationMode(.middle).font(.system(size:16,weight:.semibold))
                                Spacer()
                                Text(s.day+"  ·  "+s.size).foregroundStyle(subdued).font(.caption.monospacedDigit())
                            }
                            HStack(spacing:9){
                                if let k=s.kind {Tag(k.name,k.icon).foregroundStyle(k.color).font(.system(size:13,weight:.semibold))}
                                Text(s.explain).font(.system(size:13)).lineLimit(2)
                            }.frame(minHeight:28,alignment:.leading)
                            Text(s.detail.isEmpty ? s.action:s.detail).lineLimit(2).font(.system(size:12)).foregroundStyle(subdued).frame(height:30,alignment:.topLeading)
                        }.frame(height:92,alignment:.top)
                    }else {
                        Text(hide ? L.hidden:L.upcoming).foregroundStyle(subdued).frame(height:92)
                    }
                    if !hide {
                        HStack(spacing:8){
                            ForEach(p.recent){s in
                                Button{pinned=s}label:{
                                    Color.white.opacity(0.04).frame(width:62,height:46)
                                        .overlay{if let img=s.photo{Image(decorative:img,scale:1).resizable().scaledToFill()}}
                                        .clipShape(RoundedRectangle(cornerRadius:7))
                                        .overlay{RoundedRectangle(cornerRadius:7).strokeBorder(pinned?.id==s.id ? ice:lineTint,lineWidth:2)}
                                }.buttonStyle(.plain).help(s.name+L.pin)
                            }
                            Spacer(minLength:0)
                        }.frame(height:46)
                    }
                }.padding(18).surface(18,pane)
                VStack(alignment:.leading,spacing:14){
                    if let total=p.exactScope,p.step<3 {
                        Text(L.scope).font(.headline)
                        Text(L.countPhotos(total.formatted())).font(.system(size:28,weight:.bold,design:.rounded)).foregroundStyle(ice)
                        Divider()
                        ForEach([L.screen,L.verify,L.classify].indices,id:\.self){i in
                            Tag([L.screen,L.verify,L.classify][i],i+1<p.step ? "checkmark.circle.fill":"\(i+1).circle")
                                .foregroundStyle(i+1==p.step ? ice:subdued)
                        }
                        Text(L.exactHint).foregroundStyle(subdued).font(.callout).fixedSize(horizontal:false,vertical:true)
                    }else{
                    HStack{
                        Text(L.classified).font(.headline)
                        Spacer()
                        Text(p.counts.values.reduce(0,+).formatted()+L.suffix).font(.headline.monospacedDigit()).foregroundStyle(ice)
                    }
                    ForEach(Kind.allCases){kind in
                        HStack(spacing:10){
                            Image(systemName:kind.icon).foregroundStyle(kind.color).frame(width:20)
                            Text(kind.name).font(.system(size:13,weight:.medium))
                            Spacer()
                            Text((p.counts[kind] ?? 0).formatted()).monospacedDigit()
                        }
                    }
                    Divider()
                    HStack{Text(L.cached);Spacer();Text(L.countPhotos(p.reused.formatted())).foregroundStyle(mintGlow)}
                    if p.shared>0 {
                        HStack{Text(L.sharedResults);Spacer();Text(L.countPhotos(p.shared.formatted())).foregroundStyle(mintGlow)}
                            .help(L.savedWork)
                    }
                    }
                    HStack{Text(L.skipped);Spacer();Text(L.countPhotos(p.skipped.formatted()))}
                    if p.step>1 && p.exactScope==nil {HStack{Text(L.similarGroups);Spacer();Text(L.countGroups(p.matched.formatted()))}}
                    Spacer(minLength:0)
                    if !hide && !p.active.isEmpty && !m.paused {
                        if p.step==1 || p.exactScope != nil && p.step==3 {
                            Text(L.inFlight(p.processing, max(0,p.active.count-p.processing))).font(.caption.bold()).foregroundStyle(ice)
                        } else {
                            Text(L.processing(p.active.count)).font(.caption.bold()).foregroundStyle(ice)
                        }
                        Text(p.active.prefix(3).joined(separator:"   ·   ")).lineLimit(2).font(.caption).foregroundStyle(subdued)
                    }
                }.padding(20).frame(width:270).surface(18,pane)
            }
            VStack(alignment:.leading,spacing:12) {
                HStack(spacing:10){
                    if (1...3).contains(p.step) {Text("\(p.step) / 3").font(.caption.bold()).foregroundStyle(ice).padding(.horizontal,9).padding(.vertical,4).surface(6,ice.opacity(0.1))}
                    Text(m.stopping ? L.finishingUp:p.title).font(.system(size:15,weight:.semibold))
                    Spacer()
                    if p.total>0 {
                        Text("\(p.n.formatted()) / \(p.total.formatted())").monospacedDigit()
                        Text(String(format:"%.1f%%",locale:Language.current.locale,100*p.progress)).font(.system(size:17,weight:.bold,design:.rounded)).foregroundStyle(ice)
                    }else if p.n>0 {Text(L.countPhotos(p.n.formatted()))}
                }
                if p.total>0 {
                    GeometryReader { geo in
                        ZStack(alignment:.leading){
                            Capsule().fill(Color.white.opacity(0.10))
                            Capsule().fill(LinearGradient(colors:[ice,mintGlow],startPoint:.leading,endPoint:.trailing))
                                .frame(width:geo.size.width*CGFloat(p.progress))
                        }
                    }.frame(height:7).accessibilityElement().accessibilityLabel(L.progress).accessibilityValue(Text(p.progress,format:.percent))
                } else {ProgressView().progressViewStyle(.linear).tint(ice)}
                HStack{
                    Text(m.paused ? L.pauseHint:p.exactScope != nil ? L.repeatCheck: (p.cacheEnabled ? L.resumeHint:L.noCache))
                    Spacer()
                    if p.total>0 {
                        if p.rate>0 && !m.paused {Text(String(format:L.rate,locale:Language.current.locale,p.rate));Text("·")}
                        Text(L.remaining+eta).foregroundStyle(.white)
                    }
                }.font(.system(size:12).monospacedDigit()).foregroundStyle(subdued)
            }.padding(.horizontal,20).padding(.vertical,17).surface(15,pane)
        }.padding(24).background(ink).onChange(of:p.step){_,_ in pinned=nil}
    }
}
