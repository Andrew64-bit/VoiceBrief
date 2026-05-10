import Foundation

enum InsertionPolicyKind {
    case strict
    case appLevelAllowed
    case copyOnly

    var label: String {
        switch self {
        case .strict:
            return "Strict Paste"
        case .appLevelAllowed:
            return "App-Level Paste Allowed"
        case .copyOnly:
            return "Copy Only"
        }
    }
}

struct TargetInsertionPolicy {
    let kind: InsertionPolicyKind
    let reason: String
    let warning: String?

    var recommendedActionLabel: String {
        switch kind {
        case .strict:
            return "Recommended: Strict Paste"
        case .appLevelAllowed:
            return "Recommended: App-Level Paste"
        case .copyOnly:
            return "Recommended: Copy Only"
        }
    }

    var allowsStrictPaste: Bool {
        kind == .strict
    }

    var allowsAppLevelPaste: Bool {
        kind == .appLevelAllowed
    }
}

struct TargetInsertionPolicyService {
    static func policy(for snapshot: FocusSnapshot?, privateModeEnabled: Bool = false) -> TargetInsertionPolicy {
        guard let snapshot else {
            return TargetInsertionPolicy(
                kind: .copyOnly,
                reason: "No target captured.",
                warning: nil
            )
        }

        guard snapshot.accessibilityTrusted else {
            return TargetInsertionPolicy(
                kind: .copyOnly,
                reason: "Accessibility is not granted.",
                warning: nil
            )
        }

        if isSensitiveApp(snapshot) {
            return TargetInsertionPolicy(
                kind: .copyOnly,
                reason: "Captured app is treated as sensitive by denylist.",
                warning: "Use copy-only; app-level and strict paste are disabled for sensitive targets."
            )
        }

        if snapshot.focusedElement?.isLikelySecureField == true {
            return TargetInsertionPolicy(
                kind: .copyOnly,
                reason: "Focused AX element looks secure or password-related.",
                warning: "Do not paste into sensitive targets."
            )
        }

        if privateModeEnabled, snapshot.focusedElement == nil {
            return TargetInsertionPolicy(
                kind: .copyOnly,
                reason: "Private Mode disables app-level paste when AX focused element is unavailable.",
                warning: "Use copy-only for no-AX targets while Private Mode is enabled."
            )
        }

        if snapshot.focusedElement != nil {
            return TargetInsertionPolicy(
                kind: .strict,
                reason: "Focused AX element is available and not flagged secure.",
                warning: nil
            )
        }

        if isCodexLike(snapshot), snapshot.axErrorMessage?.contains("noValue") == true {
            return TargetInsertionPolicy(
                kind: .appLevelAllowed,
                reason: "Codex-like target does not expose AX focused element; same-app paste can be tested.",
                warning: "App-level paste cannot prove the exact focused field. Use only after preview/confirm."
            )
        }

        return TargetInsertionPolicy(
            kind: .copyOnly,
            reason: "Focused AX element is unavailable and target is not app-level allowlisted.",
            warning: "Use copy-only unless this target is deliberately allowlisted."
        )
    }

    private static func isCodexLike(_ snapshot: FocusSnapshot) -> Bool {
        let appName = snapshot.appName.lowercased()
        let bundleIdentifier = snapshot.bundleIdentifier?.lowercased() ?? ""

        return appName.contains("codex") || bundleIdentifier.contains("codex")
    }

    private static func isSensitiveApp(_ snapshot: FocusSnapshot) -> Bool {
        let combined = "\(snapshot.appName) \(snapshot.bundleIdentifier ?? "")".lowercased()
        let denylist = [
            "1password",
            "bitwarden",
            "dashlane",
            "keychain",
            "password",
            "bank",
            "wallet"
        ]

        return denylist.contains { combined.contains($0) }
    }
}
