import Foundation

struct ASRManualTranscriptionRuntime: ASRLocalTranscriptionRuntime {
    let descriptor = ASRRuntimeDescriptor(
        identifier: "voicebrief.asr.manual",
        displayName: "Manual ASR Runtime",
        supportedProfiles: ASRModelProfile.allCases,
        requiresNetwork: false,
        supportsStreamingPreview: false
    )

    private let providedText: String?

    init(providedText: String? = nil) {
        self.providedText = providedText
    }

    func transcribe(_ request: ASRTranscriptionRequest) async throws -> ASRTranscriptResult {
        guard descriptor.supportedProfiles.contains(request.modelProfile) else {
            throw ASRTranscriptionError.unsupportedModelProfile(request.modelProfile)
        }

        let transcriptText: String
        switch request.input {
        case .manualText(let text):
            transcriptText = text
        case .audioFile:
            guard let providedText else {
                throw ASRTranscriptionError.unsupportedInput("Manual runtime requires provided text for audio-file requests.")
            }
            transcriptText = providedText
        }

        let trimmedText = transcriptText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else {
            throw ASRTranscriptionError.emptyTranscript
        }

        return ASRTranscriptResult(
            text: trimmedText,
            segments: [
                ASRTranscriptSegment(text: trimmedText)
            ],
            languageCode: request.localeIdentifier,
            modelProfile: request.modelProfile,
            runtimeIdentifier: descriptor.identifier,
            isFinal: true
        )
    }
}
