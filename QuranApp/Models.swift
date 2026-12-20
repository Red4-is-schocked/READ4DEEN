import Foundation

struct Surah: Codable, Identifiable, Hashable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let numberOfAyahs: Int
    let revelationType: String
    var id: Int { number }
}

struct APIAyah: Codable {
    let numberInSurah: Int
    let text: String
}

struct APISurahContent: Codable {
    let ayahs: [APIAyah]
}

struct APIResponse<T: Codable>: Codable {
    let data: T
}

struct AyahRow: Identifiable, Hashable {
    let number: Int
    let arabic: String
    let translation: String
    var id: Int { number }
}

struct SurahRoute: Hashable {
    let number: Int
    let englishName: String
    let arabicName: String
    var focusAyah: Int? = nil
}

struct Bookmark: Codable, Identifiable, Hashable {
    let surah: Int
    let ayah: Int
    let englishName: String
    let arabicName: String
    var id: String { "\(surah):\(ayah)" }
}
