import AppKit
import ApplicationServices
import Foundation

struct FocusSnapshot: Identifiable {
    let id = UUID()
    let capturedAt: Date
    let appName: String
    let bundleIdentifier: String?
    let processIdentifier: pid_t
    let accessibilityTrusted: Bool
    let focusedElement: FocusedElementSnapshot?
    let axErrorMessage: String?

    var markdownSummary: String {
        var lines = [
            "- App: \(appName)",
            "- Bundle ID: \(bundleIdentifier ?? "unknown")",
            "- PID: \(processIdentifier)",
            "- Captured at: \(capturedAt.formatted(date: .numeric, time: .standard))",
            "- AX trusted: \(accessibilityTrusted ? "yes" : "no")"
        ]

        if let focusedElement {
            lines.append("- AX role: \(focusedElement.role ?? "unknown")")
            lines.append("- AX subrole: \(focusedElement.subrole ?? "none")")
            lines.append("- Role description: \(focusedElement.roleDescription ?? "none")")
            lines.append("- Settable value: \(focusedElement.valueAttributeSettable == true ? "yes" : "no")")
            lines.append("- Selected range: \(focusedElement.selectedTextRangeDescription ?? "unavailable")")
            lines.append("- Likely secure: \(focusedElement.isLikelySecureField ? "yes" : "no")")
        } else {
            lines.append("- AX element: \(axErrorMessage ?? "not captured")")
        }

        return lines.joined(separator: "\n")
    }
}

struct FocusedElementSnapshot {
    let role: String?
    let subrole: String?
    let roleDescription: String?
    let identifierPresent: Bool
    let enabled: Bool?
    let focused: Bool?
    let valueAttributeSettable: Bool?
    let selectedTextRangeDescription: String?

    var isLikelySecureField: Bool {
        let joined = [role, subrole, roleDescription]
            .compactMap { $0?.lowercased() }
            .joined(separator: " ")

        return joined.contains("secure") || joined.contains("password")
    }
}

struct FocusCaptureService {
    func captureFrontmostTarget() -> FocusSnapshot {
        let trusted = AXIsProcessTrusted()

        guard let app = NSWorkspace.shared.frontmostApplication else {
            return FocusSnapshot(
                capturedAt: Date(),
                appName: "unknown",
                bundleIdentifier: nil,
                processIdentifier: 0,
                accessibilityTrusted: trusted,
                focusedElement: nil,
                axErrorMessage: "No frontmost application was available."
            )
        }

        guard trusted else {
            return FocusSnapshot(
                capturedAt: Date(),
                appName: app.localizedName ?? "unknown",
                bundleIdentifier: app.bundleIdentifier,
                processIdentifier: app.processIdentifier,
                accessibilityTrusted: false,
                focusedElement: nil,
                axErrorMessage: "Accessibility permission is not granted."
            )
        }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var rawFocusedElement: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedUIElementAttribute as CFString,
            &rawFocusedElement
        )

        guard error == .success, let rawFocusedElement else {
            return FocusSnapshot(
                capturedAt: Date(),
                appName: app.localizedName ?? "unknown",
                bundleIdentifier: app.bundleIdentifier,
                processIdentifier: app.processIdentifier,
                accessibilityTrusted: true,
                focusedElement: nil,
                axErrorMessage: "AX focused element read failed with \(error.description)."
            )
        }

        guard CFGetTypeID(rawFocusedElement) == AXUIElementGetTypeID() else {
            return FocusSnapshot(
                capturedAt: Date(),
                appName: app.localizedName ?? "unknown",
                bundleIdentifier: app.bundleIdentifier,
                processIdentifier: app.processIdentifier,
                accessibilityTrusted: true,
                focusedElement: nil,
                axErrorMessage: "AX focused element had an unexpected Core Foundation type."
            )
        }

        let focusedElement = rawFocusedElement as! AXUIElement

        return FocusSnapshot(
            capturedAt: Date(),
            appName: app.localizedName ?? "unknown",
            bundleIdentifier: app.bundleIdentifier,
            processIdentifier: app.processIdentifier,
            accessibilityTrusted: true,
            focusedElement: FocusedElementSnapshot(
                role: stringAttribute(kAXRoleAttribute as CFString, from: focusedElement),
                subrole: stringAttribute(kAXSubroleAttribute as CFString, from: focusedElement),
                roleDescription: stringAttribute(kAXRoleDescriptionAttribute as CFString, from: focusedElement),
                identifierPresent: attributeExists("AXIdentifier" as CFString, on: focusedElement),
                enabled: boolAttribute(kAXEnabledAttribute as CFString, from: focusedElement),
                focused: boolAttribute(kAXFocusedAttribute as CFString, from: focusedElement),
                valueAttributeSettable: isAttributeSettable(kAXValueAttribute as CFString, on: focusedElement),
                selectedTextRangeDescription: selectedTextRangeDescription(from: focusedElement)
            ),
            axErrorMessage: nil
        )
    }

    private func copyAttribute(_ attribute: CFString, from element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, attribute, &value)
        guard error == .success else { return nil }
        return value
    }

    private func attributeExists(_ attribute: CFString, on element: AXUIElement) -> Bool {
        copyAttribute(attribute, from: element) != nil
    }

    private func stringAttribute(_ attribute: CFString, from element: AXUIElement) -> String? {
        copyAttribute(attribute, from: element) as? String
    }

    private func boolAttribute(_ attribute: CFString, from element: AXUIElement) -> Bool? {
        if let value = copyAttribute(attribute, from: element) as? Bool {
            return value
        }

        if let value = copyAttribute(attribute, from: element) as? NSNumber {
            return value.boolValue
        }

        return nil
    }

    private func isAttributeSettable(_ attribute: CFString, on element: AXUIElement) -> Bool? {
        var settable = DarwinBoolean(false)
        let error = AXUIElementIsAttributeSettable(element, attribute, &settable)
        guard error == .success else { return nil }
        return settable.boolValue
    }

    private func selectedTextRangeDescription(from element: AXUIElement) -> String? {
        guard let value = copyAttribute(kAXSelectedTextRangeAttribute as CFString, from: element) else {
            return nil
        }

        guard CFGetTypeID(value) == AXValueGetTypeID() else {
            return nil
        }

        let axValue = value as! AXValue
        guard AXValueGetType(axValue) == .cfRange else {
            return nil
        }

        var range = CFRange()
        guard AXValueGetValue(axValue, .cfRange, &range) else {
            return nil
        }

        return "location \(range.location), length \(range.length)"
    }
}

struct FocusRevalidationResult {
    let currentSnapshot: FocusSnapshot
    let failureReason: String?

    var isValid: Bool {
        failureReason == nil
    }
}

struct FocusRevalidator {
    private let focusCaptureService = FocusCaptureService()

    func revalidate(original snapshot: FocusSnapshot) -> FocusRevalidationResult {
        let current = focusCaptureService.captureFrontmostTarget()

        if !current.accessibilityTrusted {
            return FocusRevalidationResult(
                currentSnapshot: current,
                failureReason: "Accessibility permission is not available during revalidation."
            )
        }

        if current.processIdentifier != snapshot.processIdentifier {
            return FocusRevalidationResult(
                currentSnapshot: current,
                failureReason: "Stale target: expected pid \(snapshot.processIdentifier), current pid \(current.processIdentifier)."
            )
        }

        if let expectedBundle = snapshot.bundleIdentifier,
           let currentBundle = current.bundleIdentifier,
           expectedBundle != currentBundle {
            return FocusRevalidationResult(
                currentSnapshot: current,
                failureReason: "Stale target: expected bundle \(expectedBundle), current bundle \(currentBundle)."
            )
        }

        guard let currentElement = current.focusedElement else {
            return FocusRevalidationResult(
                currentSnapshot: current,
                failureReason: "Ambiguous target: AX focused element unavailable during revalidation (\(current.axErrorMessage ?? "no detail"))."
            )
        }

        if currentElement.isLikelySecureField {
            return FocusRevalidationResult(
                currentSnapshot: current,
                failureReason: "Sensitive target: revalidated focused element looks secure or password-related."
            )
        }

        if let originalRole = snapshot.focusedElement?.role,
           let currentRole = currentElement.role,
           originalRole != currentRole {
            return FocusRevalidationResult(
                currentSnapshot: current,
                failureReason: "Stale target: focused AX role changed from \(originalRole) to \(currentRole)."
            )
        }

        return FocusRevalidationResult(currentSnapshot: current, failureReason: nil)
    }
}

private extension AXError {
    var description: String {
        switch self {
        case .success: return "success"
        case .failure: return "failure"
        case .illegalArgument: return "illegalArgument"
        case .invalidUIElement: return "invalidUIElement"
        case .invalidUIElementObserver: return "invalidUIElementObserver"
        case .cannotComplete: return "cannotComplete"
        case .attributeUnsupported: return "attributeUnsupported"
        case .actionUnsupported: return "actionUnsupported"
        case .notificationUnsupported: return "notificationUnsupported"
        case .notImplemented: return "notImplemented"
        case .notificationAlreadyRegistered: return "notificationAlreadyRegistered"
        case .notificationNotRegistered: return "notificationNotRegistered"
        case .apiDisabled: return "apiDisabled"
        case .noValue: return "noValue"
        case .parameterizedAttributeUnsupported: return "parameterizedAttributeUnsupported"
        case .notEnoughPrecision: return "notEnoughPrecision"
        @unknown default: return "unknown(\(rawValue))"
        }
    }
}
