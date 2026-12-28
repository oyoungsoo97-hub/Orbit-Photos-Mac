import SwiftUI
import AppKit

let ice=Color(red:0.54,green:0.79,blue:1)
let subdued=Color(red:0.61,green:0.67,blue:0.76)
let ink=Color(red:0.031,green:0.044,blue:0.083)
let pane=Color(red:0.055,green:0.068,blue:0.11)
let lineTint=Color.white.opacity(0.10)
extension View {
    func surface(_ r:CGFloat=12,_ fill:Color=Color.white.opacity(0.045))->some View {
        self.background(RoundedRectangle(cornerRadius:r,style:.continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius:r,style:.continuous).strokeBorder(lineTint,lineWidth:0.8))
    }
}
struct Push:ButtonStyle {
    var strong=false
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.font(.system(size:13,weight:.semibold)).padding(.horizontal,15).frame(height:35)
            .foregroundStyle(strong ? Color(red:0.02,green:0.085,blue:0.17) : .white)
            .surface(10,strong ? ice:Color.white.opacity(0.065)).opacity(configuration.isPressed ? 0.6:1)
            .contentShape(Rectangle())
    }
}
struct Tag:View {
    let title:String,icon:String
    init(_ title:String,_ icon:String){self.title=title;self.icon=icon}
    var body:some View{HStack(spacing:7){Image(systemName:icon);Text(title)}}
}
struct SideLink:View {
    @EnvironmentObject var model:Store
    let page:Page,title:String,icon:String,count:Int?,tint:Color
    @State var over=false
    init(_ page:Page,_ title:String,_ icon:String,_ count:Int?=nil,_ tint:Color=ice){self.page=page;self.title=title;self.icon=icon;self.count=count;self.tint=tint}
    var body: some View{
        let on=model.page==page
        Button{model.go(page)} label:{
            HStack(spacing:10){
                Image(systemName:icon).font(.system(size:14,weight:.medium)).frame(width:19).foregroundStyle(tint)
                Text(title).font(.system(size:13,weight:on ? .semibold:.medium))
                Spacer()
                if let count{Text(count.formatted()).font(.system(size:12,design:.rounded)).foregroundStyle(on ? ice:subdued)}
            }.padding(.horizontal,10).frame(height:34).contentShape(Rectangle())
                .background(RoundedRectangle(cornerRadius:8).fill(on ? ice.opacity(0.14):Color.white.opacity(over ? 0.055:0)))
        }.buttonStyle(.plain).onHover{over=$0}
    }
}
struct Sidebar:View {
    @EnvironmentObject var m:Store
    var body:some View {
        let data=m.library,groups=data.byKind
        VStack(alignment:.leading,spacing:0) {
            HStack(spacing:8) {
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:42,height:42)
                Text("Orbit").font(.system(size:27,weight:.bold,design:.rounded)).tracking(-1)
                Spacer()
                Button{m.dialog = .help} label:{Image(systemName:"questionmark.circle").font(.system(size:15)).foregroundStyle(subdued)}.buttonStyle(.plain).help("사용 방법")
            }.padding(.top,19).padding(.bottom,19).padding(.horizontal,6)
            ScrollView {
                VStack(alignment:.leading,spacing:3) {
                    Text("보관함").font(.caption.weight(.semibold)).foregroundStyle(subdued).padding(.leading,11).padding(.bottom,6)
                    SideLink(.space,"사진 우주","globe.asia.australia.fill")
                    SideLink(.grid,"모든 사진","photo.stack",data.items.count)
                    SideLink(.days,"날짜별 보기","calendar")
                    SideLink(.advice,"삭제 추천","checklist",data.proposals.count,Color(red:1,green:0.76,blue:0.38))
                    SideLink(.review,"중복 및 유사 사진","rectangle.on.rectangle.angled",data.groups.count,Color(red:1,green:0.60,blue:0.52))
                    Divider().padding(.vertical,13).padding(.horizontal,8)
                    HStack{
                        Text("카테고리").font(.caption.weight(.semibold)).foregroundStyle(subdued)
                        Spacer()
                        Button{m.go(.space);m.split=true}label:{Image(systemName:"circle.grid.3x3.fill").foregroundStyle(subdued)}.buttonStyle(.plain).help("행성으로 보기")
                    }.padding(.horizontal,11).padding(.bottom,6)
                    ForEach(data.kinds){kind in SideLink(.kind(kind),kind.name,kind.icon,groups[kind]?.count,kind.color)}
                }
            }.scrollIndicators(.hidden)
            VStack(alignment:.leading,spacing:12) {
                if data.origin == .demo {
                    Tag("체험용 사진으로 보는 중","sparkles").font(.system(size:12,weight:.medium)).foregroundStyle(ice)
                    Text("사진 앱이나 폴더를 선택해\n내 사진으로 시작하세요.").font(.system(size:12)).lineSpacing(3).foregroundStyle(subdued)
                } else {
                    Text(data.label).lineLimit(1).font(.headline)
                    if let n=data.exactScope {Text("검사 \(n.formatted())장 · 일치 \(data.items.count.formatted())장").foregroundStyle(ice).font(.caption)}
                    if data.elapsed>0 {
                        Text("분석 \(durationLabel(data.elapsed)) · 재사용 \(data.reused.formatted())장").foregroundStyle(subdued).font(.caption).lineLimit(2)
                        if data.shared>0 {Text("반복 인식 생략 \(data.shared.formatted())장").foregroundStyle(ice).font(.caption)}
                    }
                    Button{m.openSave()} label:{Tag(data.origin == .folder ? "분류한 사진 복사":"앨범 만들기","square.and.arrow.up").frame(maxWidth:.infinity)}.buttonStyle(Push(strong:true))
                    Button("체험용 사진으로 돌아가기"){m.reset(.sample())}.buttonStyle(.plain).font(.caption).foregroundStyle(subdued)
                }
            }.padding(14).frame(maxWidth:.infinity,alignment:.leading).surface().padding(.bottom,14)
            Tag("이 Mac에서 분석","lock.fill").foregroundStyle(subdued).font(.system(size:11)).padding(.leading,10).padding(.bottom,17)
        }.padding(.horizontal,13).frame(width:216).background(pane)
    }
}
struct Header:View {
    @EnvironmentObject var m:Store
    var title:String{
        switch m.page{case .space:return "사진 우주";case .grid:return "모든 사진";case .review:return "중복 및 유사 사진";case .days:return "날짜별 보기";case .kind(let k):return k.name;case .advice:return "삭제 추천"}
    }
    var body:some View {
        HStack(spacing:10) {
            Text(title).font(.system(size:22,weight:.bold))
            if m.library.exactScope != nil {
                Text("동일 사진만").font(.caption).foregroundStyle(ice).padding(.horizontal,8).padding(.vertical,5).surface(7,ice.opacity(0.09))
            }
            if m.library.origin == .demo {
                Text("체험 모드").font(.system(size:11,weight:.semibold)).foregroundStyle(ice).padding(.horizontal,9).padding(.vertical,5).surface(7,ice.opacity(0.09))
            }
            Spacer()
            Button{m.folder()}label:{Tag("폴더 선택","folder")}.buttonStyle(Push())
            Button{m.photos()}label:{Tag("사진 앱 연결","photo.on.rectangle.angled")}.buttonStyle(Push(strong:true))
        }.padding(.horizontal,27).frame(height:69)
    }
}
struct Metric:View {
    let icon:String,label:String,value:String,tint:Color
    var body:some View {
        HStack(spacing:13) {
            Image(systemName:icon).foregroundStyle(tint).font(.system(size:17,weight:.medium)).frame(width:39,height:39).background(Circle().fill(tint.opacity(0.11)))
            VStack(alignment:.leading,spacing:4) {
                Text(label).font(.system(size:12,weight:.medium)).foregroundStyle(subdued)
                Text(value).font(.system(size:21,weight:.semibold,design:.rounded)).minimumScaleFactor(0.72).lineLimit(1)
            }
        }.frame(maxWidth:.infinity,alignment:.center).contentShape(Rectangle())
    }
}
struct SpaceView:View {
    @EnvironmentObject var m:Store
    var storyText:String {
        switch m.story {
        case 1:return "사진 \(m.library.items.count.formatted())장이 모여 만든 지구"
        case 2:return "중복·유사 사진 \(m.library.groups.count.formatted())묶음"
        case 3:return "정리 후보 \(m.marks.count.formatted())장"
        case 4:return "카테고리 \(m.library.kinds.count)개"
        case 5:return "정리 후보 용량"
        default:return ""
        }
    }
    var body:some View{
        let lib=m.library
        VStack(spacing:0){
            ZStack{
                PlanetStage(library:lib,phase:m.phase,token:m.replay,run:m.playing,split:m.split,ratio:Float(m.marks.count)/Float(max(1,lib.items.count)),story:m.story,failure:$m.failedGPU)
                if let error=m.failedGPU{
                    VStack(spacing:12){Text("3D 보기를 시작할 수 없어요").font(.title2.bold());Text(error).lineLimit(4).foregroundStyle(subdued);Button("사진 목록 보기"){m.go(.grid)}.buttonStyle(Push())}.padding(30)
                }
                if m.split && m.phase==nil {
                    GeometryReader { geo in
                        let kinds=lib.kinds,by=lib.byKind
                        ForEach(Array(kinds.enumerated()),id:\.element){ i,k in
                            let (x,y,r)=slot(geo.size,kinds.count,i)
                            Button{m.go(.kind(k))}label:{
                                VStack(spacing:0) {
                                    Color.clear.frame(width:2*r,height:2*r+9)
                                    HStack(spacing:6){Text(k.name).fontWeight(.semibold);Text((by[k]?.count ?? 0).formatted()).foregroundStyle(k.color)}.font(.system(size:13))
                                }.contentShape(Rectangle())
                            }.position(x:x,y:y+12).buttonStyle(.plain)
                        }
                    }.transition(.opacity.animation(.easeIn(duration:0.27).delay(0.78)))
                }
                if m.story>0 && m.story != 4 {
                    if m.story==5 {
                        VStack(spacing:4){
                            Text(storyText).foregroundStyle(ice).font(.headline)
                            Text(m.summary).font(.system(size:50,weight:.bold,design:.rounded))
                        }.padding(.horizontal,30).padding(.vertical,17).surface(22,ink.opacity(0.90)).transition(.opacity.animation(.easeIn.delay(0.65))).allowsHitTesting(false)
                    } else {
                        VStack{Text(storyText).font(.system(size:17,weight:.semibold)).padding(.horizontal,17).padding(.vertical,8).surface(19,ink.opacity(0.83)).padding(.top,13);Spacer()}.allowsHitTesting(false)
                    }
                }
                if !m.split && m.phase==nil && m.failedGPU==nil && m.story==0 {
                    VStack{Spacer();Text("드래그로 회전  ·  스크롤로 확대").foregroundStyle(subdued).font(.system(size:12)).padding(.bottom,13)}.allowsHitTesting(false)
                }
            }.clipped()
            if let phase=m.phase {
                HStack(spacing:18) {
                    VStack(alignment:.leading,spacing:9){
                        HStack{
                            Text(phase.title).font(.headline);Spacer()
                            if phase.total>0{Text("\(phase.n.formatted()) / \(phase.total.formatted())").monospacedDigit().foregroundStyle(ice)}
                        }
                        if phase.total>0 {ProgressView(value:phase.progress).tint(ice)} else {ProgressView().controlSize(.small)}
                    }
                    if !m.saving {Button("중단"){m.stop?.stop();m.phase?.title="진행 중인 사진을 마무리하고 있어요"}.buttonStyle(Push())}
                }.padding(23).surface(16).padding(.horizontal,24).padding(.bottom,22)
            } else {
                HStack(spacing:0){
                    Button{m.go(.grid)}label:{Metric(icon:"photo.stack.fill",label:"전체 사진",value:"\(lib.items.count.formatted())장",tint:ice)}
                    Divider().frame(height:39)
                    Button{m.go(.review)}label:{Metric(icon:"square.on.square",label:"중복·유사 사진",value:"\(lib.groups.count.formatted())묶음",tint:Color(red:1,green:0.60,blue:0.52))}
                    Divider().frame(height:39)
                    Button{m.go(.advice)}label:{Metric(icon:"internaldrive",label:"정리 후보 용량",value:m.summary,tint:Color(red:0.38,green:0.89,blue:0.74))}
                        .help("선택한 후보의 크기 합계입니다. 크기 미상은 제외하며 실제 확보되는 저장 공간과 다를 수 있어요.")
                }.buttonStyle(.plain).frame(height:84).surface(16,Color.white.opacity(0.047)).padding(.horizontal,26).padding(.bottom,22)
            }
        }
    }
}
struct SpaceToolbar:View {
    @EnvironmentObject var m:Store
    var body:some View {
        HStack(spacing:9){
            HStack(spacing:2){
                ForEach([false,true],id:\.self){split in
                    Button{m.stopReplay();withAnimation(.easeInOut(duration:0.24)){m.split=split}}label:{
                        Tag(split ? "행성":"지구본",split ? "circle.grid.2x2.fill":"globe.asia.australia")
                            .font(.system(size:12,weight:.semibold)).padding(.horizontal,13).frame(height:29)
                            .foregroundStyle(m.split==split ? Color.white:subdued)
                            .background(RoundedRectangle(cornerRadius:7).fill(Color.white.opacity(m.split==split ? 0.13:0)))
                    }.buttonStyle(.plain)
                }
            }.padding(3).surface(10)
            Spacer()
            Button{if m.story>0 {m.stopReplay()} else {m.showResults()}}label:{
                Tag(m.story>0 ? "재생 종료":"결과 재생",m.story>0 ? "stop.fill":"play.rectangle.fill")
                    .font(.system(size:12,weight:.semibold)).foregroundStyle(ice).padding(.horizontal,13).frame(height:33).surface(18)
            }.help("사진 모으기부터 카테고리별 행성까지 연속 재생")
            Button{m.stopReplay();m.replay+=1;m.split=false;m.playing=true}label:{Image(systemName:"arrow.counterclockwise").frame(width:33,height:33).surface(18)}.help("사진 모으기 다시 재생")
            Button{m.stopReplay();m.playing.toggle()}label:{Image(systemName:m.playing ? "pause.fill":"play.fill").frame(width:33,height:33).surface(18)}.help(m.playing ? "회전 멈추기":"회전 시작")
        }.buttonStyle(.plain).padding(.horizontal,27).padding(.top,5).padding(.bottom,5)
    }
}
struct Root:View {
    @EnvironmentObject var m:Store
    var body:some View{
        Group {
        if let p=m.phase,!m.saving {
            ScanDashboard(p:p)
        } else {
        HStack(spacing:0){
            Sidebar().disabled(m.frozen)
            Divider()
            VStack(spacing:0) {
                Header().disabled(m.frozen)
                if m.page == .space {
                    if m.phase==nil {SpaceToolbar().disabled(m.frozen)}
                    SpaceView()
                } else if m.page == .advice {AdviceScreen()} else { Gallery() }
            }
        }
        }
        }.frame(minWidth:965,minHeight:685).background(ink).preferredColorScheme(.dark)
        .sheet(item:$m.dialog){d in
            switch d {case .source: SourcePicker();case .save: SavePicker();case .help: Guide()}
        }
        .sheet(item:$m.preview){shot in Viewer(shot:shot)}
        .alert(item:$m.notice){v in Alert(title:Text(v.head),message:Text(v.text),dismissButton:.default(Text("확인")))}
    }
}
#if !ORBIT_TEST
@main struct OrbitApp:App {
    @StateObject private var model=Store()
    var body:some Scene {
        Window("Orbit",id:"main"){Root().environmentObject(model).tint(ice)}
            .defaultSize(width:1170,height:785).windowResizability(.contentMinSize)
            .commands {
                CommandGroup(replacing:.newItem){
                    Button("사진 폴더 선택…"){model.folder()}.keyboardShortcut("o").disabled(model.frozen || model.dialog != nil || model.preview != nil)
                    Button("사진 앱 연결…"){model.photos()}.keyboardShortcut("i").disabled(model.frozen || model.dialog != nil || model.preview != nil)
                }
                CommandGroup(replacing:.help){Button("Orbit 사용 방법"){model.dialog = .help}.disabled(model.frozen || model.dialog != nil || model.preview != nil)}
            }
    }
}
#endif
