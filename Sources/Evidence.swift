import Foundation

// Stable values from the original index. Never compare translated UI labels.
enum CaptureType: String, Codable {
    case receipt = "영수증·결제", ticket = "예약·티켓", work = "업무", chat = "대화"
    case shopping = "쇼핑", other = "기타 캡처"
    var name: String {
        switch self {
        case .receipt: return L.receipt
        case .ticket: return L.ticket
        case .work: return L.work
        case .chat: return L.chat
        case .shopping: return tr("Shopping", "Einkäufe", "쇼핑")
        case .other: return tr("Other screenshots", "Sonstige Screenshots", "기타 캡처")
        }
    }
    var sensitive: Bool { self != .shopping && self != .other }
    private static let rules: [(CaptureType, [String])] = [
        (.ticket, ["예약","탑승","항공","티켓","booking","flight","체크인","승차권","ticket","check-in","boarding","buchung","flug","reservierung","fahrkarte"]),
        (.receipt, ["거래","영수증","승인","결제","합계","송금","receipt","total","payment","invoice","rechnung","quittung","betrag","gesamt","zahlung","kassenbon"]),
        (.shopping, ["배송","구매","할인","쇼핑","쿠폰","cart","주문","order","coupon","warenkorb","bestellung","rabatt","gutschein"]),
        (.chat, ["채팅","메시지","카카오톡","답장","보낸","읽음","message","reply","chat","nachricht","antworten"]),
        (.work, ["회의","프로젝트","일정","자료","meeting","메일","project","besprechung","termin","projekt"])
    ]
    static func classify(_ text: String) -> Self {
        rules.first { rule in rule.1.contains { text.contains($0) } }?.0 ?? .other
    }
}
extension Shot {
    var captureType: CaptureType? { CaptureType(rawValue: sub) }
    var subtitle: String { captureType?.name ?? sub }
}

// Store only structured recognition results. Translate at display time, even
// when a user changes languages after a scan or restores a previous session.
enum Evidence: Codable {
    case none, manual, faces(Int), scene([String]), screenshot(CaptureType)

    init(legacy text: String, sub: String) {
        let prefix = "장면 인식 단서  "
        if let type = CaptureType(rawValue: sub) { self = .screenshot(type) }
        else if text.hasPrefix(prefix) {
            let terms = text.dropFirst(prefix.count).components(separatedBy: " · ")
            self = .scene(terms.map { Self.oldLabels[$0] ?? $0.replacingOccurrences(of: " ", with: "_") })
        } else if text.hasPrefix("화면에서 뚜렷한 얼굴 "), let count = Int(text.filter(\.isNumber)) {
            self = .faces(count)
        } else { self = .none }
    }
    func explanation(_ subtitle: String) -> String {
        switch self {
        case .none: return ""
        case .manual: return L.manual
        case .faces(let n):
            return tr("Faces detected · \(n)", "Erkannte Gesichter · \(n)", "화면에서 뚜렷한 얼굴 \(n)개를 찾았어요.")
        case .screenshot(.other):
            return tr("No clear clues in the screenshot text.", "Keine eindeutigen Hinweise im Screenshot-Text.", "스크린샷 형식은 확인했지만 용도를 구분할 문구가 없어요.")
        case .screenshot:
            return tr("Screenshot text suggests \(subtitle).", "Der Text deutet auf „\(subtitle)“ hin.", "캡처 속 문구를 읽어 ‘\(subtitle)’로 분류했어요.")
        case .scene(let terms):
            var labels = [String]()
            for key in terms {
                let base = key.replacingOccurrences(of: "_", with: " ")
                // Vision may return a more specific label than the dictionary.
                // Prefer a known component over an untranslated identifier.
                let pair = Self.words[key] ?? key.split(separator: "_").reversed().lazy.compactMap { Self.words[String($0)] }.first
                let label = tr(base, pair?.de ?? "", pair?.ko ?? "")
                if !label.isEmpty && !labels.contains(label) { labels.append(label) }
            }
            if labels.isEmpty {
                return tr("Based on the scene in the photo.", "Anhand des Bildinhalts eingeordnet.", "사진의 장면을 바탕으로 분류했어요.")
            }
            return tr("Visual clues  ", "Bildmerkmale  ", "장면 인식 단서  ") + labels.joined(separator: " · ")
        }
    }
    private static let oldLabels = Dictionary(words.keys.sorted().map { (words[$0]!.ko, $0) }, uniquingKeysWith: { first, _ in first })
    private static let words: [String: (de: String, ko: String)] = [
        "citrus_fruit": ("Zitrusfrucht", "감귤류"),
        "palm_tree": ("Palme", "야자수"),
        "night_sky": ("Nachthimmel", "밤하늘"),
        "cloudy": ("bewölkt", "흐린 날씨"),
        "rocks": ("Felsen", "바위"),
        "vegetable": ("Gemüse", "채소"),
        "pizza": ("Pizza", "피자"),
        "meal": ("Mahlzeit", "식사"),
        "seafood": ("Meeresfrüchte", "해산물"),
        "beverage": ("Getränk", "음료"),
        "salad": ("Salat", "샐러드"),
        "pastry": ("Gebäck", "페이스트리"),
        "restaurant": ("Restaurant", "식당"),
        "breakfast": ("Frühstück", "아침 식사"),
        "lunch": ("Mittagessen", "점심 식사"),
        "dinner": ("Abendessen", "저녁 식사"),
        "sushi": ("Sushi", "초밥"),
        "cooking": ("Kochen", "요리"),
        "sunrise": ("Sonnenaufgang", "일출"),
        "sunset": ("Sonnenuntergang", "노을"),
        "forest": ("Wald", "숲"),
        "garden": ("Garten", "정원"),
        "snow": ("Schnee", "눈"),
        "nature": ("Natur", "자연"),
        "sea": ("Meer", "바다"),
        "coast": ("Küste", "해안"),
        "cloud": ("Wolke", "구름"),
        "rock": ("Fels", "바위"),
        "waterfall": ("Wasserfall", "폭포"),
        "countryside": ("Land", "시골"),
        "plant_flower": ("Blume", "꽃"),
        "city": ("Stadt", "도시"),
        "architecture": ("Architektur", "건축물"),
        "bridge": ("Brücke", "다리"),
        "road": ("Straße", "도로"),
        "urban": ("Stadt", "도시"),
        "monument": ("Denkmal", "기념물"),
        "airplane": ("Flugzeug", "비행기"),
        "airport": ("Flughafen", "공항"),
        "vehicle": ("Fahrzeug", "차량"),
        "train": ("Zug", "기차"),
        "skyline": ("Skyline", "스카이라인"),
        "night_view": ("Nachtansicht", "야경"),
        "selfie": ("Selfie", "셀카"),
        "human": ("Mensch", "사람"),
        "puppy": ("Hundewelpe", "강아지"),
        "kitten": ("Kätzchen", "새끼 고양이"),
        "insect": ("Insekt", "곤충"),
        "fish": ("Fisch", "물고기"),
        "wildlife": ("Wildtier", "야생 동물"),
        "reptile": ("Reptil", "파충류"),
        "newspaper": ("Zeitung", "신문"),
        "spreadsheet": ("Tabelle", "표"),
        "book_cover": ("Buchumschlag", "책 표지"),
        "printed_text": ("Drucktext", "인쇄된 글자"),
        "whiteboard": ("Whiteboard", "화이트보드"),
        "invoice": ("Rechnung", "청구서"),
        "business_card": ("Visitenkarte", "명함"),
        "dog": ("Hund", "강아지"),
        "animal": ("Tier", "동물"),
        "cat": ("Katze", "고양이"),
        "mammal": ("Säugetier", "포유류"),
        "pet": ("Haustier", "반려동물"),
        "food": ("Essen", "음식"),
        "dessert": ("Nachtisch", "디저트"),
        "plate": ("Teller", "접시"),
        "drink": ("Getränk", "음료"),
        "fruit": ("Obst", "과일"),
        "bread": ("Brot", "빵"),
        "cake": ("Kuchen", "케이크"),
        "coffee": ("Kaffee", "커피"),
        "portrait": ("Porträt", "인물"),
        "people": ("Menschen", "사람"),
        "person": ("Person", "사람"),
        "clothing": ("Kleidung", "옷"),
        "cityscape": ("Stadtansicht", "도시 전경"),
        "street": ("Straße", "거리"),
        "building": ("Gebäude", "건물"),
        "tower": ("Turm", "타워"),
        "sky": ("Himmel", "하늘"),
        "outdoor": ("im Freien", "야외"),
        "tree": ("Baum", "나무"),
        "plant": ("Pflanze", "식물"),
        "sunset_sunrise": ("Abendrot", "노을"),
        "landscape": ("Landschaft", "풍경"),
        "mountain": ("Berg", "산"),
        "ocean": ("Ozean", "바다"),
        "beach": ("Strand", "해변"),
        "water": ("Wasser", "물"),
        "water_body": ("Gewässer", "수면"),
        "flower": ("Blume", "꽃"),
        "blue_sky": ("blauer Himmel", "푸른 하늘"),
        "document": ("Dokument", "문서"),
        "receipt": ("Beleg", "영수증"),
        "handwriting": ("Handschrift", "손글씨"),
        "bird": ("Vogel", "새"),
        "temple": ("Tempel", "사원"),
        "landmark": ("Sehenswürdigkeit", "명소"),
        "castle": ("Burg", "성"),
        "palace": ("Palast", "궁전"),
        "downtown": ("Stadtzentrum", "도심"),
        "river": ("Fluss", "강"),
        "lake": ("See", "호수"),
    ]
}
