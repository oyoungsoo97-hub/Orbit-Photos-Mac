import AVFoundation
@main struct TestMovie {
    static func main() async throws {
        let asset=AVURLAsset(url:URL(fileURLWithPath:CommandLine.arguments[1]))
        let track=try await asset.loadTracks(withMediaType:.video)[0]
        let t=try await asset.load(.duration).seconds
        let size=try await track.load(.naturalSize)
        let r=try AVAssetReader(asset:asset)
        let o=AVAssetReaderTrackOutput(track:track,outputSettings:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA])
        o.alwaysCopiesSampleData=false;r.add(o)
        guard r.startReading() else{exit(1)}
        var n=0
        while let sample=o.copyNextSampleBuffer() {
            if abs(CMSampleBufferGetPresentationTimeStamp(sample).seconds-Double(n)/30)>0.002 {exit(2)}
            n+=1
        }
        let sound=try await asset.loadTracks(withMediaType:.audio)
        print(n,t,size,sound.count)
        guard n==393 && sound.count==0 && r.status == .completed else{exit(3)}
    }
}
