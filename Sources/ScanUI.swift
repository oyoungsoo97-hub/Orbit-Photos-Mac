import SwiftUI
import AppKit

func durationLabel(_ t:Double)->String{
    guard t.isFinite,t>=0 else{return "계산 중"}
    let seconds=max(1,Int(t.rounded()))
    if seconds>=3600 {return "\(seconds/3600)시간 \((seconds%3600)/60)분"}
    if seconds>=60 {return "\(seconds/60)분 \(seconds%60)초"}
    return "\(seconds)초"
}

struct CacheSettings:View {
    @EnvironmentObject var m:Store
    var body:some View {
        VStack(alignment:.leading,spacing:6){
            HStack{
                Toggle("변경 없는 사진의 분석 기록 재사용",isOn:$m.cacheOn)
                Spacer()
                Button("기록 비우기"){m.clearIndex()}.controlSize(.small)
            }
            Text("분류와 이미지 특징, 파일명 등만 이 Mac에 저장합니다. 원본·축소판·인식한 문장은 저장하지 않아요.").foregroundStyle(subdued).font(.caption).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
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
        if m.paused{return "일시 정지"}
        if m.stopping{return "중단 중"}
        if p.total>0 && p.n>=p.total {return "완료"}
        if p.total==0 || p.rate<=0 || p.n<6 {return "계산 중"}
        return durationLabel(Double(p.total-p.n)/p.rate)
    }
    var body:some View{
        VStack(spacing:18){
            HStack(spacing:12){
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:44,height:44)
                VStack(alignment:.leading,spacing:4){
                    Text(p.exactScope==nil ? "사진 분석":"동일 사진 빠른 검사").font(.system(size:22,weight:.bold))
                    Text(p.source.isEmpty ? "불러오는 중":p.source).foregroundStyle(subdued).lineLimit(1)
                }
                Spacer()
                Button{hide.toggle()}label:{Image(systemName:hide ? "eye.slash":"eye").frame(width:32,height:32).surface(9)}.buttonStyle(.plain).help("미리보기 표시 또는 숨기기")
                Button{m.pauseScan()}label:{Tag(m.paused ? "계속 분석":"일시 정지",m.paused ? "play.fill":"pause.fill")}.buttonStyle(Push(strong:m.paused)).disabled(m.stopping)
                Button{m.cancelScan()}label:{Text(m.stopping ? "중단 중…":"중단")}.buttonStyle(Push()).disabled(m.stopping)
            }
            HStack(spacing:19){
                VStack(alignment:.leading,spacing:14){
                    HStack{
                        Text(pinned==nil ? "실시간 미리보기":"고정한 사진").font(.headline)
                        Spacer()
                        if pinned != nil {Button("실시간으로 돌아가기"){pinned=nil}.buttonStyle(.link)}
                        else {Circle().fill(m.paused ? Color.yellow:mintGlow).frame(width:7,height:7);Text(m.paused ? "정지":(p.live?.action ?? "준비 중")).font(.caption.weight(.medium)).foregroundStyle(subdued)}
                    }
                    GeometryReader {geo in
                        ZStack{
                            RoundedRectangle(cornerRadius:12).fill(Color.black.opacity(0.42))
                            if hide {Image(systemName:"eye.slash").font(.title).foregroundStyle(subdued)}
                            else if let pic=current?.photo {
                                Image(decorative:pic,scale:1).resizable().scaledToFit()
                                    .frame(width:geo.size.width,height:geo.size.height)
                            } else if current==nil {
                                VStack(spacing:12){ProgressView().controlSize(.regular);Text("첫 사진을 준비하고 있어요").foregroundStyle(subdued)}
                            } else {Tag("미리보기를 불러올 수 없어요","icloud.slash").foregroundStyle(subdued)}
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
                        Text(hide ? "사진과 파일명을 가렸어요. 분석은 계속됩니다.":"분류 결과와 판단 근거가 여기에 표시됩니다.").foregroundStyle(subdued).frame(height:92)
                    }
                    if !hide {
                        HStack(spacing:8){
                            ForEach(p.recent){s in
                                Button{pinned=s}label:{
                                    Color.white.opacity(0.04).frame(width:62,height:46)
                                        .overlay{if let img=s.photo{Image(decorative:img,scale:1).resizable().scaledToFill()}}
                                        .clipShape(RoundedRectangle(cornerRadius:7))
                                        .overlay{RoundedRectangle(cornerRadius:7).strokeBorder(pinned?.id==s.id ? ice:lineTint,lineWidth:2)}
                                }.buttonStyle(.plain).help(s.name+" · 선택해서 고정")
                            }
                            Spacer(minLength:0)
                        }.frame(height:46)
                    }
                }.padding(18).surface(18,pane)
                VStack(alignment:.leading,spacing:14){
                    if let total=p.exactScope,p.step<3 {
                        Text("검사 범위").font(.headline)
                        Text("\(total.formatted())장").font(.system(size:28,weight:.bold,design:.rounded)).foregroundStyle(ice)
                        Divider()
                        ForEach(["후보 선별","파일 내용 대조","일치한 사진 분류"].indices,id:\.self){i in
                            Tag(["후보 선별","파일 내용 대조","일치한 사진 분류"][i],i+1<p.step ? "checkmark.circle.fill":"\(i+1).circle")
                                .foregroundStyle(i+1==p.step ? ice:subdued)
                        }
                        Text("원본의 정지 이미지 데이터가 같은 사진만 모읍니다. 유사한 장면은 전체 분석에서 확인할 수 있어요.").foregroundStyle(subdued).font(.callout).fixedSize(horizontal:false,vertical:true)
                    }else{
                    HStack{
                        Text("분류 현황").font(.headline)
                        Spacer()
                        Text(p.counts.values.reduce(0,+).formatted()+"장").font(.headline.monospacedDigit()).foregroundStyle(ice)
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
                    HStack{Text("기록 재사용");Spacer();Text("\(p.reused.formatted())장").foregroundStyle(mintGlow)}
                    if p.shared>0 {
                        HStack{Text("반복 인식 생략");Spacer();Text("\(p.shared.formatted())장").foregroundStyle(mintGlow)}
                            .help("입력 이미지가 일치해서 인식을 한 번 더 하지 않은 수입니다. 동일 파일 여부는 별도로 확인해요.")
                    }
                    }
                    HStack{Text("건너뜀");Spacer();Text("\(p.skipped.formatted())장")}
                    if p.step>1 && p.exactScope==nil {HStack{Text("비슷한 장면");Spacer();Text("\(p.matched.formatted())묶음")}}
                    Spacer(minLength:0)
                    if !hide && !p.active.isEmpty && !m.paused {
                        if p.step==1 || p.exactScope != nil && p.step==3 {
                            Text("인식 중 \(p.processing)장   ·   준비 중 \(max(0,p.active.count-p.processing))장").font(.caption.bold()).foregroundStyle(ice)
                        } else {
                            Text("처리 중  ·  \(p.active.count)장").font(.caption.bold()).foregroundStyle(ice)
                        }
                        Text(p.active.prefix(3).joined(separator:"   ·   ")).lineLimit(2).font(.caption).foregroundStyle(subdued)
                    }
                }.padding(20).frame(width:270).surface(18,pane)
            }
            VStack(alignment:.leading,spacing:12) {
                HStack(spacing:10){
                    if (1...3).contains(p.step) {Text("\(p.step) / 3").font(.caption.bold()).foregroundStyle(ice).padding(.horizontal,9).padding(.vertical,4).surface(6,ice.opacity(0.1))}
                    Text(m.stopping ? "진행하던 작업을 마무리하고 있어요":p.title).font(.system(size:15,weight:.semibold))
                    Spacer()
                    if p.total>0 {
                        Text("\(p.n.formatted()) / \(p.total.formatted())").monospacedDigit()
                        Text(String(format:"%.1f%%",100*p.progress)).font(.system(size:17,weight:.bold,design:.rounded)).foregroundStyle(ice)
                    }else if p.n>0 {Text("\(p.n.formatted())장")}
                }
                if p.total>0 {
                    GeometryReader { geo in
                        ZStack(alignment:.leading){
                            Capsule().fill(Color.white.opacity(0.10))
                            Capsule().fill(LinearGradient(colors:[ice,mintGlow],startPoint:.leading,endPoint:.trailing))
                                .frame(width:geo.size.width*CGFloat(p.progress))
                        }
                    }.frame(height:7).accessibilityElement().accessibilityLabel("진행률").accessibilityValue(Text(p.progress,format:.percent))
                } else {ProgressView().progressViewStyle(.linear).tint(ice)}
                HStack{
                    Text(m.paused ? "현재 사진 처리가 끝나면 대기합니다.":p.exactScope != nil ? "파일 대조는 다시 시작할 때 새로 진행합니다.": (p.cacheEnabled ? "중단해도 완료한 분석은 이 Mac에서 재사용합니다.":"분석 기록을 저장하지 않아요."))
                    Spacer()
                    if p.total>0 {
                        if p.rate>0 && !m.paused {Text(String(format:"%.1f장/초",p.rate));Text("·")}
                        Text("이 단계 남은 시간  "+eta).foregroundStyle(.white)
                    }
                }.font(.system(size:12).monospacedDigit()).foregroundStyle(subdued)
            }.padding(.horizontal,20).padding(.vertical,17).surface(15,pane)
        }.padding(24).background(ink).onChange(of:p.step){_,_ in pinned=nil}
    }
}
