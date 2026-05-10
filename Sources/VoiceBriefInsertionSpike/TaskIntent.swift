import Foundation

// TaskIntent model derived from PRD: voicebrief.task_intent.v1
public struct TaskIntent: Codable, Equatable {
    public var schema_version: String

    public struct SourceSpan: Codable, Equatable {
        public var field: String
        public var transcript_range: [Int]
    }

    public var source_spans: [SourceSpan]

    public struct Objective: Codable, Equatable {
        public var value: String
        public var confidence: Double
        public var provenance: String
    }

    public var objective: Objective
    public var task_type: String
    public var target_surface: String
    public var execution_mode: String
    public var constraints: [String]
    public var desired_output: String
    public var success_criteria: [String]
    public var non_goals: [String]

    public struct ContextItem: Codable, Equatable {
        public var kind: String
        public var user_consented: Bool
    }

    public var context_items: [ContextItem]
    public var artifacts: [String]

    public struct Permissions: Codable, Equatable {
        public var may_edit_files: Bool
        public var may_run_commands: Bool
        public var may_use_network: Bool
    }

    public var permissions: Permissions
    public var ambiguities: [String]
    public var assumptions: [String]
    public var safety_flags: [String]

    public init(
        schema_version: String = "voicebrief.task_intent.v1",
        source_spans: [SourceSpan] = [],
        objective: Objective = Objective(value: "", confidence: 0.0, provenance: "spoken"),
        task_type: String = "generic",
        target_surface: String = "generic",
        execution_mode: String = "unknown",
        constraints: [String] = [],
        desired_output: String = "",
        success_criteria: [String] = [],
        non_goals: [String] = [],
        context_items: [ContextItem] = [],
        artifacts: [String] = [],
        permissions: Permissions = Permissions(may_edit_files: false, may_run_commands: false, may_use_network: false),
        ambiguities: [String] = [],
        assumptions: [String] = [],
        safety_flags: [String] = []
    ) {
        self.schema_version = schema_version
        self.source_spans = source_spans
        self.objective = objective
        self.task_type = task_type
        self.target_surface = target_surface
        self.execution_mode = execution_mode
        self.constraints = constraints
        self.desired_output = desired_output
        self.success_criteria = success_criteria
        self.non_goals = non_goals
        self.context_items = context_items
        self.artifacts = artifacts
        self.permissions = permissions
        self.ambiguities = ambiguities
        self.assumptions = assumptions
        self.safety_flags = safety_flags
    }
}
