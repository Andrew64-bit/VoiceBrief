import Foundation

struct ASRTranscriptResult: Equatable, Sendable {
    let text: String
    let segments: [ASRTranscriptSegment]
    let languageCode: String?
    let modelProfile: ASRModelProfile
    let runtimeIdentifier: String
    let createdAt: Date
    let isFinal: Bool

    init(
        text: String,
        segments: [ASRTranscriptSegment] = [],
        languageCode: String? = nil,
        modelProfile: ASRModelProfile,
        runtimeIdentifier: String,
        createdAt: Date = Date(),
        isFinal: Bool = true
    ) {
        self.text = text
        self.segments = segments
        self.languageCode = languageCode
        self.modelProfile = modelProfile
        self.runtimeIdentifier = runtimeIdentifier
        self.createdAt = createdAt
        self.isFinal = isFinal
    }
}

struct ASRTranscriptSegment: Identifiable, Equatable, Sendable {
    let id: UUID
    let text: String
    let timeRange: ASRTranscriptTimeRange?
    let confidence: Double?

    init(
        id: UUID = UUID(),
        text: String,
        timeRange: ASRTranscriptTimeRange? = nil,
        confidence: Double? = nil
    ) {
        self.id = id
        self.text = text
        self.timeRange = timeRange
        self.confidence = confidence
    }
}

struct ASRTranscriptTimeRange: Equatable, Sendable {
    let start: TimeInterval
    let end: TimeInterval

    init(start: TimeInterval, end: TimeInterval) {
        self.start = start
        self.end = end
    }
}
