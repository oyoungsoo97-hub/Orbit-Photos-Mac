import Foundation
import CoreGraphics

// One fixed set of workers. Only the next index and compact result slots are shared.
final class WorkList<Element> {
    private let lock=NSLock()
    private var next=0
    private var out:[Element?]
    init(_ count:Int){out=Array(repeating:nil,count:count)}
    func run(_ lanes:Int,stop:Stopper,work:(Int,Int)->Element?) -> [Element] {
        let count=out.count
        DispatchQueue.concurrentPerform(iterations:min(lanes,count)){lane in
            while stop.proceed() {
                self.lock.lock()
                let i=self.next
                self.next+=1
                self.lock.unlock()
                if i>=count {break}
                let value=autoreleasepool{work(lane,i)}
                self.lock.lock();self.out[i]=value;self.lock.unlock()
            }
        }
        return out.compactMap{$0}
    }
}
final class ScanProgress {
    let stop:Stopper,report:(Phase)->Void
    private let lock=NSLock()
    private var state:Phase
    private var workers=[Int:String]()
    private var analyzing=Set<Int>()
    private var stageStart=0.0,lastReport=0.0,lastSample = -10.0
    private var sampleID:UUID?
    private var sampleImage:CGImage?
    private var lastRateTime=0.0,lastRateN=0
    var failures=0
    init(_ label:String,cache:Bool,stop:Stopper,report:@escaping (Phase)->Void){
        self.stop=stop;self.report=report
        state=Phase(title:"사진 목록 준비",cacheEnabled:cache,source:label)
    }
    var snapshot:Phase {lock.lock();defer{lock.unlock()};return state}
    func setExactScope(_ n:Int) {
        lock.lock();state.exactScope=n;lock.unlock()
    }
    func checked(_ s:Shot,photo:CGImage?,sampled:Bool,failed:Bool,detail:String){
        lock.lock();defer{lock.unlock()}
        state.n+=1
        if failed {state.skipped+=1}
        if sampled,sampleID==s.id {
            let sample=Sample(s,photo:photo,action:state.step==1 ? "후보 선별":"파일 내용 확인",explain:detail,detail:"같은 정지 이미지 데이터가 확인된 사진만 결과에 표시합니다.",ready:false)
            state.live=sample;state.recent.insert(sample,at:0)
            if state.recent.count>6 {state.recent.removeLast()}
            sampleID=nil;sampleImage=nil
        }
        emit(force:sampled)
    }
    func start(_ step:Int,_ title:String,_ total:Int,lanes:Int=1){
        lock.lock();defer{lock.unlock()}
        state.step=step;state.title=title;state.n=0;state.total=total;state.rate=0;state.workers=lanes
        stageStart=stop.clock;lastRateTime=stageStart;lastRateN=0
        workers=[:];analyzing=[];state.live=nil;sampleID=nil;sampleImage=nil;lastSample = -10
        emit(force:true)
    }
    func list(_ n:Int,_ total:Int=0){
        lock.lock();defer{lock.unlock()}
        state.n=n;state.total=total;emit()
    }
    func foreground(_ lane:Int,_ name:String) {
        lock.lock();defer{lock.unlock()}
        workers[lane]=name;emit()
    }
    func processing(_ index:Int,_ budget:Int){
        lock.lock();defer{lock.unlock()}
        state.workers=budget
        analyzing.insert(index)
        emit()
    }
    func claim(_ shot:Shot)->Bool {
        lock.lock();defer{lock.unlock()}
        let now=stop.clock
        if sampleID==nil && now-lastSample>=0.68 {
            sampleID=shot.id;lastSample=now;return true
        }
        return false
    }
    func inspecting(_ shot:Shot,_ im:CGImage?,_ action:String,_ note:String){
        lock.lock();defer{lock.unlock()}
        guard sampleID==shot.id else{return}
        sampleImage=im
        state.live=Sample(shot,photo:im,action:action,explain:note,detail:"",ready:false)
        emit(force:true)
    }
    func finishSample(_ shot:Shot,_ action:String,_ note:String,_ detail:String){
        let s=Sample(shot,photo:sampleImage,action:action,explain:note,detail:detail)
        state.live=s
        state.recent.insert(s,at:0)
        if state.recent.count>6 {state.recent.removeLast()}
        sampleID=nil;sampleImage=nil
    }
    func classified(_ lane:Int,_ s:Shot?,reused:Bool=false,shared:Bool=false,failed:Bool=false) {
        lock.lock();defer{lock.unlock()}
        workers.removeValue(forKey:lane);state.n+=1
        analyzing.remove(lane)
        if let shot=s {
            if reused {state.reused+=1}
            if shared {state.shared+=1}
            if failed {failures+=1}
            state.counts[shot.kind,default:0]+=1
            if sampleID==shot.id {
                let info=shot.insight.isEmpty ? "뚜렷한 분류 단서가 없어 기타로 분류했어요.":shot.insight
                let headline=failed ? "일부 인식 실패":(reused ? "이전 분석 재사용":(shared ? "같은 입력의 분석 결과 공유":"방금 분석 완료"))
                finishSample(shot,headline,failed ? "인식하지 못한 항목은 다음 분석 때 다시 시도합니다.":info,shot.protection ?? shot.qualityHints.first ?? shot.captureHint ?? shot.details)
                emit(force:true);return
            }
        } else {state.skipped+=1}
        emit()
    }
    func compared(_ n:Int,matched:Int,shot:Shot?,similar:Bool){
        lock.lock();defer{lock.unlock()}
        state.n=n;state.matched=matched
        if let shot,sampleID==shot.id {
            sampleImage=shot.preview
            finishSample(shot,"유사도 비교",similar ? "이미 묶인 사진과 구도와 특징이 비슷해요.":"비슷한 장면 후보와 밝기 분포 및 이미지 특징을 비교했어요.",shot.details)
        }
        emit()
    }
    func hashed(_ lane:Int,_ shot:Shot){
        lock.lock();defer{lock.unlock()}
        workers.removeValue(forKey:lane);state.n+=1
        if sampleID==shot.id {
            let text=shot.digest == nil ? "원본을 읽을 수 없어 동일 파일로 확정하지 않아요." : "정지 이미지의 파일 내용을 대조해 동일 사진과 비슷한 컷을 구분합니다."
            finishSample(shot,"원본 대조",text,shot.input.size>0 ? byteText(shot.input.size):"크기 미상")
            emit(force:true);return
        }
        emit()
    }
    private func emit(force:Bool=false){
        let t=stop.clock
        guard force || state.n==state.total && state.total>0 || t-lastReport>=0.24 else{return}
        lastReport=t
        if t-lastRateTime>=0.75 && state.n>lastRateN {
            let r=Double(state.n-lastRateN)/(t-lastRateTime)
            state.rate=state.rate == 0 ? r:0.65*state.rate+0.35*r
            lastRateN=state.n;lastRateTime=t
        }
        state.processing=analyzing.count
        state.active=(analyzing.sorted()+workers.keys.filter{!analyzing.contains($0)}.sorted()).compactMap{workers[$0]}
        report(state)
    }
}
