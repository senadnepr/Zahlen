import Foundation

enum AnswerKind: Equatable {
    case digits
    case spoken
}

struct UserAnswer {
    let digits: String
    let spoken: String
    let direction: TrainingDirection
    
    var cleanedDigits: String {
        digits.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var cleanedSpoken: String {
        spoken.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct ValidationResult {
    let isCorrect: Bool
    let answerKind: AnswerKind?
}

enum AnswerValidator {
    static func validate(item: GeneratedItem, answer: UserAnswer) -> ValidationResult {
        if answer.direction == .speaking, !answer.cleanedSpoken.isEmpty {
            let isCorrect = GermanAnswerMatcher.matchesSpokenAnswer(
                transcript: answer.cleanedSpoken,
                expected: item.targetText,
                item: item
            )
            return ValidationResult(isCorrect: isCorrect, answerKind: .spoken)
        }
        
        if !answer.cleanedDigits.isEmpty {
            let isCorrect = item.matchesNumericAnswer(answer.cleanedDigits)
            return ValidationResult(isCorrect: isCorrect, answerKind: .digits)
        }
        
        return ValidationResult(isCorrect: false, answerKind: nil)
    }
}
