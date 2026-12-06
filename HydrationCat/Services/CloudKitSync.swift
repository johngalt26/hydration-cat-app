import SwiftData

/// Builds a ModelConfiguration that syncs via CloudKit.
/// Falls back to local-only storage if the CloudKit container is not provisioned
/// (e.g., during development without a signed-in developer account).
enum CloudKitSync {
    static let containerID = "iCloud.com.example.hydrationcat"

    static func makeConfiguration(schema: Schema) -> ModelConfiguration {
        ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .private(containerID)
        )
    }

    static func makeLocalConfiguration(schema: Schema) -> ModelConfiguration {
        ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
    }
}
