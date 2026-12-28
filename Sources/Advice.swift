import Foundation
import CoreGraphics
import Photos
import UniformTypeIdentifiers

enum Reason:String,CaseIterable {
    case equal="동일 사진", similar="비슷한 컷", light="화질 점검", capture="오래된 캡처", protect="보관 주의"
}
struct Advice:Identifiable {
    let shot:Shot
    var id:UUID {shot.id}
    var compare:Shot?
    var group:Match?
    let reason:Reason
    let notes:[String]
    var autoMark:Bool { reason == .equal || reason == .similar }
    var title:String {
        switch reason {
        case .equal:return "삭제 추천 · 같은 이미지"
        case .similar:return "비교 후 결정 · 유사 사진"
        case .light:return "화질 확인 · 원본 점검"
        case .capture:return "용도 확인 · 오래된 캡처"
        case .protect:return "보관 주의 · 자동 추천 제외"
        }
    }
}
extension Shot {
    var protection:String? {
        if incomplete {return "분석이 완전하지 않아 자동 후보에서 제외했어요. 다시 분석해 주세요."}
        if input.favorite {return "즐겨찾기로 표시한 사진입니다."}
        if let a=input.asset {
            if a.mediaSubtypes.contains(.photoLive) {return "Live Photo는 정지 사진이 같아도 동영상 부분이 다를 수 있어요."}
            if a.hasAdjustments {return "편집된 사진입니다. 원본과 보정 내역이 다를 수 있어요."}
            if a.representsBurst || a.burstIdentifier != nil {return "연속 촬영 묶음의 다른 순간을 함께 확인하세요."}
        }
        let ext=(input.name as NSString).pathExtension.lowercased()
        if UTType(filenameExtension:ext)?.conforms(to:.rawImage)==true {return "RAW 원본은 후보정에 쓸 수 있어요."}
        if kind == .paper {return "서류나 문서일 수 있어요. 내용을 먼저 확인하세요."}
        if input.screenshot && ["영수증·결제","예약·티켓","업무","대화"].contains(sub) {return "\(sub) 정보가 있을 수 있어요. 여전히 필요한 기록인지 확인하세요."}
        return nil
    }
    func measureDetails(_ image:CGImage){
        let size=192
        var px=[UInt8](repeating:0,count:size*size)
        let success=px.withUnsafeMutableBytes {p ->Bool in
            guard let c=CGContext(data:p.baseAddress,width:size,height:size,bitsPerComponent:8,bytesPerRow:size,space:CGColorSpaceCreateDeviceGray(),bitmapInfo:0) else{return false}
            c.interpolationQuality = .high
            c.draw(image,in:CGRect(x:0,y:0,width:size,height:size))
            return true
        }
        guard success else{return}
        var total=0,squares=0,dark=0,bright=0,strength=0
        for v in px {
            let b=Int(v)
            total+=b;squares+=b*b
            if b<19 {dark+=1}
            if b>239 {bright+=1}
        }
        for y in 1..<(size-1) {
            for x in 1..<(size-1){
                let i=y*size+x
                let h=2*Int(px[i])-Int(px[i-1])-Int(px[i+1])
                let v=2*Int(px[i])-Int(px[i-size])-Int(px[i+size])
                strength+=min(120,abs(h+v))
            }
        }
        let n=Double(px.count)
        let mean=Double(total)/n
        variation=sqrt(max(0,Double(squares)/n-mean*mean))
        black=Double(dark)/n;white=Double(bright)/n
        edges=Double(strength)/Double((size-2)*(size-2))
        measured=true
    }
    var qualityHints:[String] {
        guard measured, !input.screenshot,kind != .paper else{return []}
        var notes=[String]()
        if black>=0.88 {notes.append("화면의 \(Int(black*100))%가 검정에 가까워요. 야경이나 실루엣을 의도했다면 보관하세요.")}
        if white>=0.92 {notes.append("화면의 \(Int(white*100))%가 흰색에 가까워요. 흰 배경이거나 밝게 촬영한 장면일 수 있어요.")}
        if notes.isEmpty && variation<5 {notes.append("밝기 차이가 거의 없어요. 단색 이미지나 렌즈가 가려진 장면인지 확인하세요.")}
        if notes.isEmpty && edges<2.6 && variation>=5 {notes.append("뚜렷한 윤곽이 적어 초점이 흐릴 수 있어요. 하늘이나 의도한 배경 흐림도 포함될 수 있습니다.")}
        if min(input.w,input.h)>0 && max(input.w,input.h)<480 {notes.append("긴 변이 \(max(input.w,input.h))픽셀이라 크게 보면 선명하지 않을 수 있어요.")}
        return notes
    }
    var age:Int? {input.date.map{max(0,Calendar.current.dateComponents([.day],from:$0,to:Date()).day ?? 0)}}
    var captureHint:String?{
        guard input.screenshot,let days=age,days>=90 else{return nil}
        return "\(days)일 전 캡처입니다. \(sub.isEmpty ? "저장한 내용":sub)이 지금도 필요한지 확인하세요. 나이만으로는 후보에 넣지 않아요."
    }
    var resolution:Int {input.w*input.h}
    var details:String {
        if !measured {return "체험 사진은 분석 흐름을 보여주는 예시입니다."}
        let level=edges<2.6 ? "적음":(edges<12 ? "보통":"많음")
        return "윤곽 \(level)  ·  매우 어두운 영역 \(Int(black*100))%  ·  매우 밝은 영역 \(Int(white*100))%"
    }
}
extension Library {
    mutating func assess(){
        var seen=Set<UUID>()
        var alerts=[Advice]()
        for group in groups {
            guard let keeper=group.shots.first else{continue}
            for s in group.shots {seen.insert(s.id)}
            for s in group.shots.dropFirst() {
                let why=s.protection ?? (keeper.incomplete ? "비교 기준 사진을 완전히 분석하지 못해 자동 후보에서 제외했어요.":nil)
                var notes=[String]()
                if let why {notes.append(why)}
                if group.exact {
                    notes.append("같은 정지 이미지 데이터가 \(group.shots.count)장 있어요. 앨범 소속이나 메모는 다를 수 있습니다.")
                } else {
                    notes.append("구도와 피사체가 유사합니다. 표정이나 움직임이 다를 수 있으니 두 장을 크게 비교하세요.")
                }
                if keeper.input.favorite {notes.append("즐겨찾기를 보관 기준으로 삼았어요.")}
                else if keeper.resolution>s.resolution {notes.append("보관 추천 사진의 해상도가 더 높아요. \(keeper.pixels)과 \(s.pixels)입니다.")}
                else if keeper.measured && keeper.edges>s.edges*1.14 && keeper.quality>s.quality {
                    notes.append("보관 추천 사진에서 윤곽이 더 선명하게 잡혀요.")
                } else if !group.exact {notes.append("해상도와 윤곽 차이가 작아 직접 선택하는 편이 좋아요.")}
                notes+=s.qualityHints
                alerts.append(Advice(shot:s,compare:keeper,group:group,reason:why != nil ? .protect : (group.exact ? .equal:.similar),notes:notes))
            }
        }
        for s in items where !seen.contains(s.id) {
            var notes=s.qualityHints
            let capture=s.captureHint
            if let capture {notes.append(capture)}
            if notes.isEmpty {continue}
            let protect=s.protection
            if let protect {notes.insert(protect,at:0)}
            alerts.append(Advice(shot:s,reason:protect != nil ? .protect : (capture != nil ? .capture:.light),notes:notes))
        }
        proposals=alerts.sorted {a,b in
            if a.reason==b.reason {return a.shot.input.size>b.shot.input.size}
            return Reason.allCases.firstIndex(of:a.reason)! < Reason.allCases.firstIndex(of:b.reason)!
        }
    }
}
