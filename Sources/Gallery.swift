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
            [s.input.name,s.dateName,s.kind.name,s.sub].joined(separator:" ").localizedCaseInsensitiveContains(m.search)
        }
        let groups=exactOnly ? data.groups.filter{$0.exact}:data.groups
        VStack(spacing:16){
            if review {
                VStack(alignment:.leading,spacing:9) {
                    HStack{
                        Text("정리 후보 \(m.marks.count)장  ·  \(m.summary)").font(.headline).foregroundStyle(ice)
                        Spacer()
                        if data.exactScope==nil {Toggle("동일 파일만",isOn:$exactOnly).toggleStyle(.checkbox)}
                        Button("추천 복원"){m.marks=data.suggested}.disabled(data.groups.isEmpty)
                        Button("모두 해제"){m.marks=[]}.disabled(m.marks.isEmpty)
                    }
                    Text("체크한 사진만 정리 후보에 포함됩니다. 원본은 삭제되지 않아요. ‘삭제 추천’에서 추천 이유를 볼 수 있어요.").foregroundStyle(subdued)
                    if m.selected.contains(where:{$0.input.size==0}){Text("크기 미상인 항목은 용량 합계에서 제외했어요.").font(.caption).foregroundStyle(.yellow)}
                }.padding(15).surface()
            } else {
                HStack{
                    Image(systemName:"magnifyingglass").foregroundStyle(subdued)
                    TextField("파일명, 날짜, 카테고리 검색",text:$m.search).textFieldStyle(.plain)
                    if !m.search.isEmpty{Button{m.search=""}label:{Image(systemName:"xmark.circle.fill")}.buttonStyle(.plain)}
                    Text("\(items.count.formatted())장").foregroundStyle(subdued)
                }.padding(12).surface()
            }
            if review && groups.isEmpty || !review && items.isEmpty {
                Spacer()
                ContentUnavailableView(review ? "일치하는 묶음이 없어요":"검색 결과가 없어요",systemImage:review ? "checkmark.circle":"magnifyingglass")
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(alignment:.leading,spacing:20){
                        if review {
                            ForEach(groups){g in
                                VStack(alignment:.leading,spacing:10) {
                                    HStack {
                                        Tag(g.exact ? "파일 내용 동일":"비슷한 컷",g.exact ? "doc.on.doc":"rectangle.stack").font(.headline)
                                        Text("\(g.shots.count)장").foregroundStyle(subdued)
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
                                Text("보관 추천").font(.caption.weight(.bold)).padding(6).background(.black.opacity(0.72),in:RoundedRectangle(cornerRadius:6))
                            }
                        }.padding(8)
                    }
                    .overlay{if selected && group != nil {RoundedRectangle(cornerRadius:11).strokeBorder(ice,lineWidth:2)}}
            }.buttonStyle(.plain).help("크게 보기")
            Text(shot.input.name).lineLimit(1).truncationMode(.middle).font(.system(size:12,weight:.medium))
            if let group {
                Text(shot.pixels+"  ·  "+(shot.input.size>0 ? byteText(shot.input.size):"크기 미상")).font(.caption).foregroundStyle(subdued)
                Button{m.pick(shot,in:group)}label:{
                    Tag(selected ? "정리 후보":"보관",selected ? "checkmark.square.fill":"square").font(.system(size:12,weight:.semibold)).foregroundStyle(selected ? ice:subdued)
                }.buttonStyle(.plain).disabled(!selected && group.shots.filter{!m.marks.contains($0.id)}.count==1)
            } else {
                HStack(spacing:4){
                    Text(shot.sub.isEmpty ? shot.kind.name:shot.sub).foregroundStyle(shot.kind.color)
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
                Button("닫기"){dismiss()}.keyboardShortcut(.cancelAction)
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
                        Button("Finder에서 보기"){NSWorkspace.shared.activateFileViewerSelecting([url])}.buttonStyle(.link)
                    }
                    if loaded && image==nil {Text(shot.thumb.isEmpty ? "사진을 불러올 수 없어요. 원본이나 iCloud 연결을 확인하세요.":"축소판만 표시하고 있어요.").foregroundStyle(.yellow)}
                }
                Spacer()
                Picker("분류",selection:$category){ForEach(Kind.allCases){k in Text(k.name).tag(k)}}.fixedSize()
                Button("적용"){m.label(shot,as:category);dismiss()}.disabled(category==shot.kind)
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
        VStack(alignment:.leading,spacing:17){
            Text("Orbit 사용 방법").font(.title.bold())
            piece("1  사진 가져오기","사진 앱에서 앨범과 기간을 고르거나 Finder의 폴더를 선택하세요. 하위 폴더의 정지 사진도 포함됩니다. 연결하면 현재 체험 또는 분석 결과가 바뀝니다.")
            piece("2  지구본과 행성","지구본은 사진 일부를 반복 배치한 모자이크입니다. 실제 촬영 위치와는 달라요. 행성을 누르면 해당 분류가 열립니다. 사진을 크게 열어 분류를 바꿀 수 있어요.")
            piece("3  삭제 추천은 검토용","동일한 정지 이미지와 비슷한 컷은 보관 추천과 나란히 표시합니다. 화질이 낮거나 90일이 지난 캡처는 별도 검토합니다. Live Photo의 동영상은 비교하지 않아요. 앱에서 원본을 지우지 않습니다.")
            piece("4  결과 저장","앨범에 추가하거나 폴더에 복사해도 저장 공간이 비워지지는 않아요. 직접 바꾼 분류와 후보 선택은 종료 전에 저장하세요.")
            CacheSettings()
            HStack{Text("Orbit 1.3   ·   지도 데이터 Natural Earth").font(.caption).foregroundStyle(subdued);Spacer();Button("확인"){dismiss()}.keyboardShortcut(.defaultAction)}
        }.padding(30).frame(width:510).background(pane)
    }
    func piece(_ title:String,_ txt:String)->some View {
        VStack(alignment:.leading,spacing:6){Text(title).font(.headline).foregroundStyle(ice);Text(txt).lineSpacing(3).fixedSize(horizontal:false,vertical:true)}
    }
}
struct SourcePicker:View {
    @EnvironmentObject var m:Store
    var body:some View{
        VStack(alignment:.leading,spacing:20) {
            Text("사진 앱에서 가져오기").font(.title2.bold())
            Picker("앨범",selection:$m.sourceID){
                Text("전체 보관함").tag("")
                ForEach(m.albums,id:\.localIdentifier){a in Text(a.localizedTitle ?? "이름 없는 앨범").tag(a.localIdentifier)}
            }
            Picker("기간",selection:$m.span){
                ForEach(Span.allCases,id:\.self){p in Text(p.rawValue).tag(p)}
            }.pickerStyle(.segmented)
            Picker("분석 방식",selection:$m.exactOnly){
                Text("전체 분석").tag(false)
                Text("동일 사진만 빠르게").tag(true)
            }.pickerStyle(.segmented)
            if m.exactOnly {
                Text("축소판으로 후보를 좁히고 정지 이미지 데이터가 같은 사진만 표시합니다. 축소판이 다르면 중복을 놓칠 수 있어요. 유사 사진과 전체 분류는 생략합니다.").font(.callout).foregroundStyle(ice).fixedSize(horizontal:false,vertical:true)
            }
            Toggle("필요한 사진을 iCloud에서 다운로드",isOn:$m.cloud)
            CacheSettings()
            Text("끄면 이 Mac에서 읽을 수 없는 사진은 건너뜁니다. 사진 수가 많으면 시간이 걸릴 수 있어요. 사진을 분석하는 동안 앨범과 원본은 변경되지 않습니다.").font(.callout).foregroundStyle(subdued).lineSpacing(3).fixedSize(horizontal:false,vertical:true)
            HStack{Spacer();Button("취소"){m.dialog=nil}.keyboardShortcut(.cancelAction);Button(m.exactOnly ? "동일 사진 찾기":"분석 시작"){m.scan(duplicates:m.exactOnly)}.buttonStyle(Push(strong:true))}
        }.padding(28).frame(width:455).background(pane)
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
            Text(photos ? "사진 앱에 앨범 만들기":"분류한 사진 복사하기").font(.title2.bold())
            Picker("분류 방식",selection:$m.plan){ForEach(Plan.allCases,id:\.self){p in Text(p.rawValue).tag(p)}}.pickerStyle(.segmented).labelsHidden()
            Text(photos ? "새 Orbit 폴더에 앨범을 추가합니다. iCloud 사진을 쓰면 다른 기기에도 동기화될 수 있어요." : "대상 폴더에 새 복사본을 만듭니다. 원본은 그대로 두며 약 \(byteText(total))의 추가 용량이 필요합니다.").foregroundStyle(subdued).fixedSize(horizontal:false,vertical:true)
            if m.plan == .places {Text("같은 날짜에 첫 사진의 촬영지에서 20km 이내인 사진을 묶습니다. 앨범이나 폴더 이름에 대략적인 좌표가 포함됩니다.").foregroundStyle(ice).font(.callout).fixedSize(horizontal:false,vertical:true)}
            ScrollView {
                LazyVStack(alignment:.leading,spacing:9){
                    if batches.isEmpty{Text("체크한 정리 후보가 없습니다.")}
                    ForEach(Array(batches.enumerated()),id:\.offset){_,b in HStack{Text(b.name);Spacer();Text("\(b.items.count)장").foregroundStyle(subdued)}}
                }.padding(12)
            }.frame(height:177).surface()
            HStack {
                Text("\(batches.count.formatted())개 · \(count.formatted())장").font(.headline)
                Spacer();Button("취소"){m.dialog=nil}.keyboardShortcut(.cancelAction)
                Button(photos ? "앨범 생성":"대상 폴더 선택…"){m.write(batches)}.buttonStyle(Push(strong:true)).disabled(batches.isEmpty).opacity(batches.isEmpty ? 0.4:1)
            }
        }.padding(26).frame(width:505).background(pane)
    }
}
