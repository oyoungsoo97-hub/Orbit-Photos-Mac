import Foundation
import CryptoKit
import Photos
import SQLite3

// Keep the index local. No photo content, plaintext paths, OCR output or coordinates.
private struct SavedFeatures:Codable {
    let kind:Int,sub:String,why:String?,hash:UInt64
    let evidence:Evidence?
    let quality:Double,edges:Double,black:Double,white:Double,variation:Double
    let tones:Data
    let basename:String?
    init(_ s:Shot) {
        kind=s.kind.rawValue;sub=s.sub;why=nil;evidence=s.evidence;hash=s.dh
        quality=s.quality;edges=s.edges;black=s.black;white=s.white;variation=s.variation
        tones=Data(s.tones);basename=s.input.asset == nil ? nil:s.input.name
    }
    func install(_ s:Shot){
        s.kind=Kind(rawValue:kind) ?? .other;s.sub=sub;s.evidence=evidence ?? Evidence(legacy:why ?? "",sub:sub);s.dh=hash
        s.quality=quality;s.edges=edges;s.black=black;s.white=white;s.variation=variation
        s.tones=Array(tones);s.measured=true
        if let basename{s.input.name=basename}
    }
}
final class AnalysisCache {
    static var directory:URL {
        FileManager.default.urls(for:.cachesDirectory,in:.userDomainMask)[0].appendingPathComponent("studio.yoh.orbitphotos/Analysis",isDirectory:true)
    }
    static func clear() throws {
        let path=directory.appendingPathComponent("index3.sqlite").path
        for ext in ["","-wal","-shm","-journal"] where FileManager.default.fileExists(atPath:path+ext) {
            try FileManager.default.removeItem(atPath:path+ext)
        }
    }
    private static let version="3|\(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)|"
    static func key(_ source:Input)->Data? {
        guard let change=source.changed else{return nil}
        let origin:String
        if let asset=source.asset {origin="asset|"+asset.localIdentifier}
        else if let url=source.url {origin="file|"+url.path}
        else {return nil}
        let stamp=(source.screenshot ? "ocr2" : "")+"|\(change.timeIntervalSince1970.bitPattern)|\(source.size)|\(source.w)x\(source.h)|\(source.screenshot)"
        return Data(SHA256.hash(data:Data((version+origin+stamp).utf8)))
    }
    private var db,fetch,insert,hashUpdate:OpaquePointer?
    private let lock=NSLock()
    private var changes=0
    private var lastCommit=ProcessInfo.processInfo.systemUptime
    private var working=true
    var healthy:Bool {lock.lock();defer{lock.unlock()};return working}
    private let transient=unsafeBitCast(-1,to:sqlite3_destructor_type.self)
    init?(directory url:URL) {
        do {try FileManager.default.createDirectory(at:url,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])} catch {return nil}
        let path=url.appendingPathComponent("index3.sqlite").path
        guard sqlite3_open_v2(path,&db,SQLITE_OPEN_READWRITE|SQLITE_OPEN_CREATE|SQLITE_OPEN_FULLMUTEX,nil)==SQLITE_OK else{return nil}
        sqlite3_busy_timeout(db,1200)
        guard sqlite3_exec(db,"PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA cache_size=-12288; CREATE TABLE IF NOT EXISTS features (k BLOB PRIMARY KEY, summary BLOB NOT NULL, vec BLOB NOT NULL, digest BLOB, bytes INTEGER);",nil,nil,nil)==SQLITE_OK,
              sqlite3_prepare_v2(db,"SELECT summary,vec,digest,bytes FROM features WHERE k=?",-1,&fetch,nil)==SQLITE_OK,
              sqlite3_prepare_v2(db,"INSERT OR REPLACE INTO features(k,summary,vec,digest,bytes) VALUES(?,?,?,?,?)",-1,&insert,nil)==SQLITE_OK,
              sqlite3_prepare_v2(db,"UPDATE features SET digest=?,bytes=? WHERE k=?",-1,&hashUpdate,nil)==SQLITE_OK else{return nil}
    }
    deinit{
        flush()
        for p in [fetch,insert,hashUpdate] {sqlite3_finalize(p)}
        sqlite3_close(db)
    }
    private func blob(_ p:OpaquePointer?,_ idx:Int32,_ data:Data){
        _=data.withUnsafeBytes{sqlite3_bind_blob(p,idx,$0.baseAddress,Int32($0.count),transient)}
    }
    private func column(_ i:Int32)->Data {
        guard let ptr=sqlite3_column_blob(fetch,i) else {return Data()}
        return Data(bytes:ptr,count:Int(sqlite3_column_bytes(fetch,i)))
    }
    func restore(_ s:Shot)->Bool {
        guard let key=s.key else{return false}
        let meta:Data,vec:Data,hash:Data,bytes:Int64
        lock.lock()
        blob(fetch,1,key)
        guard working,sqlite3_step(fetch)==SQLITE_ROW else{sqlite3_reset(fetch);lock.unlock();return false}
        meta=column(0);vec=column(1);hash=column(2);bytes=sqlite3_column_int64(fetch,3)
        sqlite3_reset(fetch);lock.unlock()
        guard !vec.isEmpty,vec.count%4==0,vec.count<=65536,let info=try? PropertyListDecoder().decode(SavedFeatures.self,from:meta),info.tones.count==64 else{return false}
        info.install(s)
        s.fingerprint=[Float](unsafeUninitializedCapacity:vec.count/4){buf,count in
            _=vec.copyBytes(to:UnsafeMutableRawBufferPointer(buf))
            count=buf.count
        }
        if hash.count==32 {s.digest=hash;s.input.size=bytes}
        return true
    }
    private func begin()->Bool {
        if changes==0 && working {working=sqlite3_exec(db,"BEGIN IMMEDIATE",nil,nil,nil)==SQLITE_OK}
        return working
    }
    private func finish(_ statement:OpaquePointer?){
        let ok=sqlite3_step(statement)==SQLITE_DONE
        sqlite3_reset(statement)
        changes+=1
        if !ok {working=false}
        if !ok || changes>=128 || ProcessInfo.processInfo.systemUptime-lastCommit>1.5 {commit()}
    }
    private func commit(){
        if changes>0 {
            if sqlite3_exec(db,"COMMIT",nil,nil,nil) != SQLITE_OK {working=false;sqlite3_exec(db,"ROLLBACK",nil,nil,nil)}
            lastCommit=ProcessInfo.processInfo.systemUptime;changes=0
        }
    }
    func flush(){lock.lock();commit();lock.unlock()}
    func save(_ s:Shot) {
        guard let k=s.key,!s.fingerprint.isEmpty,let data=try? PropertyListEncoder().encode(SavedFeatures(s)) else{return}
        lock.lock();defer{lock.unlock()}
        guard begin() else{return}
        blob(insert,1,k);blob(insert,2,data)
        _=s.fingerprint.withUnsafeBytes{sqlite3_bind_blob(insert,3,$0.baseAddress,Int32($0.count),transient)}
        if let digest=s.digest {
            blob(insert,4,digest);sqlite3_bind_int64(insert,5,s.input.size)
        }else{sqlite3_bind_null(insert,4);sqlite3_bind_null(insert,5)}
        finish(insert)
    }
    func saveDigest(_ s:Shot){
        guard let k=s.key,let digest=s.digest else{return}
        lock.lock();defer{lock.unlock()}
        guard begin() else{return}
        blob(hashUpdate,1,digest);sqlite3_bind_int64(hashUpdate,2,s.input.size);blob(hashUpdate,3,k)
        finish(hashUpdate)
    }
}
