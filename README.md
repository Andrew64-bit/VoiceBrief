# VoiceBrief macOS Insertion Spike

Minimal SwiftUI spike for the VoiceBrief insertion layer. It does not include ASR, prompt generation, model management, history, telemetry, or direct AX text mutation.

## What It Tests

- Captures the current frontmost macOS app after a short delay.
- Reads safe Accessibility metadata for the focused element when permission is granted.
- Copies test text to the clipboard as a copy-only fallback.
- Attempts a strict guarded paste fallback by activating the captured app, revalidating the focused AX target, placing test text on `NSPasteboard`, posting `Cmd+V`, then restoring the previous clipboard only if the clipboard `changeCount` is unchanged.
- Includes a separate app-level paste experiment for allowlisted targets like Codex that expose the app but not `AXFocusedUIElement`.
- Shows a target policy after capture: `Strict Paste`, `App-Level Paste Allowed`, or `Copy Only`.
- Provides a `Recommended` action that routes to strict paste, app-level paste, or copy-only based on target policy.
- Includes a dependency-free Manual ASR Spike: typed text becomes transcript preview, then can be approved into the insertion flow.
- Copies the captured target snapshot and run log as Markdown-friendly evidence for `docs/insertion_spike_report.md`.

The spike intentionally does not read field contents. It records app name, bundle id, pid, AX role/subrole, role description, selected range metadata, and whether `AXValue` appears settable.

## Recommended Run Path

```sh
./scripts/build_app_bundle.sh
open .build/VoiceBriefInsertionSpike.app
```

The script builds the Swift Package executable, wraps it in `.build/VoiceBriefInsertionSpike.app`, writes a minimal `Info.plist`, and applies ad-hoc signing with `codesign --sign -`.

You can still run the raw executable during development:

```sh
swift run VoiceBriefInsertionSpike
```

## Permissions

Accessibility permission is required for:

- Reading the focused AX element.
- Reactivating the captured target app reliably.
- Posting the synthetic `Cmd+V` used by paste fallback.

Use the in-app `Request Accessibility` button, or open:

`System Settings -> Privacy & Security -> Accessibility`

When launched as `.build/VoiceBriefInsertionSpike.app`, macOS should show `VoiceBrief Insertion Spike` or bundle id `com.voicebrief.insertion-spike` in the Accessibility list. If permission changes do not take effect, quit and reopen the app.

When launched through Swift Package Manager, macOS may show the `.build` executable or the launching terminal app in the Accessibility list. Prefer the `.app` bundle for manual matrix testing.

No microphone permission is used. Input Monitoring is not expected for this spike. Clipboard access uses `NSPasteboard` and intentionally changes the clipboard for copy-only fallback; paste fallback attempts to restore it.

## Manual Test Plan

1. Run the app with `./scripts/build_app_bundle.sh && open .build/VoiceBriefInsertionSpike.app`.
2. Click `Request Accessibility`, grant permission in System Settings, then restart or click `Refresh`.
3. Open TextEdit or Notes and click into a normal editable text field.
4. Return to the spike and click `Capture Target in 3s`.
5. Before the countdown ends, focus the target text field.
6. Confirm the spike reports the expected app, bundle id, pid, and AX role.
7. Edit `Fallback Text` in the spike.
8. Click `Copy Fallback` and verify the text is on the clipboard.
9. Optionally use `Manual ASR Spike`: enter spoken text, click `Transcribe Manual Text`, then `Approve + Recommended`.
10. Or re-capture the target if needed, then click the `Recommended` action.
11. Verify the selected route:
    - `Recommended: Strict Paste` should paste only after AX focused element revalidation.
    - `Recommended: App-Level Paste` should paste into Codex-like/no-AX targets and restore the clipboard.
    - `Recommended: Copy Only` should only copy fallback text to the clipboard.
12. Use `Strict Paste` and `App-Level Paste` manually only when isolating a specific behavior.
13. Click `Copy Snapshot`, `Copy Log`, `Copy Eval MD`, or `Copy Eval JSON`, then paste the evidence into `docs/insertion_spike_report.md`.

Suggested targets:

- TextEdit plain document.
- Notes body field.
- Safari or Chrome textarea.
- VS Code editor.
- Terminal prompt, only with harmless test text.

## Expected Safety Behavior

- If Accessibility is not granted, AX metadata and paste fallback are blocked.
- If the captured AX role/subrole/description looks secure or password-related, paste fallback is blocked.
- If the captured app cannot be reactivated or the revalidated focused AX target is stale/ambiguous, strict paste is blocked before modifying the clipboard.
- If the captured app is no longer running, paste fallback is blocked.
- If the clipboard changes after the spike injects test text, the spike skips restore instead of overwriting the new clipboard.
- `App-Level Paste` is intentionally less strict and target-policy gated: it verifies the same app/pid is frontmost and blocks if a visible focused AX element looks secure, but it may proceed when focused AX metadata is unavailable. Treat this as a Codex/no-AX-focus experiment, not the default safe path.
- The recommended action preserves that policy: it does not use app-level paste for non-allowlisted no-AX targets.

## Known Limitations

- The generated `.app` is ad-hoc signed for local testing, not Developer ID signed or notarized.
- The spike does not implement direct `AXValue` insertion.
- The ASR section uses a manual/mock runtime only; there is no microphone recording and no Whisper integration yet.
- The spike does not detect every secure or sensitive field.
- Some apps ignore synthetic paste events or move focus during activation.
- Clipboard restore is best effort and intentionally conservative.
- Revalidation is intentionally strict; some usable targets may be marked ambiguous so the spike can surface safety tradeoffs clearly.
- App-level paste cannot prove the exact focused field when AX returns `noValue`.
- The current app-level allowlist is intentionally tiny and Codex-oriented; non-allowlisted no-AX targets remain copy-only.
