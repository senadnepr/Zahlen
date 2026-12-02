import Foundation
import Combine

struct WortinselCard: Identifiable, Hashable, Codable {
    let id: UUID
    let german: String
    let ukrainian: String

    init(id: UUID = UUID(), german: String, ukrainian: String) {
        self.id = id
        self.german = german
        self.ukrainian = ukrainian
    }
}

struct Wortinsel: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let cards: [WortinselCard]
}

extension Wortinsel {
    static let sampleIslands: [Wortinsel] = [
        Wortinsel(
            id: "test1",
            title: "Test1",
            cards: [
                WortinselCard(german: "Darf ich anfangen?", ukrainian: "Можна я почну?"),
                WortinselCard(german: "Ich fange gern an.", ukrainian: "Я із задоволенням почну."),
                WortinselCard(german: "Und wie ist das bei Ihnen?", ukrainian: "А як у Вас?"),
                WortinselCard(german: "Was meinen Sie dazu?", ukrainian: "Що Ви про це думаєте?"),
                WortinselCard(german: "Da bin ich ganz Ihrer Meinung.", ukrainian: "Я повністю з Вами згоден."),
                WortinselCard(german: "Das sehe ich genauso.", ukrainian: "Я бачу це так само."),
                WortinselCard(german: "Könnten Sie das bitte wiederholen?", ukrainian: "Не могли б Ви це, будь ласка, повторити?"),
                WortinselCard(german: "Ich habe das nicht ganz verstanden.", ukrainian: "Я не зовсім це зрозумів."),
                WortinselCard(german: "Können wir das kurz besprechen?", ukrainian: "Чи можемо ми це коротко обговорити?"),
                WortinselCard(german: "Ich brauche noch einen Moment.", ukrainian: "Мені потрібна ще хвилинка."),
                WortinselCard(german: "Das ist eine sehr gute Idee.", ukrainian: "Це дуже гарна ідея."),
                WortinselCard(german: "Lassen Sie uns weitermachen.", ukrainian: "Давайте продовжимо."),
                WortinselCard(german: "Vielen Dank für Ihre Hilfe.", ukrainian: "Щиро дякую за Вашу допомогу.")
            ]
        )
    ]
}

enum WortinselTextParser {
    static func parse(_ rawText: String) -> [WortinselCard] {
        let lines = rawText
            .components(separatedBy: .newlines)
            .map { cleanLine($0) }
            .filter { !$0.isEmpty }

        var cards: [WortinselCard] = []
        var pendingGerman: String?

        for line in lines {
            if isMarkdownTableSeparator(line) {
                continue
            }

            if let pair = splitSingleLinePair(line) {
                if let currentGerman = pendingGerman {
                    cards.append(WortinselCard(german: currentGerman, ukrainian: ""))
                    pendingGerman = nil
                }
                cards.append(WortinselCard(german: pair.german, ukrainian: pair.ukrainian))
                continue
            }

            let stripped = stripLanguagePrefix(line)
            let hasCyr = containsCyrillic(stripped)
            let hasLat = containsLatin(stripped)

            if let currentGerman = pendingGerman {
                if hasCyr {
                    cards.append(WortinselCard(german: currentGerman, ukrainian: stripped))
                    pendingGerman = nil
                } else if hasLat {
                    cards.append(WortinselCard(german: currentGerman, ukrainian: ""))
                    pendingGerman = stripped
                }
            } else {
                if hasLat && !hasCyr {
                    pendingGerman = stripped
                }
            }
        }

        if let remainingGerman = pendingGerman {
            cards.append(WortinselCard(german: remainingGerman, ukrainian: ""))
        }

        return cards
    }

    private static func splitSingleLinePair(_ line: String) -> (german: String, ukrainian: String)? {
        let separators = [" — ", " – ", " - ", "—", "–", "\t", " | ", "|", " -> ", " => ", " :: ", "; "]
        for separator in separators {
            if let range = line.range(of: separator) {
                let left = cleanSegment(String(line[..<range.lowerBound]))
                let right = cleanSegment(String(line[range.upperBound...]))
                if let ordered = orderPair(left: left, right: right) {
                    return ordered
                }
            }
        }

        if let colonRange = line.range(of: ": ") {
            let left = cleanSegment(String(line[..<colonRange.lowerBound]))
            let right = cleanSegment(String(line[colonRange.upperBound...]))
            if let ordered = orderPair(left: left, right: right),
               containsCyrillic(ordered.ukrainian) {
                return ordered
            }
        }

        if let openParen = line.lastIndex(of: "("),
           line.hasSuffix(")"),
           openParen < line.index(before: line.endIndex) {
            let left = cleanSegment(String(line[..<openParen]))
            let innerStart = line.index(after: openParen)
            let innerEnd = line.index(before: line.endIndex)
            let right = cleanSegment(String(line[innerStart..<innerEnd]))
            if !left.isEmpty, !right.isEmpty,
               containsLatin(left), !containsCyrillic(left),
               containsCyrillic(right) {
                return (left, right)
            }
        }

        return nil
    }

    private static func orderPair(left: String, right: String) -> (german: String, ukrainian: String)? {
        guard !left.isEmpty, !right.isEmpty else { return nil }

        let leftCyr = containsCyrillic(left)
        let rightCyr = containsCyrillic(right)
        let leftLat = containsLatin(left)
        let rightLat = containsLatin(right)

        if leftLat && !leftCyr && rightCyr {
            return (left, right)
        }
        if leftCyr && rightLat && !rightCyr {
            return (right, left)
        }
        if leftLat && !rightLat {
            return (left, right)
        }
        return nil
    }

    private static func cleanLine(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        // Strip leading markdown table pipe
        if text.hasPrefix("|") && text.hasSuffix("|") && text.count >= 2 {
            text = String(text.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
        }

        // Strip leading list markers like "1. ", "1) ", "- ", "* ", "• "
        let bulletPatterns = [
            #"^\d+[\.\)]\s+"#,
            #"^[-*•]\s+"#
        ]
        for pattern in bulletPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)),
               let range = Range(match.range, in: text) {
                text.removeSubrange(range)
                text = text.trimmingCharacters(in: .whitespaces)
                break
            }
        }

        return text
    }

    private static func cleanSegment(_ raw: String) -> String {
        var text = stripLanguagePrefix(raw.trimmingCharacters(in: .whitespacesAndNewlines))
        if text.hasPrefix("**") && text.hasSuffix("**") && text.count >= 4 {
            text = String(text.dropFirst(2).dropLast(2))
        } else if text.hasPrefix("*") && text.hasSuffix("*") && text.count >= 2 {
            text = String(text.dropFirst().dropLast())
        }
        if text.hasPrefix("\"") && text.hasSuffix("\"") && text.count >= 2 {
            text = String(text.dropFirst().dropLast())
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func stripLanguagePrefix(_ text: String) -> String {
        let prefixes = ["DE:", "de:", "UA:", "ua:", "UK:", "uk:", "Нім:", "Укр:"]
        for prefix in prefixes where text.hasPrefix(prefix) {
            return String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
        }
        return text
    }

    private static func isMarkdownTableSeparator(_ line: String) -> Bool {
        let allowed = CharacterSet(charactersIn: "-:| ")
        return !line.isEmpty && line.unicodeScalars.allSatisfy { allowed.contains($0) } && line.contains("-")
    }

    private static func containsCyrillic(_ text: String) -> Bool {
        text.range(of: #"\p{Cyrillic}"#, options: .regularExpression) != nil
    }

    private static func containsLatin(_ text: String) -> Bool {
        text.range(of: #"\p{Latin}"#, options: .regularExpression) != nil
    }
}

@MainActor
final class WortinselStore: ObservableObject {
    @Published private(set) var islands: [Wortinsel] = []

    private let userDefaults: UserDefaults
    private let storageKey = "wortinseln_saved_islands_v1"

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        load()
    }

    func defaultTitle(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd"
        let dateString = formatter.string(from: date)
        let prefix = "Insel_\(dateString)_"

        let existingNumbers = islands.compactMap { island -> Int? in
            guard island.title.hasPrefix(prefix) else { return nil }
            let suffix = island.title.dropFirst(prefix.count)
            return Int(suffix)
        }

        let nextNumber = (existingNumbers.max() ?? 0) + 1
        return String(format: "%@%02d", prefix, nextNumber)
    }

    func addIsland(title: String, cards: [WortinselCard]) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, !cards.isEmpty else { return }

        let island = Wortinsel(
            id: UUID().uuidString.lowercased(),
            title: trimmedTitle,
            cards: cards
        )
        islands.append(island)
        save()
    }

    func deleteIslands(at offsets: IndexSet) {
        islands.remove(atOffsets: offsets)
        save()
    }

    func renameIsland(id: String, title: String) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty,
              let index = islands.firstIndex(where: { $0.id == id }) else {
            return
        }
        let current = islands[index]
        islands[index] = Wortinsel(id: current.id, title: trimmedTitle, cards: current.cards)
        save()
    }

    func deleteIsland(id: String) {
        islands.removeAll { $0.id == id }
        save()
    }

    func updateCard(inIslandID islandID: String, cardID: UUID, german: String, ukrainian: String) {
        let trimmedGerman = german.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedUkrainian = ukrainian.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedGerman.isEmpty,
              let islandIndex = islands.firstIndex(where: { $0.id == islandID }),
              let cardIndex = islands[islandIndex].cards.firstIndex(where: { $0.id == cardID }) else {
            return
        }

        var updatedCards = islands[islandIndex].cards
        updatedCards[cardIndex] = WortinselCard(
            id: cardID,
            german: trimmedGerman,
            ukrainian: trimmedUkrainian
        )
        let current = islands[islandIndex]
        islands[islandIndex] = Wortinsel(id: current.id, title: current.title, cards: updatedCards)
        save()
    }

    func deleteCard(inIslandID islandID: String, cardID: UUID) {
        guard let islandIndex = islands.firstIndex(where: { $0.id == islandID }) else {
            return
        }
        var updatedCards = islands[islandIndex].cards
        updatedCards.removeAll { $0.id == cardID }
        let current = islands[islandIndex]
        islands[islandIndex] = Wortinsel(id: current.id, title: current.title, cards: updatedCards)
        save()
    }

    func unselectedCardIDs(for islandID: String) -> Set<UUID> {
        let key = unselectedStorageKey(for: islandID)
        guard let rawIDs = userDefaults.stringArray(forKey: key) else {
            return []
        }
        return Set(rawIDs.compactMap(UUID.init(uuidString:)))
    }

    func setUnselectedCardIDs(_ ids: Set<UUID>, for islandID: String) {
        let key = unselectedStorageKey(for: islandID)
        if ids.isEmpty {
            userDefaults.removeObject(forKey: key)
        } else {
            userDefaults.set(ids.map(\.uuidString), forKey: key)
        }
    }

    private func unselectedStorageKey(for islandID: String) -> String {
        "wortinsel_unselected_cards_\(islandID)"
    }

    private func load() {
        guard let data = userDefaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Wortinsel].self, from: data) else {
            islands = Wortinsel.sampleIslands
            save()
            return
        }
        islands = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(islands) else { return }
        userDefaults.set(data, forKey: storageKey)
    }
}
