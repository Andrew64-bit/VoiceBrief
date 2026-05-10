import Foundation

protocol ASRLocalTranscriptionRuntime: Sendable {
    var descriptor: ASRRuntimeDescriptor { get }

    func transcribe(_ request: ASRTranscriptionRequest) async throws -> ASRTranscriptResult
}

struct ASRRuntimeDescriptor: Equatable, Sendable {
    let identifier: String
    let displayName: String
    let supportedProfiles: [ASRModelProfile]
    let requiresNetwork: Bool
    let supportsStreamingPreview: Bool

    init(
        identifier: String,
        displayName: String,
        supportedProfiles: [ASRModelProfile],
        requiresNetwork: Bool = false,
        supportsStreamingPreview: Bool = false
    ) {
        self.identifier = identifier
        self.displayName = displayName
        self.supportedProfiles = supportedProfiles
        self.requiresNetwork = requiresNetwork
        self.supportsStreamingPreview = supportsStreamingPreview
    }
}

struct ASRTranscriptionRequest: Equatable, Sendable {
    let input: ASRTranscriptionInput
    let modelProfile: ASRModelProfile
    let localeIdentifier: String?

    init(
        input: ASRTranscriptionInput,
        modelProfile: ASRModelProfile = .balancedLocal,
        localeIdentifier: String? = nil
    ) {
        self.input = input
        self.modelProfile = modelProfile
        self.localeIdentifier = localeIdentifier
    }
}

enum ASRTranscriptionInput: Equatable, Sendable {
    case audioFile(URL)
    case manualText(String)
}

enum ASRTranscriptionError: LocalizedError, Equatable, Sendable {
    case unsupportedInput(String)
    case unsupportedModelProfile(ASRModelProfile)
    case emptyTranscript

    var errorDescription: String? {
        switch self {
        case .unsupportedInput(let reason):
            "Unsupported ASR input: \(reason)"
        case .unsupportedModelProfile(let profile):
            "Unsupported ASR model profile: \(profile.displayName)"
        case .emptyTranscript:
            "Manual ASR transcript text is empty."
        }
    }
}
