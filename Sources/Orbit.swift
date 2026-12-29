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
                Text(title).font(.system(size:13,weight:on ? .semibold:.medium)).lineLimit(1).minimumScaleFactor(0.82)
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
                Button{m.dialog = .help} label:{Image(systemName:"questionmark.circle").font(.system(size:15)).foregroundStyle(subdued)}.buttonStyle(.plain).help(L.help)
            }.padding(.top,19).padding(.bottom,19).padding(.horizontal,6)
            ScrollView {
                VStack(alignment:.leading,spacing:3) {
                    Text(L.library).font(.caption.weight(.semibold)).foregroundStyle(subdued).padding(.leading,11).padding(.bottom,6)
                    SideLink(.space,L.space,"globe.asia.australia.fill")
                    SideLink(.grid,L.allPhotos,"photo.stack",data.items.count)
                    SideLink(.days,L.byDay,"calendar")
                    SideLink(.advice,L.advice,"checklist",data.proposals.count,Color(red:1,green:0.76,blue:0.38))
                    SideLink(.review,L.groups,"rectangle.on.rectangle.angled",data.groups.count,Color(red:1,green:0.60,blue:0.52))
                    Divider().padding(.vertical,13).padding(.horizontal,8)
                    HStack{
                        Text(L.categories).font(.caption.weight(.semibold)).foregroundStyle(subdued)
                        Spacer()
                        Button{m.go(.space);m.split=true}label:{Image(systemName:"circle.grid.3x3.fill").foregroundStyle(subdued)}.buttonStyle(.plain).help(L.showPlanets)
                    }.padding(.horizontal,11).padding(.bottom,6)
                    ForEach(data.kinds){kind in SideLink(.kind(kind),kind.name,kind.icon,groups[kind]?.count,kind.color)}
                }
            }.scrollIndicators(.hidden)
            VStack(alignment:.leading,spacing:12) {
                if data.origin == .demo {
                    Tag(L.demoActive,"sparkles").font(.system(size:12,weight:.medium)).foregroundStyle(ice)
                    Text(L.start).font(.system(size:12)).lineSpacing(3).foregroundStyle(subdued)
                } else {
                    Text(data.label).lineLimit(1).font(.headline)
                    if let n=data.exactScope {Text(L.checked(n.formatted(), data.items.count.formatted())).foregroundStyle(ice).font(.caption)}
                    if data.elapsed>0 {
                        Text(L.runtime(durationLabel(data.elapsed), data.reused.formatted())).foregroundStyle(subdued).font(.caption).lineLimit(2)
                        if data.shared>0 {Text(L.shared(data.shared.formatted())).foregroundStyle(ice).font(.caption)}
                    }
                    Button{m.openSave()} label:{Tag(data.origin == .folder ? L.copySorted:L.makeAlbums,"square.and.arrow.up").frame(maxWidth:.infinity)}.buttonStyle(Push(strong:true))
                    Button(L.backDemo){m.reset(.sample())}.buttonStyle(.plain).font(.caption).foregroundStyle(subdued)
                }
            }.padding(14).frame(maxWidth:.infinity,alignment:.leading).surface().padding(.bottom,14)
            HStack(spacing:2) {
                ForEach(Language.allCases,id:\.self) { lang in
                    Button { m.setLanguage(lang) } label: {
                        Text(lang.name).font(.system(size:12,weight:.semibold)).lineLimit(1)
                            .foregroundStyle(lang == m.language ? ice : subdued)
                            .frame(maxWidth:.infinity,minHeight:28).contentShape(Rectangle())
                            .background(RoundedRectangle(cornerRadius:7).fill(lang == m.language ? ice.opacity(0.14):.clear))
                    }.buttonStyle(.plain)
                        .accessibilityAddTraits(lang == m.language ? .isSelected : [])
                }
            }.padding(3).surface(10).padding(.bottom,12)
            .accessibilityElement(children:.contain).accessibilityLabel(tr("Language","Sprache","언어"))
            Tag(L.local,"lock.fill").foregroundStyle(subdued).font(.system(size:11)).padding(.leading,10).padding(.bottom,17)
        }.padding(.horizontal,13).frame(width:242).background(pane)
    }
}
struct Header:View {
    @EnvironmentObject var m:Store
    var title:String{
        switch m.page{case .space:return L.space;case .grid:return L.allPhotos;case .review:return L.groups;case .days:return L.byDay;case .kind(let k):return k.name;case .advice:return L.advice}
    }
    var body:some View {
        HStack(spacing:10) {
            Text(title).font(.system(size:22,weight:.bold)).lineLimit(1).minimumScaleFactor(0.75)
            if m.library.exactScope != nil {
                Text(L.exactOnly).font(.caption).foregroundStyle(ice).padding(.horizontal,8).padding(.vertical,5).surface(7,ice.opacity(0.09))
            }
            if m.library.origin == .demo {
                Text(L.demo).font(.system(size:11,weight:.semibold)).foregroundStyle(ice).padding(.horizontal,9).padding(.vertical,5).surface(7,ice.opacity(0.09))
            }
            Spacer()
            Button{m.folder()}label:{Tag(L.choose,"folder")}.buttonStyle(Push())
            Button{m.photos()}label:{Tag(L.connect,"photo.on.rectangle.angled")}.buttonStyle(Push(strong:true))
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
        case 1:return L.storyGlobe(m.library.items.count.formatted())
        case 2:return L.storyGroups(m.library.groups.count.formatted())
        case 3:return L.storyPicks(m.marks.count.formatted())
        case 4:return L.storyCategories(m.library.kinds.count)
        case 5:return L.selectedSize
        default:return ""
        }
    }
    var body:some View{
        let lib=m.library
        VStack(spacing:0){
            ZStack{
                PlanetStage(library:lib,phase:m.phase,token:m.replay,run:m.playing,split:m.split,ratio:Float(m.marks.count)/Float(max(1,lib.items.count)),story:m.story,failure:$m.failedGPU)
                if let error=m.failedGPU{
                    VStack(spacing:12){Text(L.gpuError).font(.title2.bold());Text(error).lineLimit(4).foregroundStyle(subdued);Button(L.seeList){m.go(.grid)}.buttonStyle(Push())}.padding(30)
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
                    VStack{Spacer();Text(L.gestures).foregroundStyle(subdued).font(.system(size:12)).padding(.bottom,13)}.allowsHitTesting(false)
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
                    if !m.saving {Button(L.stop){m.stop?.stop();m.phase?.title=L.finishing}.buttonStyle(Push())}
                }.padding(23).surface(16).padding(.horizontal,24).padding(.bottom,22)
            } else {
                HStack(spacing:0){
                    Button{m.go(.grid)}label:{Metric(icon:"photo.stack.fill",label:L.totalPhotos,value:L.countPhotos(lib.items.count.formatted()),tint:ice)}
                    Divider().frame(height:39)
                    Button{m.go(.review)}label:{Metric(icon:"square.on.square",label:L.duplicateGroups,value:L.countGroups(lib.groups.count.formatted()),tint:Color(red:1,green:0.60,blue:0.52))}
                    Divider().frame(height:39)
                    Button{m.go(.advice)}label:{Metric(icon:"internaldrive",label:L.selectedSize,value:m.summary,tint:Color(red:0.38,green:0.89,blue:0.74))}
                        .help(L.sizeHint)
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
                        Tag(split ? L.planets:L.globe,split ? "circle.grid.2x2.fill":"globe.asia.australia")
                            .font(.system(size:12,weight:.semibold)).padding(.horizontal,13).frame(height:29)
                            .foregroundStyle(m.split==split ? Color.white:subdued)
                            .background(RoundedRectangle(cornerRadius:7).fill(Color.white.opacity(m.split==split ? 0.13:0)))
                    }.buttonStyle(.plain)
                }
            }.padding(3).surface(10)
            Spacer()
            Button{if m.story>0 {m.stopReplay()} else {m.showResults()}}label:{
                Tag(m.story>0 ? L.endReplay:L.playResults,m.story>0 ? "stop.fill":"play.rectangle.fill")
                    .font(.system(size:12,weight:.semibold)).foregroundStyle(ice).padding(.horizontal,13).frame(height:33).surface(18)
            }.help(L.tour)
            Button{m.stopReplay();m.replay+=1;m.split=false;m.playing=true}label:{Image(systemName:"arrow.counterclockwise").frame(width:33,height:33).surface(18)}.help(L.replay)
            Button{m.stopReplay();m.playing.toggle()}label:{Image(systemName:m.playing ? "pause.fill":"play.fill").frame(width:33,height:33).surface(18)}.help(m.playing ? L.pauseGlobe:L.rotate)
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
        .alert(item:$m.notice){v in Alert(title:Text(v.head),message:Text(v.text),dismissButton:.default(Text(L.ok)))}
    }
}
#if !ORBIT_TEST
@main struct OrbitApp:App {
    @StateObject private var model=Store()
    var body:some Scene {
        Window("Orbit",id:"main"){Root().id(model.language).environmentObject(model).environment(\.locale,model.language.locale).tint(ice)}
            .defaultSize(width:1170,height:785).windowResizability(.contentMinSize)
            .commands {
                CommandGroup(replacing:.newItem){
                    Button(L.openFolder){model.folder()}.keyboardShortcut("o").disabled(model.frozen || model.dialog != nil || model.preview != nil)
                    Button(L.openLibrary){model.photos()}.keyboardShortcut("i").disabled(model.frozen || model.dialog != nil || model.preview != nil)
                }
                CommandMenu(tr("Language","Sprache","언어")) {
                    ForEach(Language.allCases,id:\.self) { language in
                        Button((model.language == language ? "✓  " : "") + language.name) { model.setLanguage(language) }
                            .disabled(model.frozen || model.dialog != nil || model.preview != nil)
                    }
                }
                CommandGroup(replacing:.help){Button(L.guide){model.dialog = .help}.disabled(model.frozen || model.dialog != nil || model.preview != nil)}
            }
    }
}
#endif
