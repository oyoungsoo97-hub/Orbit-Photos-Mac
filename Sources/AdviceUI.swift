import SwiftUI
struct AdviceScreen:View {
    @EnvironmentObject var m:Store
    @State var filter:Reason?
    private func chip(_ reason:Reason?, _ label:String) -> some View {
        let active = filter == reason
        return Button { filter = reason } label: {
            Text(label).font(.system(size:12,weight:.medium))
                .foregroundStyle(active ? ice : subdued).padding(.horizontal,10)
                .frame(height:29).surface(9, active ? ice.opacity(0.14) : Color.white.opacity(0.045))
        }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
    }
    var body:some View {
        let all=m.library.proposals
        let examples=all.filter{filter==nil || $0.reason==filter}
        VStack(alignment:.leading,spacing:15) {
            VStack(alignment:.leading,spacing:8){
                HStack{
                    Tag(L.selected(m.marks.count.formatted(), m.summary),"checkmark.circle.fill").font(.headline).foregroundStyle(ice)
                    Spacer()
                    Button(L.restore){m.marks=m.library.suggested}
                    Button(L.clearAll){m.marks=[]}.disabled(m.marks.isEmpty)
                }
                Text(L.choosePicks).font(.system(size:14,weight:.semibold))
                Text(L.hints).foregroundStyle(subdued).font(.system(size:12))
            }.padding(16).surface()
            ScrollView(.horizontal) {
                HStack(spacing:6) {
                    chip(nil, L.allReasons(all.count))
                    ForEach(Reason.allCases,id:\.self) { r in
                        let n=all.filter{$0.reason == r}.count
                        if n>0 || r==filter { chip(r, r.name+" \(n)") }
                    }
                }
            }.scrollIndicators(.automatic).accessibilityLabel(L.reason)
            if examples.isEmpty {
                Spacer()
                ContentUnavailableView(L.nothing,systemImage:"checkmark.seal",description:Text(L.noChoices))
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
                AdviceImage(shot:other,title:m.marks.contains(other.id) ? L.comparison:L.keepHint,accent:.mint)
            }
            AdviceImage(shot:shot,title:selected ? L.pick:L.inspect,accent:selected ? ice:subdued)
            VStack(alignment:.leading,spacing:7){
                Text(item.title).font(.system(size:14,weight:.bold)).foregroundStyle(color)
                ForEach(Array(item.notes.enumerated()),id:\.offset){_,line in
                    Text(line).font(.system(size:12)).lineSpacing(2).fixedSize(horizontal:false,vertical:true)
                }
                if shot.measured {Text(shot.details).foregroundStyle(subdued).font(.caption).fixedSize(horizontal:false,vertical:true)}
                Spacer(minLength:2)
                if isLocked && !selected {
                    Text(L.lastOne).foregroundStyle(.mint).font(.caption).fixedSize(horizontal:false,vertical:true)
                } else {
                    Button{
                        if let g=item.group {m.pick(shot,in:g)}
                        else if selected {m.marks.remove(shot.id)} else {m.marks.insert(shot.id)}
                    }label:{
                        Tag(selected ? L.remove:L.add,selected ? "minus.circle":"plus.circle").font(.system(size:12,weight:.semibold)).foregroundStyle(selected ? .white:ice).padding(.horizontal,11).frame(height:29).surface(8)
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
                    .overlay{LoadedPhoto(shot:shot,crop:false)}
                    .clipShape(RoundedRectangle(cornerRadius:9))
            }.buttonStyle(.plain).help(L.enlarge)
            Text(title).font(.caption.bold()).foregroundStyle(accent)
            Text(shot.input.name).lineLimit(1).truncationMode(.middle).font(.caption)
            Text(shot.dateName+(shot.input.size>0 ? " · "+byteText(shot.input.size):"")).lineLimit(1).foregroundStyle(subdued).font(.system(size:10.5))
        }.frame(width:145,alignment:.leading)
    }
}
