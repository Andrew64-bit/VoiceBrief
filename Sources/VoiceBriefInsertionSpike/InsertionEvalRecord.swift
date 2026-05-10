import Foundation

enum InsertionEvalStrategy: String, Codable, CaseIterable {
    case strict
    case appLevel
    case copyOnly
    case manualCopy

    var label: String {
        switch self {
        case .strict:
            return "strict"
        case .appLevel:
            return "appLevel"
        case .copyOnly:
            return "copyOnly"
        case .manualCopy:
            return "manualCopy"
        }
    }

    init(_ strategy: InsertionStrategy) {
        switch strategy {
        case .strictPaste:
            self = .strict
        case .appLevelPaste:
            self = .appLevel
        case .copyOnly:
            self = .copyOnly
        case .manualCopy:
            self = .manualCopy
        }
    }
}

enum EvalBoolean: Codable, Equatable {
    case known(Bool)
    case unknown

    init(_ restoreStatus: ClipboardRestoreStatus) {
        switch restoreStatus {
        case .restored:
            self = .known(true)
        case .skippedChanged:
            self = .known(false)
        case .notAttempted:
            self = .unknown
        }
    }

    var markdownValue: String {
        switch self {
        case .known(true):
            return "true"
        case .known(false):
            return "false"
        case .unknown:
            return "unknown"
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .unknown
        } else {
            self = .known(try container.decode(Bool.self))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .known(let value):
            try container.encode(value)
        case .unknown:
            try container.encodeNil()
        }
    }
}

struct InsertionEvalRecord: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    let appName: String
    let bundleIdentifier: String?
    let processIdentifier: Int
    let axRole: String?
    let axSubrole: String?
    let targetPolicyLabel: String
    let targetPolicyReason: String
    let targetPolicyWarning: String?
    let strategyUsed: InsertionEvalStrategy
    let resultSummary: String
    let clipboardRestored: EvalBoolean
    let secureFieldBlocked: EvalBoolean
    let notes: String

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        appName: String,
        bundleIdentifier: String?,
        processIdentifier: Int,
        axRole: String?,
        axSubrole: String?,
        targetPolicyLabel: String,
        targetPolicyReason: String,
        targetPolicyWarning: String?,
        strategyUsed: InsertionEvalStrategy,
        resultSummary: String,
        clipboardRestored: EvalBoolean = .unknown,
        secureFieldBlocked: EvalBoolean = .unknown,
        notes: String = ""
    ) {
        self.id = id
        self.timestamp = timestamp
        self.appName = appName
        self.bundleIdentifier = bundleIdentifier
        self.processIdentifier = processIdentifier
        self.axRole = axRole
        self.axSubrole = axSubrole
        self.targetPolicyLabel = targetPolicyLabel
        self.targetPolicyReason = targetPolicyReason
        self.targetPolicyWarning = targetPolicyWarning
        self.strategyUsed = strategyUsed
        self.resultSummary = resultSummary
        self.clipboardRestored = clipboardRestored
        self.secureFieldBlocked = secureFieldBlocked
        self.notes = notes
    }

    init(
        snapshot: FocusSnapshot,
        policy: TargetInsertionPolicy,
        strategyUsed: InsertionEvalStrategy,
        resultSummary: String,
        clipboardRestored: EvalBoolean = .unknown,
        secureFieldBlocked: EvalBoolean = .unknown,
        notes: String = "",
        timestamp: Date = Date()
    ) {
        self.init(
            timestamp: timestamp,
            appName: snapshot.appName,
            bundleIdentifier: snapshot.bundleIdentifier,
            processIdentifier: Int(snapshot.processIdentifier),
            axRole: snapshot.focusedElement?.role,
            axSubrole: snapshot.focusedElement?.subrole,
            targetPolicyLabel: policy.kind.label,
            targetPolicyReason: policy.reason,
            targetPolicyWarning: policy.warning,
            strategyUsed: strategyUsed,
            resultSummary: resultSummary,
            clipboardRestored: clipboardRestored,
            secureFieldBlocked: secureFieldBlocked,
            notes: notes
        )
    }

    init(
        snapshot: FocusSnapshot,
        policy: TargetInsertionPolicy,
        insertionResult: InsertionResult,
        notes: String = "",
        timestamp: Date = Date()
    ) {
        self.init(
            snapshot: insertionResult.currentSnapshot ?? snapshot,
            policy: policy,
            strategyUsed: InsertionEvalStrategy(insertionResult.strategy),
            resultSummary: insertionResult.message,
            clipboardRestored: EvalBoolean(insertionResult.clipboardRestoreStatus),
            secureFieldBlocked: .known(insertionResult.secureFieldBlocked),
            notes: notes,
            timestamp: timestamp
        )
    }

    var markdownExportString: String {
        let rows: [(String, String)] = [
            ("Timestamp", iso8601Timestamp),
            ("App name", appName),
            ("Bundle ID", bundleIdentifier ?? "unknown"),
            ("PID", String(processIdentifier)),
            ("AX role", axRole ?? "unknown"),
            ("AX subrole", axSubrole ?? "unknown"),
            ("Target policy", targetPolicyLabel),
            ("Policy reason", targetPolicyReason),
            ("Policy warning", targetPolicyWarning ?? "none"),
            ("Strategy used", strategyUsed.label),
            ("Result summary", resultSummary),
            ("Clipboard restored", clipboardRestored.markdownValue),
            ("Secure field blocked", secureFieldBlocked.markdownValue),
            ("Notes", notes.isEmpty ? "none" : notes)
        ]

        let tableRows = rows
            .map { "| \($0.0.markdownTableEscaped) | \($0.1.markdownTableEscaped) |" }
            .joined(separator: "\n")

        return """
        # Insertion Eval Record

        | Field | Value |
        | --- | --- |
        \(tableRows)
        """
    }

    var jsonExportString: String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]

        guard let data = try? encoder.encode(self),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }

        return string
    }

    private var iso8601Timestamp: String {
        ISO8601DateFormatter().string(from: timestamp)
    }
}

private extension String {
    var markdownTableEscaped: String {
        replacingOccurrences(of: "\n", with: "<br>")
            .replacingOccurrences(of: "|", with: "\\|")
    }
}
