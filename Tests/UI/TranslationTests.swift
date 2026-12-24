import Foundation
import Testing

struct TranslationTests {
    private static let root = URL(fileURLWithPath: ProcessInfo.processInfo.environment["MASHINARIUM_ROOT"] ?? ".")

    private static func text(_ language: String) throws -> String {
        try String(contentsOf: root.appending(path: "Resources/\(language).lproj/Localizable.strings"), encoding: .utf8)
    }
    private static func table(_ language: String) throws -> [String: String] {
        try #require(try text(language).propertyListFromStringsFileFormat() as? [String: String])
    }

    /// Keys the code uses, with `\(…)` turned into the placeholder SwiftUI looks up.
    private static func usedKeys() throws -> Set<String> {
        let files = FileManager.default.enumerator(at: root.appending(path: "Sources"), includingPropertiesForKeys: nil)!
        var keys: Set<String> = []
        for case let file as URL in files where file.pathExtension == "swift" {
            let code = try String(contentsOf: file, encoding: .utf8)
            for match in code.matches(
                of: #/"((?:sidebar|menu|discover|search|list|saved|project|error|viewer|app|settings|scan)\.[A-Za-z]+)( \\\()?/#)
            {
                let key = String(match.1)
                keys.insert(match.2 == nil ? key : key + (key == "project.commits" ? " %lld" : " %@"))
            }
        }
        return keys
    }

    @Test func bothLanguagesHaveTheSameKeys() throws {
        let en = try Self.table("en"), uk = try Self.table("uk")
        #expect(Set(en.keys) == Set(uk.keys))
        #expect(en.count > 40)
    }

    @Test(arguments: ["en", "uk"])
    func nothingIsEmptyOrRepeated(language: String) throws {
        let table = try Self.table(language)
        #expect(table.values.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty })
        #expect(try Self.text(language).matches(of: #/(?m)^"/#).count == table.count, "a key appears twice")
    }

    @Test(arguments: ["en", "uk"])
    func placeholdersMatchTheKey(language: String) throws {
        func placeholders(_ text: String) -> [String] { text.matches(of: #/%(lld|@)/#).map { String($0.0) } }
        for (key, value) in try Self.table(language) { #expect(placeholders(key) == placeholders(value), "\(key)") }
    }

    @Test func theCodeAndTheTranslationsAgree() throws {
        let used = try Self.usedKeys(), translated = Set(try Self.table("en").keys)
        #expect(used.subtracting(translated).isEmpty, "used but not translated")
        #expect(translated.subtracting(used).isEmpty, "translated but not used")
    }

    @Test func ukrainianTextsAreTranslated() throws {
        let en = try Self.table("en")
        for (key, value) in try Self.table("uk") { #expect(value != en[key], "\(key)") }
    }
}
