import SwiftUI
struct AdviceScreen:View {
    @EnvironmentObject var m:Store
    @State var filter:Reason?
    var body:some View {
        let all=m.library.proposals
        let examples=all.filter{filter==nil || $0.reason==filter}
        VStack(alignment:.leading,spacing:15) {
            VStack(alignment:.leading,spacing:8){
                HStack{
                    Tag("정리 후보 \(m.marks.count.formatted())장  ·  \(m.summary)","checkmark.circle.fill").font(.headline).foregroundStyle(ice)
                    Spacer()
                    Button("추천 복원"){m.marks=m.library.suggested}
                    Button("모두 해제"){m.marks=[]}.disabled(m.marks.isEmpty)
                }
                Text("추천 이유를 읽고 후보를 골라 보세요. 사진은 삭제되지 않습니다.").font(.system(size:14,weight:.semibold))
                Text("화질과 캡처 날짜는 참고 정보입니다. 크기 미상은 용량에서 제외해요.").foregroundStyle(subdued).font(.system(size:12))
            }.padding(16).surface()
            Picker("추천 이유",selection:$filter) {
                Text("전체 \(all.count)").tag(nil as Reason?)
                ForEach(Reason.allCases,id:\.self){r in
                    let n=all.filter{$0.reason==r}.count
                    if n>0 || r==filter { Text(r.rawValue+" \(n)").tag(r as Reason?) }
                }
            }.pickerStyle(.segmented).labelsHidden()
            if examples.isEmpty {
                Spacer()
                ContentUnavailableView("확인할 사진이 없어요",systemImage:"checkmark.seal",description:Text("현재 범위에서 해당 조건에 맞는 사진을 찾지 못했어요."))
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing:13) {
                        ForEach(examples) {item in AdviceRow(item:item)}
                    }.padding(.bottom,15)
                }.id(filter)
            }
        }.padding(.horizontal,26).padding(.bottom,12)
    }
}
struct AdviceRow:View {
    @EnvironmentObject var m:Store
    let item:Advice
    var body:some View {
        let shot=item.shot
        let selected=m.marks.contains(shot.id)
        let isLocked=item.group.map{ g in g.shots.allSatisfy{$0.id==shot.id || m.marks.contains($0.id)}} ?? false
        let color:Color = item.reason == .protect ? .mint:(item.reason == .equal ? .orange:ice)
        HStack(alignment:.top,spacing:13){
            if let other=item.compare {
                AdviceImage(shot:other,title:m.marks.contains(other.id) ? "비교 사진 · 후보":"보관 추천",accent:.mint)
            }
            AdviceImage(shot:shot,title:selected ? "정리 후보":"검토 사진",accent:selected ? ice:subdued)
            VStack(alignment:.leading,spacing:7){
                Text(item.title).font(.system(size:14,weight:.bold)).foregroundStyle(color)
                ForEach(Array(item.notes.enumerated()),id:\.offset){_,line in
                    Text(line).font(.system(size:12)).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
                }
                if shot.measured {Text(shot.details).foregroundStyle(subdued).font(.caption).fixedSize(horizontal:false,vertical:true)}
                Spacer(minLength:2)
                if isLocked && !selected {
                    Text("묶음에서 한 장은 남겨요. ‘중복 및 유사 사진’에서 보관할 컷을 바꿀 수 있어요.").foregroundStyle(.mint).font(.caption).fixedSize(horizontal:false,vertical:true)
                } else {
                    Button{
                        if let g=item.group {m.pick(shot,in:g)}
                        else if selected {m.marks.remove(shot.id)} else {m.marks.insert(shot.id)}
                    }label:{
                        Tag(selected ? "후보에서 빼기":"정리 후보에 추가",selected ? "minus.circle":"plus.circle").font(.system(size:12,weight:.semibold)).foregroundStyle(selected ? .white:ice).padding(.horizontal,11).frame(height:29).surface(8)
                    }.buttonStyle(.plain)
                }
            }.padding(.leading,4).frame(maxWidth:.infinity,alignment:.leading)
        }.padding(15).surface()
    }
}
struct AdviceImage:View {
    @EnvironmentObject var m:Store
    let shot:Shot,title:String,accent:Color
    var body:some View {
        VStack(alignment:.leading,spacing:4){
            Button{m.preview=shot}label:{
                Color.black.opacity(0.35).frame(width:145,height:112)
                    .overlay{if let p=shot.preview{Image(decorative:p,scale:1).resizable().scaledToFit()}}
                    .clipShape(RoundedRectangle(cornerRadius:9))
            }.buttonStyle(.plain).help("크게 보기")
            Text(title).font(.caption.bold()).foregroundStyle(accent)
            Text(shot.input.name).lineLimit(1).truncationMode(.middle).font(.caption)
            Text(shot.dateName+(shot.input.size>0 ? " · "+byteText(shot.input.size):"")).lineLimit(1).foregroundStyle(subdued).font(.system(size:10.5))
        }.frame(width:145,alignment:.leading)
    }
}
