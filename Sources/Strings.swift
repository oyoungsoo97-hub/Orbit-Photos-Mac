// English, German, Korean. Compute the selected string when the view or worker needs it.
enum L {

    // Navigation
    static var help: String { tr("How to use Orbit", "Orbit-Hilfe", "사용 방법") }
    static var library: String { tr("Library", "Mediathek", "보관함") }
    static var space: String { tr("Photo Universe", "Fotouniversum", "사진 우주") }
    static var allPhotos: String { tr("All Photos", "Alle Fotos", "모든 사진") }
    static var byDay: String { tr("By Date", "Nach Datum", "날짜별 보기") }
    static var advice: String { tr("Cleanup Review", "Aufräumtipps", "삭제 추천") }
    static var groups: String { tr("Duplicates & Similar", "Ähnliche & Duplikate", "중복 및 유사 사진") }
    static var categories: String { tr("Categories", "Kategorien", "카테고리") }
    static var showPlanets: String { tr("Show planets", "Planeten anzeigen", "행성으로 보기") }
    static var demoActive: String { tr("Sample photos", "Beispielfotos", "체험용 사진으로 보는 중") }
    static var start: String {
        tr("Choose Photos or a folder to explore your own pictures.",
           "Wähle „Fotos“ oder einen Ordner für deine Bilder.",
           "사진 앱이나 폴더를 선택해\n내 사진으로 시작하세요.")
    }
    static func checked(_ a: String, _ b: String) -> String { tr("\(a) checked · \(b) matched", "\(a) geprüft · \(b) Treffer", "검사 \(a)장 · 일치 \(b)장") }
    static func runtime(_ a: String, _ b: String) -> String { tr("\(a) · \(b) reused", "\(a) · \(b) aus Cache", "분석 \(a) · 재사용 \(b)장") }
    static func shared(_ a: String) -> String { tr("\(a) repeat scans saved", "\(a) Analysen gespart", "반복 인식 생략 \(a)장") }
    static var copySorted: String { tr("Copy Photos", "Fotos kopieren", "분류한 사진 복사") }
    static var makeAlbums: String { tr("Create Albums", "Alben erstellen", "앨범 만들기") }
    static var backDemo: String { tr("Back to sample photos", "Zu den Beispielfotos", "체험용 사진으로 돌아가기") }
    static var local: String { tr("Analyzed on this Mac", "Analyse auf diesem Mac", "이 Mac에서 분석") }
    static var exactOnly: String { tr("Exact only", "Nur identische", "동일 사진만") }
    static var demo: String { tr("Demo", "Demo", "체험 모드") }
    static var choose: String { tr("Choose Folder", "Ordner wählen", "폴더 선택") }
    static var connect: String { tr("Connect Photos", "Fotos verbinden", "사진 앱 연결") }
    static func storyGlobe(_ a: String) -> String { tr("Your globe of \(a) photos", "Dein Globus aus \(a) Fotos", "사진 \(a)장이 모여 만든 지구") }
    static func storyGroups(_ a: String) -> String { tr("Duplicate and similar groups · \(a)", "Gruppen mit ähnlichen oder identischen Fotos · \(a)", "중복·유사 사진 \(a)묶음") }
    static func storyPicks(_ a: String) -> String { tr("Selected for review · \(a)", "Zur Prüfung markiert · \(a)", "정리 후보 \(a)장") }
    static func storyCategories(_ a: Int) -> String { tr("Categories · \(a)", "Kategorien · \(a)", "카테고리 \(a)개") }
    static var selectedSize: String { tr("Size of selection", "Größe der Auswahl", "정리 후보 용량") }
    static var gpuError: String { tr("3D view unavailable", "3D-Ansicht nicht verfügbar", "3D 보기를 시작할 수 없어요") }
    static var seeList: String { tr("Show photo list", "Fotoliste anzeigen", "사진 목록 보기") }
    static var gestures: String { tr("Drag to rotate  ·  Scroll to zoom", "Ziehen zum Drehen  ·  Scrollen zum Zoomen", "드래그로 회전  ·  스크롤로 확대") }
    static var stop: String { tr("Stop", "Stoppen", "중단") }
    static var finishing: String { tr("Finishing the current photos", "Aktuelle Fotos werden fertig verarbeitet", "진행 중인 사진을 마무리하고 있어요") }
    static var totalPhotos: String { tr("Total photos", "Fotos insgesamt", "전체 사진") }
    static func countPhotos(_ a: String) -> String { tr("\(a)", "\(a)", "\(a)장") }
    static var duplicateGroups: String { tr("Similar & duplicate groups", "Ähnliche & Duplikate", "중복·유사 사진") }
    static func countGroups(_ a: String) -> String { tr("\(a)", "\(a)", "\(a)묶음") }
    static var sizeHint: String {
        tr("Total size of the selected files with known sizes. Actual storage savings may differ.",
           "Gesamtgröße der Auswahl ohne Dateien unbekannter Größe. Die tatsächliche Platzersparnis kann abweichen.",
           "선택한 후보의 크기 합계입니다. 크기 미상은 제외하며 실제 확보되는 저장 공간과 다를 수 있어요.")
    }
    static var planets: String { tr("Planets", "Planeten", "행성") }
    static var globe: String { tr("Globe", "Globus", "지구본") }
    static var endReplay: String { tr("End Replay", "Wiedergabe beenden", "재생 종료") }
    static var playResults: String { tr("Play Results", "Ergebnis abspielen", "결과 재생") }
    static var tour: String {
        tr("Play the animation from scattered photos to category planets",
           "Animation vom Fotoschwarm bis zu den Kategorieplaneten abspielen",
           "사진 모으기부터 카테고리별 행성까지 연속 재생")
    }
    static var replay: String { tr("Replay the globe animation", "Globusanimation wiederholen", "사진 모으기 다시 재생") }
    static var pauseGlobe: String { tr("Pause rotation", "Drehung anhalten", "회전 멈추기") }
    static var rotate: String { tr("Start rotation", "Drehung starten", "회전 시작") }
    static var ok: String { tr("OK", "OK", "확인") }
    static var openFolder: String { tr("Choose Photo Folder…", "Fotoordner wählen …", "사진 폴더 선택…") }
    static var openLibrary: String { tr("Connect Photos…", "Fotos verbinden …", "사진 앱 연결…") }
    static var guide: String { tr("Orbit Guide", "Orbit-Anleitung", "Orbit 사용 방법") }

    // Categories and sample names
    static var nature: String { tr("Nature", "Natur", "자연과 풍경") }
    static var city: String { tr("Travel & Cities", "Reisen & Städte", "여행과 도시") }
    static var people: String { tr("People", "Personen", "인물") }
    static var food: String { tr("Food & Cafés", "Essen & Cafés", "음식과 카페") }
    static var pets: String { tr("Animals", "Tiere", "동물") }
    static var screenshots: String { tr("Screenshots", "Screenshots", "스크린샷") }
    static var documents: String { tr("Documents", "Dokumente", "문서") }
    static var other: String { tr("Other", "Sonstiges", "기타") }
    static var lastMonth: String { tr("Last 30 days", "Letzte 30 Tage", "최근 30일") }
    static var thisYear: String { tr("This year", "Dieses Jahr", "올해") }
    static var allDates: String { tr("All dates", "Gesamter Zeitraum", "전체 기간") }
    static var undated: String { tr("No date", "Ohne Datum", "날짜 없음") }
    static var samples: String { tr("Sample photos", "Beispielfotos", "체험용 사진") }
    static var jeju: String { tr("Jeju Coast", "Küste von Jeju", "제주 해안") }
    static var fuji: String { tr("Mount Fuji", "Berg Fuji", "후지산") }
    static var seoulSunset: String { tr("Seoul at Sunset", "Abendrot in Seoul", "서울의 노을") }
    static var summer: String { tr("Summer Sky", "Sommerhimmel", "여름 하늘") }
    static var spring: String { tr("Spring Day", "Frühlingstag", "봄날") }
    static var sea: String { tr("By the Sea", "Am Meer", "우리의 바다") }
    static var camera: String { tr("Film Camera", "Analogkamera", "필름 카메라") }
    static var flowers: String { tr("Wildflowers", "Blumenwiese", "꽃밭") }
    static var cake: String { tr("Strawberry Cake", "Erdbeerkuchen", "딸기 케이크") }
    static var rice: String { tr("Bibimbap", "Bibimbap", "비빔밥") }
    static var morning: String { tr("Morning Café", "Morgens im Café", "아침 카페") }
    static var citrus: String { tr("Tangerine Tree", "Mandarinenbaum", "귤나무") }
    static var walk: String { tr("Afternoon Walk", "Spaziergang", "산책") }
    static var nap: String { tr("Nap", "Mittagsschlaf", "낮잠") }
    static var trail: String { tr("Forest Trail", "Waldweg", "숲길") }
    static var seoul: String { tr("Seoul at Night", "Seoul bei Nacht", "서울의 밤") }
    static var checkingSize: String { tr("Checking size", "Größe wird ermittelt", "크기 확인 중") }

    // Export and permissions
    static var byKind: String { tr("Category", "Kategorie", "카테고리별") }
    static var date: String { tr("Date", "Datum", "날짜별") }
    static var datePlace: String { tr("Date & Place", "Datum & Ort", "날짜와 장소별") }
    static var picksOnly: String { tr("Selection", "Auswahl", "정리 후보만") }
    static var noLocation: String { tr("No location", "Ohne Ort", "위치 없음") }
    static var pick: String { tr("For review", "Markiert", "정리 후보") }
    static var prefix: String { tr("Orbit Sorted ", "Orbit Sortiert ", "Orbit 정리 ") }
    static var changed: String { tr("The original has changed.", "Das Original wurde geändert.", "원본이 변경되었습니다.") }
    static func copyStopped(_ a: Int, _ b: String, _ c: String) -> String {
        tr("Copying stopped after \(a). Originals are unchanged.\n\(b)\n\(c)",
           "Kopiervorgang nach \(a) Dateien gestoppt. Originale bleiben unverändert.\n\(b)\n\(c)",
           "\(a)장까지 복사한 뒤 중단됐습니다. 원본은 그대로입니다.\n\(b)\n\(c)")
    }
    static var accessRequired: String {
        tr("Creating albums requires full access to Photos.",
           "Zum Erstellen von Alben ist voller Zugriff auf Fotos erforderlich.",
           "앨범 생성에는 사진 보관함 전체 접근 권한이 필요합니다.")
    }
    static var cannotAdd: String {
        tr("Some items cannot be added to an album.",
           "Einige Objekte lassen sich keinem Album hinzufügen.",
           "앨범에 추가할 수 없는 항목이 있습니다.")
    }
    static var cleared: String {
        tr("Analysis history cleared. Your photos are unchanged.",
           "Analyseverlauf geleert. Deine Fotos bleiben unverändert.",
           "저장된 분석 기록을 비웠습니다. 사진은 그대로 유지됩니다.")
    }
    static var clearFailed: String { tr("Could not clear the history. ", "Verlauf konnte nicht geleert werden. ", "기록을 비울 수 없어요. ") }
    static var unknownSize: String { tr("Size unknown", "Größe unbekannt", "크기 미상") }
    static var manual: String { tr("You chose this category.", "Du hast diese Kategorie gewählt.", "직접 선택한 분류입니다.") }
    static var folderHint: String {
        tr("Includes subfolders. Orbit leaves originals untouched.",
           "Unterordner werden einbezogen. Originale bleiben unverändert.",
           "하위 폴더의 사진도 함께 분석합니다. 원본은 그대로 유지됩니다.")
    }
    static var analyze: String { tr("Start Scan", "Analyse starten", "분석 시작") }
    static var fastOption: String {
        tr("Quick duplicates only · Skip full classification and similar shots",
           "Nur identische Fotos · Ohne vollständige Einteilung und Ähnlichkeitssuche",
           "동일 사진만 빠르게 찾기  ·  전체 분류와 유사 사진 비교 생략")
    }
    static var accessDenied: String { tr("Orbit can’t access Photos", "Kein Zugriff auf Fotos", "사진 접근이 허용되지 않았어요") }
    static var accessHelp: String {
        tr("Allow Orbit in System Settings → Privacy & Security → Photos, or choose a regular folder.",
           "Erlaube Orbit den Zugriff unter Systemeinstellungen → Datenschutz & Sicherheit → Fotos oder wähle einen normalen Ordner.",
           "시스템 설정 → 개인정보 보호 및 보안 → 사진에서 Orbit의 접근을 허용하거나, 일반 폴더를 선택해 주세요.")
    }
    static var preparing: String { tr("Preparing photos", "Fotos werden vorbereitet", "사진 목록을 준비하고 있어요") }
    static func issues(_ a: Int, _ b: Int) -> String {
        tr("Skipped files or folders · \(a)   Incomplete results · \(b)\nCheck for iCloud-only photos, damaged files or inaccessible folders.",
           "Dateien oder Ordner übersprungen · \(a)   Unvollständige Ergebnisse · \(b)\nPrüfe, ob Bilder nur in iCloud liegen, Dateien beschädigt sind oder Zugriffsrechte fehlen.",
           "건너뛴 파일 또는 폴더 \(a)개 · 일부 인식 실패 \(b)장\n로컬에 없는 iCloud 사진, 손상된 파일 또는 접근할 수 없는 폴더를 확인해 주세요.")
    }
    static var cacheFailure: String {
        tr("\nCould not save analysis history on this Mac.",
           "\nDer Analyseverlauf konnte auf diesem Mac nicht gespeichert werden.",
           "\n기기에 분석 기록을 저장하지 못했습니다.")
    }
    static func scanDone(_ a: Int) -> String { tr("Photos scanned · \(a)", "Geprüfte Fotos · \(a)", "\(a)장 분석 완료") }
    static var quickDone: String { tr("Duplicate scan complete", "Duplikatsuche abgeschlossen", "동일 사진 검사 완료") }
    static var oldResults: String {
        tr(" Previous results are still on screen.",
           " Die vorherigen Ergebnisse bleiben sichtbar.",
           " 현재 화면은 이전 결과입니다.")
    }
    static var scanFailed: String { tr("Scan failed", "Analyse fehlgeschlagen", "분석을 완료하지 못했어요") }
    static var copyHere: String { tr("Copy Here", "Hierher kopieren", "여기에 복사") }
    static var copyHint: String {
        tr("Orbit will create a new folder for copies and leave originals in place.",
           "Orbit erstellt einen neuen Ordner für Kopien. Die Originale bleiben an ihrem Ort.",
           "새 Orbit 정리 폴더를 만들고 원본의 복사본만 저장합니다.")
    }
    static var copying: String { tr("Copying to a new folder", "Kopieren in einen neuen Ordner", "새 폴더에 복사하고 있어요") }
    static var makingAlbums: String { tr("Creating albums in Photos", "Alben werden in Fotos erstellt", "사진 앱에 앨범을 만들고 있어요") }
    static var albumPath: String { tr("Photos → Albums → ", "Fotos → Alben → ", "사진 앱 → 앨범 → ") }
    static func savedCount(_ a: Int) -> String { tr("Photos organized · \(a)", "Sortierte Fotos · \(a)", "\(a)장 정리 완료") }
    static func savedAt(_ a: String) -> String {
        tr("\(a)\n\nYour originals are unchanged.",
           "\(a)\n\nDeine Originale bleiben unverändert.",
           "\(a)\n\n원본은 그대로 보관됩니다.")
    }
    static var saveError: String { tr("Could not save", "Speichern fehlgeschlagen", "저장하지 못했어요") }

    // Photo grid
    static func selected(_ a: String, _ b: String) -> String { tr("Selected · \(a)  ·  \(b)", "Markiert · \(a)  ·  \(b)", "정리 후보 \(a)장  ·  \(b)") }
    static var identicalOnly: String { tr("Exact only", "Nur identische", "동일 파일만") }
    static var restore: String { tr("Restore Picks", "Vorschläge", "추천 복원") }
    static var clearAll: String { tr("Clear All", "Auswahl aufheben", "모두 해제") }
    static var reviewHint: String {
        tr("Check photos to mark them for review. Orbit never deletes originals. See Cleanup Review for the reasons.",
           "Markiere Fotos für die Prüfung. Orbit löscht keine Originale. Die Gründe findest du unter „Aufräumtipps“.",
           "체크한 사진만 정리 후보에 포함됩니다. 원본은 삭제되지 않아요. ‘삭제 추천’에서 추천 이유를 볼 수 있어요.")
    }
    static var missingSizes: String {
        tr("The total excludes items with unknown sizes.",
           "Objekte unbekannter Größe sind in der Summe nicht enthalten.",
           "크기 미상인 항목은 용량 합계에서 제외했어요.")
    }
    static var search: String { tr("Search by filename, date or category", "Nach Dateiname, Datum oder Kategorie suchen", "파일명, 날짜, 카테고리 검색") }
    static var noMatches: String { tr("No matching groups", "Keine passenden Gruppen", "일치하는 묶음이 없어요") }
    static var noResults: String { tr("No results", "Keine Ergebnisse", "검색 결과가 없어요") }
    static var sameFiles: String { tr("Identical image data", "Identische Bilddaten", "파일 내용 동일") }
    static var similar: String { tr("Similar", "Ähnlich", "비슷한 컷") }
    static func groupCount(_ a: Int) -> String { tr("\(a)", "\(a)", "\(a)장") }
    static var keepHint: String { tr("Suggested keeper", "Behalten empfohlen", "보관 추천") }
    static var enlarge: String { tr("View larger", "Vergrößern", "크게 보기") }
    static var keep: String { tr("Keep", "Behalten", "보관") }
    static var close: String { tr("Close", "Schließen", "닫기") }
    static var finder: String { tr("Show in Finder", "Im Finder anzeigen", "Finder에서 보기") }
    static var missing: String {
        tr("Can’t load photo. Check the original or your iCloud connection.",
           "Foto nicht verfügbar. Prüfe das Original oder die iCloud-Verbindung.",
           "사진을 불러올 수 없어요. 원본이나 iCloud 연결을 확인하세요.")
    }
    static var thumbOnly: String { tr("Only a thumbnail is available.", "Nur ein Vorschaubild ist verfügbar.", "축소판만 표시하고 있어요.") }
    static var category: String { tr("Category", "Kategorie", "분류") }
    static var apply: String { tr("Apply", "Anwenden", "적용") }

    // Guide and import
    static var guideImport: String { tr("1  Choose photos", "1  Fotos auswählen", "1  사진 가져오기") }
    static var guideImportText: String {
        tr("Pick an album and date range in Photos or a folder in Finder. A scan includes subfolders and replaces the current results.",
           "Wähle ein Album und einen Zeitraum in „Fotos“ oder einen Ordner im Finder. Die Analyse umfasst Unterordner und ersetzt die bisherige Ansicht.",
           "사진 앱에서 앨범과 기간을 고르거나 Finder의 폴더를 선택하세요. 하위 폴더의 정지 사진도 포함됩니다. 연결하면 현재 체험 또는 분석 결과가 바뀝니다.")
    }
    static var guideGlobe: String { tr("2  Explore the globe", "2  Den Globus erkunden", "2  지구본과 행성") }
    static var guideGlobeText: String {
        tr("The mosaic repeats photos to form continents. Positions are artistic. Click a planet to browse a category or open a photo to change its category.",
           "Die Fotos bilden ein Mosaik mit Wiederholungen und zeigen keine Aufnahmeorte. Klicke auf einen Planeten für die Kategorie oder öffne ein Foto zum Umsortieren.",
           "지구본은 사진 일부를 반복 배치한 모자이크입니다. 실제 촬영 위치와는 달라요. 행성을 누르면 해당 분류가 열립니다. 사진을 크게 열어 분류를 바꿀 수 있어요.")
    }
    static var guideAdvice: String { tr("3  Review suggestions", "3  Vorschläge prüfen", "3  삭제 추천은 검토용") }
    static var guideAdviceText: String {
        tr("Compare duplicate and similar shots side by side. Orbit flags quality issues and screenshots at least 90 days old separately. It skips Live Photo videos and never deletes photos.",
           "Vergleiche ähnliche und identische Bilder nebeneinander. Orbit kennzeichnet Qualitätsprobleme und Screenshots ab 90 Tagen separat. Es vergleicht keine Live-Photo-Videos und löscht keine Fotos.",
           "동일한 정지 이미지와 비슷한 컷은 보관 추천과 나란히 표시합니다. 화질이 낮거나 90일이 지난 캡처는 별도 검토합니다. Live Photo의 동영상은 비교하지 않아요. 앱에서 원본을 지우지 않습니다.")
    }
    static var guideSave: String { tr("4  Save your choices", "4  Auswahl speichern", "4  결과 저장") }
    static var guideSaveText: String {
        tr("Create albums or copy files before quitting to save your choices. Neither action frees disk space.",
           "Erstelle vor dem Beenden Alben oder kopiere Dateien, um deine Auswahl zu sichern. Dadurch wird kein Speicherplatz frei.",
           "앨범에 추가하거나 폴더에 복사해도 저장 공간이 비워지지는 않아요. 직접 바꾼 분류와 후보 선택은 종료 전에 저장하세요.")
    }
    static var credit: String {
        tr("Orbit 1.4   ·   Map data by Natural Earth",
           "Orbit 1.4   ·   Kartendaten von Natural Earth",
           "Orbit 1.4   ·   지도 데이터 Natural Earth")
    }
    static var importTitle: String { tr("Choose from Photos", "Aus „Fotos“ auswählen", "사진 앱에서 가져오기") }
    static var album: String { tr("Album", "Album", "앨범") }
    static var entireLibrary: String { tr("Entire library", "Gesamte Mediathek", "전체 보관함") }
    static var untitled: String { tr("Untitled album", "Unbenanntes Album", "이름 없는 앨범") }
    static var range: String { tr("Date range", "Zeitraum", "기간") }
    static var mode: String { tr("Scan mode", "Modus", "분석 방식") }
    static var full: String { tr("Full Scan", "Vollständige Analyse", "전체 분석") }
    static var quick: String { tr("Quick Duplicates", "Schnelle Duplikatsuche", "동일 사진만 빠르게") }
    static var quickHint: String {
        tr("Orbit checks thumbnail candidates for identical still image data. Different thumbnails can hide duplicates. This skips similar shots and full classification.",
           "Orbit prüft Treffer aus Vorschaubildern auf identische Standbilddaten. Unterschiedliche Vorschaubilder können Duplikate verbergen. Ähnliche Bilder und die vollständige Einteilung entfallen.",
           "축소판으로 후보를 좁히고 정지 이미지 데이터가 같은 사진만 표시합니다. 축소판이 다르면 중복을 놓칠 수 있어요. 유사 사진과 전체 분류는 생략합니다.")
    }
    static var cloud: String { tr("Download from iCloud as needed", "Bei Bedarf aus iCloud laden", "필요한 사진을 iCloud에서 다운로드") }
    static var cloudHint: String {
        tr("When off, Orbit skips photos unavailable on this Mac. Large scans can take time. Scanning leaves albums and originals unchanged.",
           "Sonst überspringt Orbit lokal nicht verfügbare Fotos. Große Sammlungen brauchen Zeit. Die Analyse ändert weder Alben noch Originale.",
           "끄면 이 Mac에서 읽을 수 없는 사진은 건너뜁니다. 사진 수가 많으면 시간이 걸릴 수 있어요. 사진을 분석하는 동안 앨범과 원본은 변경되지 않습니다.")
    }
    static var cancel: String { tr("Cancel", "Abbrechen", "취소") }
    static var find: String { tr("Find Duplicates", "Duplikate suchen", "동일 사진 찾기") }
    static var exportPhotos: String { tr("Create albums in Photos", "Alben in „Fotos“ erstellen", "사진 앱에 앨범 만들기") }
    static var exportFolder: String { tr("Copy sorted photos", "Sortierte Fotos kopieren", "분류한 사진 복사하기") }
    static var groupBy: String { tr("Group by", "Gruppieren nach", "분류 방식") }
    static var sync: String {
        tr("Albums go into a new Orbit folder. iCloud Photos may sync them to other devices.",
           "Alben kommen in einen neuen Orbit-Ordner. iCloud-Fotos kann sie mit anderen Geräten synchronisieren.",
           "새 Orbit 폴더에 앨범을 추가합니다. iCloud 사진을 쓰면 다른 기기에도 동기화될 수 있어요.")
    }
    static func spaceNeeded(_ a: String) -> String {
        tr("Copies in the destination folder will use about \(a). Originals stay in place.",
           "Kopien im Zielordner benötigen etwa \(a). Die Originale bleiben an ihrem Ort.",
           "대상 폴더에 새 복사본을 만듭니다. 원본은 그대로 두며 약 \(a)의 추가 용량이 필요합니다.")
    }
    static var locations: String {
        tr("Groups photos taken on the same day within 20 km of the first photo. Album or folder names include approximate coordinates.",
           "Gruppiert Fotos vom selben Tag im Umkreis von 20 km um das erste Foto. Album- oder Ordnernamen enthalten ungefähre Koordinaten.",
           "같은 날짜에 첫 사진의 촬영지에서 20km 이내인 사진을 묶습니다. 앨범이나 폴더 이름에 대략적인 좌표가 포함됩니다.")
    }
    static var emptyPicks: String { tr("No photos selected for review.", "Keine Fotos zur Prüfung markiert.", "체크한 정리 후보가 없습니다.") }
    static func batchCount(_ a: String, _ b: String) -> String { tr("Groups · \(a)    Photos · \(b)", "Gruppen · \(a)    Fotos · \(b)", "\(a)개 · \(b)장") }
    static var create: String { tr("Create Albums", "Alben erstellen", "앨범 생성") }
    static var destination: String { tr("Choose Destination…", "Ziel wählen …", "대상 폴더 선택…") }

    // Recommendations
    static var exact: String { tr("Identical", "Identisch", "동일 사진") }
    static var quality: String { tr("Quality", "Qualität", "화질 점검") }
    static var oldCapture: String { tr("Old screenshots", "Alte Screenshots", "오래된 캡처") }
    static var protected: String { tr("Protected", "Geschützt", "보관 주의") }
    static var exactTitle: String { tr("Identical image · Review for removal", "Identisches Bild · Entfernen prüfen", "삭제 추천 · 같은 이미지") }
    static var similarTitle: String { tr("Similar shots · Compare before deciding", "Ähnliche Fotos · Vorher vergleichen", "비교 후 결정 · 유사 사진") }
    static var qualityTitle: String { tr("Check quality · Inspect the original", "Qualität prüfen · Original ansehen", "화질 확인 · 원본 점검") }
    static var oldTitle: String { tr("Old screenshot · Still useful?", "Alter Screenshot · Noch wichtig?", "용도 확인 · 오래된 캡처") }
    static var protectedTitle: String { tr("Protected · Excluded from automatic picks", "Geschützt · Nicht automatisch markiert", "보관 주의 · 자동 추천 제외") }
    static var incomplete: String {
        tr("Scan incomplete. Run another scan before selecting this photo.",
           "Analyse unvollständig. Prüfe das Foto erneut, bevor du es markierst.",
           "분석이 완전하지 않아 자동 후보에서 제외했어요. 다시 분석해 주세요.")
    }
    static var favorite: String { tr("You marked this photo as a favorite.", "Du hast dieses Foto als Favorit markiert.", "즐겨찾기로 표시한 사진입니다.") }
    static var live: String {
        tr("Live Photos with identical stills can have different video clips.",
           "Live Photos mit identischen Standbildern können unterschiedliche Videos enthalten.",
           "Live Photo는 정지 사진이 같아도 동영상 부분이 다를 수 있어요.")
    }
    static var edited: String {
        tr("This photo was edited. Originals and edit histories may differ.",
           "Dieses Foto wurde bearbeitet. Originale und Bearbeitungen können abweichen.",
           "편집된 사진입니다. 원본과 보정 내역이 다를 수 있어요.")
    }
    static var burst: String {
        tr("Review the other moments in this burst.",
           "Prüfe auch die übrigen Bilder dieser Serienaufnahme.",
           "연속 촬영 묶음의 다른 순간을 함께 확인하세요.")
    }
    static var raw: String {
        tr("You may want the RAW file for future edits.",
           "Die RAW-Datei kann für spätere Bearbeitungen wichtig sein.",
           "RAW 원본은 후보정에 쓸 수 있어요.")
    }
    static var document: String {
        tr("This looks like a document. Read it first.",
           "Das könnte ein Dokument sein. Prüfe zuerst den Inhalt.",
           "서류나 문서일 수 있어요. 내용을 먼저 확인하세요.")
    }
    static var receipt: String { tr("Receipts & payments", "Belege & Zahlungen", "영수증·결제") }
    static var ticket: String { tr("Bookings & tickets", "Buchungen & Tickets", "예약·티켓") }
    static var work: String { tr("Work", "Arbeit", "업무") }
    static var chat: String { tr("Messages", "Nachrichten", "대화") }
    static func captureProtect(_ a: String) -> String {
        tr("Possible content · \(a). Check if you still need this record.",
           "Möglicher Inhalt · \(a). Prüfe, ob du den Nachweis noch brauchst.",
           "\(a) 정보가 있을 수 있어요. 여전히 필요한 기록인지 확인하세요.")
    }
    static func black(_ a: Int) -> String {
        tr("\(a)% is nearly black. You may want to keep a night scene or silhouette.",
           "\(a) % sind fast schwarz. Eine Nachtaufnahme oder Silhouette möchtest du vielleicht behalten.",
           "화면의 \(a)%가 검정에 가까워요. 야경이나 실루엣을 의도했다면 보관하세요.")
    }
    static func white(_ a: Int) -> String {
        tr("\(a)% is nearly white. This could be a white background or a bright scene.",
           "\(a) % sind fast weiß. Das kann ein weißer Hintergrund oder eine helle Szene sein.",
           "화면의 \(a)%가 흰색에 가까워요. 흰 배경이거나 밝게 촬영한 장면일 수 있어요.")
    }
    static var flat: String {
        tr("Very little contrast. Check for a solid color or a covered lens.",
           "Kaum Kontrast. Prüfe, ob das Bild einfarbig oder das Objektiv verdeckt war.",
           "밝기 차이가 거의 없어요. 단색 이미지나 렌즈가 가려진 장면인지 확인하세요.")
    }
    static var blur: String {
        tr("Few distinct edges. This could be soft focus, an open sky or intentional blur.",
           "Wenige klare Kanten. Das kann an Unschärfe, freiem Himmel oder einem gewollten Effekt liegen.",
           "뚜렷한 윤곽이 적어 초점이 흐릴 수 있어요. 하늘이나 의도한 배경 흐림도 포함될 수 있습니다.")
    }
    static func small(_ a: Int) -> String {
        tr("The longest side is \(a) pixels. Enlargements may look soft.",
           "Die längere Seite misst \(a) Pixel. Beim Vergrößern kann das Bild unscharf wirken.",
           "긴 변이 \(a)픽셀이라 크게 보면 선명하지 않을 수 있어요.")
    }
    static func aged(_ a: Int, _ b: String) -> String {
        tr("Screenshot from \(a) days ago · \(b). Check if you still need it. Age alone never selects a photo.",
           "Screenshot von vor \(a) Tagen · \(b). Noch wichtig? Das Alter allein führt zu keiner Markierung.",
           "\(a)일 전 캡처입니다. \(b)이 지금도 필요한지 확인하세요. 나이만으로는 후보에 넣지 않아요.")
    }
    static var demoNote: String {
        tr("Sample photos illustrate the review process.",
           "Beispielfotos zeigen, wie die Prüfung funktioniert.",
           "체험 사진은 분석 흐름을 보여주는 예시입니다.")
    }
    static var low: String { tr("low", "gering", "적음") }
    static var medium: String { tr("medium", "mittel", "보통") }
    static var high: String { tr("high", "hoch", "많음") }
    static func details(_ a: String, _ b: Int, _ c: Int) -> String {
        tr("Edge detail \(a)  ·  Very dark \(b)%  ·  Very bright \(c)%",
           "Kantendetail \(a)  ·  Sehr dunkel \(b) %  ·  Sehr hell \(c) %",
           "윤곽 \(a)  ·  매우 어두운 영역 \(b)%  ·  매우 밝은 영역 \(c)%")
    }
    static var keeperFailed: String {
        tr("The comparison photo could not be fully analyzed. No automatic selection.",
           "Das Vergleichsfoto ist unvollständig analysiert. Keine automatische Markierung.",
           "비교 기준 사진을 완전히 분석하지 못해 자동 후보에서 제외했어요.")
    }
    static func identical(_ a: Int) -> String {
        tr("\(a) photos share the same still image data. Albums or notes may differ.",
           "\(a) Fotos haben dieselben Standbilddaten. Alben oder Notizen können abweichen.",
           "같은 정지 이미지 데이터가 \(a)장 있어요. 앨범 소속이나 메모는 다를 수 있습니다.")
    }
    static var compare: String {
        tr("Similar framing and subject. Enlarge both to check expressions and movement.",
           "Ähnlicher Bildaufbau und ähnliches Motiv. Vergrößere beide, um Mimik und Bewegung zu vergleichen.",
           "구도와 피사체가 유사합니다. 표정이나 움직임이 다를 수 있으니 두 장을 크게 비교하세요.")
    }
    static var keepFavorite: String {
        tr("Orbit suggests keeping your favorite.",
           "Orbit empfiehlt, deinen Favoriten zu behalten.",
           "즐겨찾기를 보관 기준으로 삼았어요.")
    }
    static func resolution(_ a: String, _ b: String) -> String {
        tr("The suggested photo has higher resolution (\(a) vs. \(b)).",
           "Das empfohlene Foto hat eine höhere Auflösung (\(a) gegenüber \(b)).",
           "보관 추천 사진의 해상도가 더 높아요. \(a)과 \(b)입니다.")
    }
    static var sharper: String {
        tr("The suggested photo has sharper edges.",
           "Das empfohlene Foto hat schärfere Konturen.",
           "보관 추천 사진에서 윤곽이 더 선명하게 잡혀요.")
    }
    static var tie: String {
        tr("Similar resolution and sharpness. Choose the shot you prefer.",
           "Auflösung und Schärfe sind ähnlich. Wähle dein Lieblingsbild.",
           "해상도와 윤곽 차이가 작아 직접 선택하는 편이 좋아요.")
    }
    static var choosePicks: String {
        tr("Read the reasons and mark photos for review. Orbit never deletes photos.",
           "Prüfe die Gründe und markiere Fotos. Orbit löscht keine Fotos.",
           "추천 이유를 읽고 후보를 골라 보세요. 사진은 삭제되지 않습니다.")
    }
    static var hints: String {
        tr("Quality and age are hints. The total excludes unknown sizes.",
           "Qualität und Alter sind Hinweise. Unbekannte Größen zählen nicht zur Summe.",
           "화질과 캡처 날짜는 참고 정보입니다. 크기 미상은 용량에서 제외해요.")
    }
    static var reason: String { tr("Reason", "Grund", "추천 이유") }
    static func allReasons(_ a: Int) -> String { tr("All \(a)", "Alle \(a)", "전체 \(a)") }
    static var nothing: String { tr("Nothing to review", "Nichts zu prüfen", "확인할 사진이 없어요") }
    static var noChoices: String {
        tr("No photos in this scan match the filter.",
           "Keine Fotos in dieser Analyse passen zum Filter.",
           "현재 범위에서 해당 조건에 맞는 사진을 찾지 못했어요.")
    }
    static var comparison: String { tr("Also marked", "Auch markiert", "비교 사진 · 후보") }
    static var inspect: String { tr("Review", "Prüfen", "검토 사진") }
    static var lastOne: String {
        tr("Keep one photo in each group. Change the keeper in Duplicates & Similar.",
           "Ein Foto pro Gruppe bleibt erhalten. Ändere die Auswahl unter „Ähnliche & Duplikate“.",
           "묶음에서 한 장은 남겨요. ‘중복 및 유사 사진’에서 보관할 컷을 바꿀 수 있어요.")
    }
    static var remove: String { tr("Unmark", "Markierung entfernen", "후보에서 빼기") }
    static var add: String { tr("Mark for Review", "Zur Prüfung markieren", "정리 후보에 추가") }

    // Scan dashboard
    static var estimating: String { tr("Estimating", "Wird berechnet", "계산 중") }
    static func hours(_ a: Int, _ b: Int) -> String { tr("\(a)h \(b)m", "\(a) Std. \(b) Min.", "\(a)시간 \(b)분") }
    static func minutes(_ a: Int, _ b: Int) -> String { tr("\(a)m \(b)s", "\(a) Min. \(b) Sek.", "\(a)분 \(b)초") }
    static func seconds(_ a: Int) -> String { tr("\(a)s", "\(a) Sek.", "\(a)초") }
    static var reuse: String { tr("Reuse results for unchanged photos", "Unveränderte Fotos aus dem Cache laden", "변경 없는 사진의 분석 기록 재사용") }
    static var clearCache: String { tr("Clear History", "Verlauf leeren", "기록 비우기") }
    static var cacheHint: String {
        tr("This Mac stores categories, image features and filenames. The cache excludes originals, thumbnails and recognized text.",
           "Dieser Mac speichert Kategorien, Bildmerkmale und Dateinamen. Originale, Vorschaubilder und erkannte Texte bleiben außerhalb des Caches.",
           "분류와 이미지 특징, 파일명 등만 이 Mac에 저장합니다. 원본·축소판·인식한 문장은 저장하지 않아요.")
    }
    static var pause: String { tr("Pause", "Pause", "일시 정지") }
    static var stopping: String { tr("Stopping", "Wird gestoppt", "중단 중") }
    static var done: String { tr("Done", "Fertig", "완료") }
    static var scanning: String { tr("Scanning photos", "Fotoanalyse", "사진 분석") }
    static var fastScan: String { tr("Quick duplicate scan", "Schnelle Duplikatsuche", "동일 사진 빠른 검사") }
    static var loading: String { tr("Loading", "Wird geladen", "불러오는 중") }
    static var hidePreview: String { tr("Show or hide previews", "Vorschau ein- oder ausblenden", "미리보기 표시 또는 숨기기") }
    static var resume: String { tr("Resume", "Fortsetzen", "계속 분석") }
    static var stopPending: String { tr("Stopping…", "Wird gestoppt …", "중단 중…") }
    static var livePreview: String { tr("Live preview", "Live-Vorschau", "실시간 미리보기") }
    static var pinned: String { tr("Pinned photo", "Angeheftetes Foto", "고정한 사진") }
    static var returnLive: String { tr("Back to live", "Zur Live-Ansicht", "실시간으로 돌아가기") }
    static var paused: String { tr("Paused", "Pausiert", "정지") }
    static var readying: String { tr("Preparing", "Vorbereitung", "준비 중") }
    static var first: String { tr("Preparing the first photo", "Erstes Foto wird vorbereitet", "첫 사진을 준비하고 있어요") }
    static var noPreview: String { tr("Preview unavailable", "Keine Vorschau verfügbar", "미리보기를 불러올 수 없어요") }
    static var hidden: String {
        tr("Photos and filenames hidden. The scan continues.",
           "Fotos und Dateinamen ausgeblendet. Die Analyse läuft weiter.",
           "사진과 파일명을 가렸어요. 분석은 계속됩니다.")
    }
    static var upcoming: String {
        tr("Categories and reasons will appear here.",
           "Hier erscheinen Kategorien und Gründe.",
           "분류 결과와 판단 근거가 여기에 표시됩니다.")
    }
    static var pin: String { tr(" · Click to pin", " · Zum Anheften klicken", " · 선택해서 고정") }
    static var scope: String { tr("Photos to check", "Zu prüfende Fotos", "검사 범위") }
    static var screen: String { tr("Find candidates", "Kandidaten suchen", "후보 선별") }
    static var verify: String { tr("Compare file data", "Dateidaten vergleichen", "파일 내용 대조") }
    static var classify: String { tr("Classify matches", "Treffer einordnen", "일치한 사진 분류") }
    static var exactHint: String {
        tr("Only identical still images appear here. Use Full Scan to find similar scenes.",
           "Hier siehst du nur identische Standbilder. Die vollständige Analyse findet auch ähnliche Szenen.",
           "원본의 정지 이미지 데이터가 같은 사진만 모읍니다. 유사한 장면은 전체 분석에서 확인할 수 있어요.")
    }
    static var classified: String { tr("Classified", "Eingeordnet", "분류 현황") }
    static var suffix: String { tr("", "", "장") }
    static var cached: String { tr("From cache", "Aus Cache", "기록 재사용") }
    static var sharedResults: String { tr("Repeat scans saved", "Analysen gespart", "반복 인식 생략") }
    static var savedWork: String {
        tr("Matching inputs shared recognition results. File identity is checked separately.",
           "Übereinstimmende Bilder teilen sich die Analyse. Dateiinhalte werden separat verglichen.",
           "입력 이미지가 일치해서 인식을 한 번 더 하지 않은 수입니다. 동일 파일 여부는 별도로 확인해요.")
    }
    static var skipped: String { tr("Skipped", "Übersprungen", "건너뜀") }
    static var similarGroups: String { tr("Similar groups", "Ähnliche Gruppen", "비슷한 장면") }
    static func inFlight(_ a: Int, _ b: Int) -> String { tr("Analyzing \(a)   ·   Preparing \(b)", "Analyse \(a)   ·   Vorbereitung \(b)", "인식 중 \(a)장   ·   준비 중 \(b)장") }
    static func processing(_ a: Int) -> String { tr("Processing · \(a)", "In Arbeit · \(a)", "처리 중  ·  \(a)장") }
    static var finishingUp: String { tr("Finishing current tasks", "Laufende Aufgaben abschließen", "진행하던 작업을 마무리하고 있어요") }
    static var progress: String { tr("Progress", "Fortschritt", "진행률") }
    static var pauseHint: String { tr("Pauses after the current photos finish.", "Pausiert nach den aktuellen Fotos.", "현재 사진 처리가 끝나면 대기합니다.") }
    static var repeatCheck: String {
        tr("File comparisons restart with each scan.",
           "Dateivergleiche beginnen bei jeder Suche neu.",
           "파일 대조는 다시 시작할 때 새로 진행합니다.")
    }
    static var resumeHint: String {
        tr("Completed results stay on this Mac for your next scan.",
           "Fertige Ergebnisse bleiben für die nächste Analyse auf diesem Mac.",
           "중단해도 완료한 분석은 이 Mac에서 재사용합니다.")
    }
    static var noCache: String { tr("Analysis history is off.", "Analyseverlauf ist deaktiviert.", "분석 기록을 저장하지 않아요.") }
    static var rate: String { tr("%.1f photos/s", "%.1f Fotos/s", "%.1f장/초") }
    static var remaining: String { tr("Time left in this step  ", "Restzeit für diesen Schritt  ", "이 단계 남은 시간  ") }

    // Progress
    static var list: String { tr("Preparing list", "Liste vorbereiten", "사진 목록 준비") }
    static var checking: String { tr("Checking file data", "Dateidaten prüfen", "파일 내용 확인") }
    static var onlyVerified: String {
        tr("Only photos with matching still image data are shown.",
           "Nur Fotos mit identischen Standbilddaten werden angezeigt.",
           "같은 정지 이미지 데이터가 확인된 사진만 결과에 표시합니다.")
    }
    static var noClue: String {
        tr("No clear match. Filed under Other.",
           "Keine eindeutigen Hinweise. Unter „Sonstiges“ eingeordnet.",
           "뚜렷한 분류 단서가 없어 기타로 분류했어요.")
    }
    static var partial: String { tr("Partial result", "Teilergebnis", "일부 인식 실패") }
    static var usedPrevious: String { tr("Used previous scan", "Frühere Analyse verwendet", "이전 분석 재사용") }
    static var sharedAnalysis: String { tr("Reused a matching image", "Analyse eines gleichen Bildes verwendet", "같은 입력의 분석 결과 공유") }
    static var justDone: String { tr("Just scanned", "Gerade analysiert", "방금 분석 완료") }
    static var retry: String {
        tr("Orbit will retry incomplete results on the next scan.",
           "Orbit prüft unvollständige Ergebnisse bei der nächsten Analyse erneut.",
           "인식하지 못한 항목은 다음 분석 때 다시 시도합니다.")
    }
    static var comparing: String { tr("Comparing similar shots", "Ähnlichkeit prüfen", "유사도 비교") }
    static var similarScene: String {
        tr("The composition and features resemble photos in an existing group.",
           "Bildaufbau und Merkmale passen zu einer vorhandenen Gruppe.",
           "이미 묶인 사진과 구도와 특징이 비슷해요.")
    }
    static var compared: String {
        tr("Compared brightness and visual features with possible matches.",
           "Helligkeit und Bildmerkmale mit möglichen Treffern verglichen.",
           "비슷한 장면 후보와 밝기 분포 및 이미지 특징을 비교했어요.")
    }
    static var unreadableOriginal: String {
        tr("Couldn’t read the original. No exact match confirmed.",
           "Original nicht lesbar. Keine Übereinstimmung bestätigt.",
           "원본을 읽을 수 없어 동일 파일로 확정하지 않아요.")
    }
    static var verifying: String {
        tr("Comparing still image data to distinguish duplicates from similar shots.",
           "Die Standbilddaten zeigen, welche Bilder identisch oder nur ähnlich sind.",
           "정지 이미지의 파일 내용을 대조해 동일 사진과 비슷한 컷을 구분합니다.")
    }
    static var originals: String { tr("Checking originals", "Originale prüfen", "원본 대조") }

    // Analysis
    static var chooseFolder: String {
        tr("Choose a regular folder. Use Connect Photos for a Photos library.",
           "Wähle einen normalen Ordner. Nutze „Fotos verbinden“ für die Mediathek.",
           "일반 사진 폴더를 선택해 주세요. 사진 보관함은 ‘사진 앱’으로 연결해 주세요.")
    }
    static func photoIndex(_ a: Int) -> String { tr("Photo \(a)", "Foto \(a)", "사진 \(a)") }
    static var photoLibrary: String { tr("Photos Library", "Fotomediathek", "사진 보관함") }
    static var reading: String { tr("Reading photo list", "Fotoliste einlesen", "사진 목록을 확인하고 있어요") }
    static var noPhotos: String {
        tr("No readable photos. Check dates, folder and access permissions.",
           "Keine lesbaren Fotos. Prüfe Zeitraum, Ordner und Zugriffsrechte.",
           "선택한 범위에 읽을 수 있는 사진이 없어요. 기간이나 폴더, 사진 접근 권한을 확인해 주세요.")
    }
    static var safeguards: String {
        tr("Classifying matches and checking safeguards",
           "Treffer einordnen und Schutz prüfen",
           "일치한 사진의 분류와 보관 주의 확인")
    }
    static var analysis: String { tr("Classifying photos and checking quality", "Fotos einordnen und Qualität prüfen", "사진 분류와 화질 분석") }
    static var history: String { tr("Checking history", "Verlauf prüfen", "기록 확인") }
    static var unchanged: String {
        tr("Unchanged photo. Using its previous category.",
           "Unverändertes Foto. Vorherige Kategorie übernommen.",
           "사진이 변경되지 않아 이전 분류를 사용합니다.")
    }
    static var sameImage: String { tr("Matching image", "Gleiches Bild", "같은 이미지 확인") }
    static var reuseDetail: String {
        tr("Using recognition and quality results from a matching input.",
           "Erkennung und Qualität eines übereinstimmenden Bildes übernommen.",
           "같은 입력의 인식 결과와 화질 측정값을 사용합니다.")
    }
    static var ocr: String { tr("Reading screenshot text", "Screenshot-Text erkennen", "스크린샷 문자 인식") }
    static var recognition: String { tr("Checking scenes and faces", "Szenen und Gesichter prüfen", "장면과 얼굴 분석") }
    static var ocrHint: String {
        tr("Reading English, German and Korean on this Mac to identify the screenshot’s purpose.",
           "Orbit prüft englischen, deutschen und koreanischen Text lokal, um den Screenshot einzuordnen.",
           "이 Mac에서 영어, 독일어, 한국어를 읽고 용도를 구분합니다.")
    }
    static var recognitionHint: String {
        tr("Looking for subjects and faces, measuring brightness and edges.",
           "Orbit sucht Motive und Gesichter und misst Helligkeit und Konturen.",
           "피사체와 얼굴을 찾고 밝기 분포와 윤곽을 측정합니다.")
    }
    static var noAccess: String {
        tr("Can’t load photos. Check file access or enable iCloud downloads.",
           "Fotos nicht lesbar. Prüfe die Zugriffsrechte oder erlaube iCloud-Downloads.",
           "사진을 불러오지 못했어요. 파일 권한을 확인하거나 iCloud 사진 다운로드를 허용해 주세요.")
    }
    static var assess: String { tr("Preparing recommendations and reasons", "Vorschläge und Gründe zusammenstellen", "보관할 사진과 추천 이유 정리") }
    static var compareScenes: String { tr("Comparing similar scenes", "Ähnliche Szenen vergleichen", "비슷한 장면 비교") }
    static var verifySize: String { tr("Checking duplicates and file sizes", "Duplikate und Dateigrößen prüfen", "동일 파일과 용량 확인") }
    static var compareData: String { tr("Checking image data and file size.", "Bilddaten und Dateigröße werden geprüft.", "후보 사진의 데이터와 용량을 확인합니다.") }
    static func missedCount(_ a: String) -> String { tr(" Unreadable items · \(a).", " Nicht lesbare Objekte · \(a).", " 읽지 못한 항목은 \(a)개입니다.") }
    static func noneVerified(_ a: String) -> String {
        tr("No identical files confirmed among \(a) photos.",
           "Unter \(a) Fotos wurden keine identischen Dateien bestätigt.",
           "\(a)장 중 파일 내용이 같다고 확인한 사진이 없어요.")
    }
    static var tryFull: String {
        tr(" Use Full Scan to compare similar shots.",
           " Nutze die vollständige Analyse für ähnliche Bilder.",
           " 비슷한 컷도 보려면 전체 분석을 사용하세요.")
    }
    static var candidates: String { tr("Finding possible duplicates", "Mögliche Duplikate suchen", "동일 사진 후보 선별") }
    static var skipUnreadable: String { tr("Skipped an unreadable photo.", "Nicht lesbares Foto übersprungen.", "사진을 읽지 못해 건너뛰었어요.") }
    static var sameSize: String { tr("Looking for files of the same size.", "Suche nach gleich großen Dateien.", "파일 크기가 같은 후보를 찾고 있어요.") }
    static var thumbnails: String {
        tr("Checking resolution and thumbnail brightness patterns.",
           "Auflösung und Helligkeitsmuster der Vorschaubilder werden geprüft.",
           "해상도와 축소판의 밝기 패턴을 확인하고 있어요.")
    }
    static var checkFiles: String { tr("Verifying possible duplicates", "Mögliche Duplikate überprüfen", "후보의 파일 내용 대조") }
    static var excludeFile: String { tr("File unavailable. Skipped.", "Datei nicht verfügbar. Übersprungen.", "파일을 확인할 수 없어 제외했어요.") }
    static var checkBytes: String {
        tr("Verifying file size and all still image data.",
           "Dateigröße und vollständige Standbilddaten werden geprüft.",
           "파일의 크기와 전체 데이터로 일치 여부를 확인합니다.")
    }
    static var metal: String {
        tr("Metal couldn’t start on this Mac.",
           "Metal konnte auf diesem Mac nicht starten.",
           "이 Mac에서 Metal을 시작할 수 없어요.")
    }
    static var resources: String { tr("Graphics resources are missing.", "Grafikdateien fehlen.", "그래픽 파일이 없습니다.") }
}
