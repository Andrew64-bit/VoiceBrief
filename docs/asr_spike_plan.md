# ASR Spike Plan

## Iteration 4 Scope

This iteration adds a dependency-free ASR abstraction and a manual UI preview flow. It intentionally avoids WhisperKit, whisper.cpp, Apple Speech integration, network calls, and audio capture.

## Added Runtime Boundary

- `ASRLocalTranscriptionRuntime` defines the async local transcription contract.
- `ASRTranscriptionRequest` carries either an audio-file placeholder or manual text, plus model profile and locale.
- `ASRModelProfile` keeps UI/backend selection backend-neutral with fast, balanced, and accurate local profiles.
- `ASRTranscriptResult` and segment/time-range types describe final transcript output for later preview UI.
- `ASRManualTranscriptionRuntime` is a mock/manual implementation that returns provided text and enforces no network dependency.
- `ContentView` exposes a Manual ASR Spike panel that turns typed text into transcript preview.
- Approved transcript preview can be routed into `Recommended Paste`.

## Deferred Integration Hooks

- Add a recorder service that writes a local audio file URL and passes it to an `ASRLocalTranscriptionRuntime`.
- Add a recorder service that manages real microphone permission and recording state.
- Add a real local ASR adapter after backend selection: WhisperKit or whisper.cpp.
- Add UI states for real `recording`, `transcribing`, cancellation, and transcription errors.
- Keep approved transcript preview as the only bridge into insertion; never auto-insert raw transcript without preview.

## Backend Selection Notes

The current profiles describe product intent rather than concrete model names. A later adapter can map:

- `fastDraft` to a tiny/quantized or streaming-friendly local model.
- `balancedLocal` to the default offline model for short voice briefs.
- `accurateLocal` to a larger local model when latency is acceptable.

Any concrete backend adapter should conform to `ASRLocalTranscriptionRuntime`, keep `requiresNetwork` false for local-only modes, and report unsupported profiles through `ASRTranscriptionError.unsupportedModelProfile`.
