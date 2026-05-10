import Foundation

enum ASRModelProfile: String, CaseIterable, Codable, Sendable {
    case fastDraft
    case balancedLocal
    case accurateLocal

    var displayName: String {
        switch self {
        case .fastDraft:
            "Fast Draft"
        case .balancedLocal:
            "Balanced Local"
        case .accurateLocal:
            "Accurate Local"
        }
    }

    var intendedUse: String {
        switch self {
        case .fastDraft:
            "Low-latency preview while recording or immediately after stop."
        case .balancedLocal:
            "Default local transcription profile for short voice briefs."
        case .accurateLocal:
            "Higher-quality local transcription when latency is acceptable."
        }
    }
}
