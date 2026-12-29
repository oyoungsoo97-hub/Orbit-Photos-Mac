import SwiftUI
import Photos
struct Gallery:View {
    @EnvironmentObject var m:Store
    @State var exactOnly=false
    var body:some View {
        let data=m.library, review=m.page == .review
        let scope:[Shot]={
            if case .kind(let k)=m.page {return data.byKind[k] ?? []}
            return data.items
        }()
        let items=m.search.isEmpty ? scope:scope.filter{s in
            [s.input.name,s.dateName,s.kind.name,s.subtitle].joined(separator:" ").localizedCaseInsensitiveContains(m.search)
        }
        let groups=exactOnly ? data.groups.filter{$0.exact}:data.groups
        VStack(spacing:16){
            if review {
                VStack(alignment:.leading,spacing:9) {
                    HStack{
                        Text(L.selected(m.marks.count.formatted(), m.summary)).font(.headline).foregroundStyle(ice)
                        Spacer()
                        if data.exactScope==nil {Toggle(L.identicalOnly,isOn:$exactOnly).toggleStyle(.checkbox)}
                        Button(L.restore){m.marks=data.suggested}.disabled(data.groups.isEmpty)
                        Button(L.clearAll){m.marks=[]}.disabled(m.marks.isEmpty)
                    }
                    Text(L.reviewHint).foregroundStyle(subdued)
                    if m.selected.contains(where:{$0.input.size==0}){Text(L.missingSizes).font(.caption).foregroundStyle(.yellow)}
                }.padding(15).surface()
            } else {
                HStack{
                    Image(systemName:"magnifyingglass").foregroundStyle(subdued)
                    TextField(L.search,text:$m.search).textFieldStyle(.plain)
                    if !m.search.isEmpty{Button{m.search=""}label:{Image(systemName:"xmark.circle.fill")}.buttonStyle(.plain)}
                    Text(L.countPhotos(items.count.formatted())).foregroundStyle(subdued)
                }.padding(12).surface()
            }
            if review && groups.isEmpty || !review && items.isEmpty {
                Spacer()
                ContentUnavailableView(review ? L.noMatches:L.noResults,systemImage:review ? "checkmark.circle":"magnifyingglass")
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(alignment:.leading,spacing:20){
                        if review {
                            ForEach(groups){g in
                                VStack(alignment:.leading,spacing:10) {
                                    HStack {
                                        Tag(g.exact ? L.sameFiles:L.similar,g.exact ? "doc.on.doc":"rectangle.stack").font(.headline)
                                        Text(L.groupCount(g.shots.count)).foregroundStyle(subdued)
                                        Spacer()
                                        Text(g.shots[0].dateName).foregroundStyle(subdued)
                                    }
                                    LazyVGrid(columns:[GridItem(.adaptive(minimum:183,maximum:265),spacing:14)],alignment:.leading,spacing:15) {
                                        ForEach(g.shots){s in PhotoCard(shot:s,group:g)}
                                    }
                                }.padding(16).surface()
                            }
                        } else if m.page == .days {
                            let days=Dictionary(grouping:items,by:\.dateName)
                            ForEach(days.keys.sorted(by:>),id:\.self){k in
                                Section { grid(days[k] ?? []) } header: { Text(k).font(.title3.bold()) }
                            }
                        } else { grid(items) }
                    }.padding(.bottom,20)
                }.id("\(String(describing:m.page))-\(data.id)-\(exactOnly)")
            }
        }.padding(.horizontal,26).padding(.bottom,14)
    }
    func grid(_ shots:[Shot])->some View{
        LazyVGrid(columns:[GridItem(.adaptive(minimum:153,maximum:240),spacing:15)],alignment:.leading,spacing:19) {
            ForEach(shots){s in PhotoCard(shot:s,group:nil)}
        }
    }
}
struct PhotoCard:View {
    @EnvironmentObject var m:Store
    let shot:Shot,group:Match?
    var body:some View{
        let selected=m.marks.contains(shot.id)
        VStack(alignment:.leading,spacing:7){
            Button{m.preview=shot}label:{
                Color.white.opacity(0.06).aspectRatio(1.15,contentMode:.fit)
                    .overlay{LoadedPhoto(shot:shot,crop:true)}
                    .clipShape(RoundedRectangle(cornerRadius:11))
                    .overlay(alignment:.topLeading){
                        HStack(spacing:5) {
                            if shot.input.favorite {Image(systemName:"heart.fill").foregroundStyle(.pink).padding(5).background(.black.opacity(0.75),in:Circle())}
                            if let group,group.shots.first?.id==shot.id {
                                Text(L.keepHint).font(.caption.weight(.bold)).padding(6).background(.black.opacity(0.72),in:RoundedRectangle(cornerRadius:6))
                            }
                        }.padding(8)
                    }
                    .overlay{if selected && group != nil {RoundedRectangle(cornerRadius:11).strokeBorder(ice,lineWidth:2)}}
            }.buttonStyle(.plain).help(L.enlarge)
            Text(shot.input.name).lineLimit(1).truncationMode(.middle).font(.system(size:12,weight:.medium))
            if let group {
                Text(shot.pixels+"  ·  "+(shot.input.size>0 ? byteText(shot.input.size):L.unknownSize)).font(.caption).foregroundStyle(subdued)
                Button{m.pick(shot,in:group)}label:{
                    Tag(selected ? L.pick:L.keep,selected ? "checkmark.square.fill":"square").font(.system(size:12,weight:.semibold)).foregroundStyle(selected ? ice:subdued)
                }.buttonStyle(.plain).disabled(!selected && group.shots.filter{!m.marks.contains($0.id)}.count==1)
            } else {
                HStack(spacing:4){
                    Text(shot.sub.isEmpty ? shot.kind.name:shot.subtitle).foregroundStyle(shot.kind.color)
                    Spacer()
                    Text(shot.dateName).foregroundStyle(subdued)
                }.lineLimit(1).font(.system(size:11))
            }
        }
    }
}
struct Viewer:View {
    @EnvironmentObject var m:Store
    @Environment(\.dismiss) var dismiss
    let shot:Shot
    @State var image:CGImage?
    @State var loaded=false
    @State var category:Kind = .other
    var body:some View {
        VStack(spacing:16){
            HStack{
                Text(shot.input.name).font(.headline).lineLimit(1).truncationMode(.middle)
                Spacer()
                Button(L.close){dismiss()}.keyboardShortcut(.cancelAction)
            }
            ZStack{
                Color.black.opacity(0.6)
                if let p=image ?? shot.preview {Image(decorative:p,scale:1).resizable().scaledToFit()}
                if !loaded {ProgressView().padding(13).background(.thinMaterial,in:Circle())}
            }.clipShape(RoundedRectangle(cornerRadius:12))
            HStack{
                VStack(alignment:.leading,spacing:5){
                    Text(shot.dateName+"   "+shot.pixels+(shot.input.size>0 ? "   "+byteText(shot.input.size):""))
                    if !shot.insight.isEmpty {Text(shot.insight).foregroundStyle(ice).font(.caption).lineLimit(2)}
                    Text(shot.details).foregroundStyle(subdued).font(.caption)
                    if let hint=shot.protection ?? shot.qualityHints.first ?? shot.captureHint {
                        Text(hint).font(.caption).foregroundStyle(ice).fixedSize(horizontal:false,vertical:true)
                    }
                    if let url=shot.input.url {
                        Button(L.finder){NSWorkspace.shared.activateFileViewerSelecting([url])}.buttonStyle(.link)
                    }
                    if loaded && image==nil {Text(shot.thumb.isEmpty ? L.missing:L.thumbOnly).foregroundStyle(.yellow)}
                }
                Spacer()
                Picker(L.category,selection:$category){ForEach(Kind.allCases){k in Text(k.name).tag(k)}}.fixedSize()
                Button(L.apply){m.label(shot,as:category);dismiss()}.disabled(category==shot.kind)
            }
        }.padding(22).frame(width:min(860,(NSScreen.main?.visibleFrame.width ?? 1060)-100),height:min(685,(NSScreen.main?.visibleFrame.height ?? 860)-90)).background(ink)
            .onAppear{
                category=shot.kind
                DispatchQueue.global(qos:.userInitiated).async{let big=shot.input.image(1640);DispatchQueue.main.async{image=big;loaded=true}}
            }
    }
}
struct Guide:View {
    @Environment(\.dismiss) var dismiss
    var body:some View{
        VStack(alignment:.leading,spacing:13){
            Text(L.guide).font(.title.bold())
            piece(L.guideImport,L.guideImportText)
            piece(L.guideGlobe,L.guideGlobeText)
            piece(L.guideAdvice,L.guideAdviceText)
            piece(L.guideSave,L.guideSaveText)
            CacheSettings()
            HStack{Text(L.credit).font(.caption).foregroundStyle(subdued);Spacer();Button(L.ok){dismiss()}.keyboardShortcut(.defaultAction)}
        }.padding(30).frame(width:580).background(pane)
    }
    func piece(_ title:String,_ txt:String)->some View {
        VStack(alignment:.leading,spacing:6){Text(title).font(.headline).foregroundStyle(ice);Text(txt).lineSpacing(3).fixedSize(horizontal:false,vertical:true)}
    }
}
struct SourcePicker:View {
    @EnvironmentObject var m:Store
    var body:some View{
        VStack(alignment:.leading,spacing:20) {
            Text(L.importTitle).font(.title2.bold())
            Picker(L.album,selection:$m.sourceID){
                Text(L.entireLibrary).tag("")
                ForEach(m.albums,id:\.localIdentifier){a in Text(a.localizedTitle ?? L.untitled).tag(a.localIdentifier)}
            }
            Picker(L.range,selection:$m.span){
                ForEach(Span.allCases,id:\.self){p in Text(p.name).tag(p)}
            }.pickerStyle(.segmented)
            Picker(L.mode,selection:$m.exactOnly){
                Text(L.full).tag(false)
                Text(L.quick).tag(true)
            }.pickerStyle(.segmented)
            if m.exactOnly {
                Text(L.quickHint).font(.callout).foregroundStyle(ice).fixedSize(horizontal:false,vertical:true)
            }
            Toggle(L.cloud,isOn:$m.cloud)
            CacheSettings()
            Text(L.cloudHint).font(.callout).foregroundStyle(subdued).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
            HStack{Spacer();Button(L.cancel){m.dialog=nil}.keyboardShortcut(.cancelAction);Button(m.exactOnly ? L.find:L.analyze){m.scan(duplicates:m.exactOnly)}.buttonStyle(Push(strong:true))}
        }.padding(28).frame(width:520).background(pane)
    }
}
struct SavePicker:View {
    @EnvironmentObject var m:Store
    var body:some View{
        let batches=Writer.batches(m.library,m.marks,m.plan)
        let photos=m.library.origin == .photos
        let count=batches.reduce(0){$0+$1.items.count}
        let total=batches.reduce(Int64(0)){$0+$1.items.reduce(0){$0+$1.input.size}}
        VStack(alignment:.leading,spacing:16){
            Text(photos ? L.exportPhotos:L.exportFolder).font(.title2.bold())
            Picker(L.groupBy,selection:$m.plan){ForEach(Plan.allCases,id:\.self){p in Text(p.name).tag(p)}}.pickerStyle(.segmented).labelsHidden()
            Text(photos ? L.sync : L.spaceNeeded(byteText(total))).foregroundStyle(subdued).fixedSize(horizontal:false,vertical:true)
            if m.plan == .places {Text(L.locations).foregroundStyle(ice).font(.callout).fixedSize(horizontal:false,vertical:true)}
            ScrollView {
                LazyVStack(alignment:.leading,spacing:9){
                    if batches.isEmpty{Text(L.emptyPicks)}
                    ForEach(Array(batches.enumerated()),id:\.offset){_,b in HStack{Text(b.name);Spacer();Text(L.groupCount(b.items.count)).foregroundStyle(subdued)}}
                }.padding(12)
            }.frame(height:177).surface()
            HStack {
                Text(L.batchCount(batches.count.formatted(), count.formatted())).font(.headline)
                Spacer();Button(L.cancel){m.dialog=nil}.keyboardShortcut(.cancelAction)
                Button(photos ? L.create:L.destination){m.write(batches)}.buttonStyle(Push(strong:true)).disabled(batches.isEmpty).opacity(batches.isEmpty ? 0.4:1)
            }
        }.padding(26).frame(width:565).background(pane)
    }
}
