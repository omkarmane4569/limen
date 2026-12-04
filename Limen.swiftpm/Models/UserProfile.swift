import Foundation
import SwiftData

@Model
final class UserProfile {
    var preferredName: String
    var ageRange: String
    var environmentType: String
    var sensorySensitivityAreas: [String]
    var selfDescribedSensitivity: String
    var optionalNotes: String
    var onboardingCompleted: Bool
    var profileCreatedAt: Date
    
    init(
        preferredName: String = "",
        ageRange: String = "",
        environmentType: String = "",
        sensorySensitivityAreas: [String] = [],
        selfDescribedSensitivity: String = "",
        optionalNotes: String = "",
        onboardingCompleted: Bool = false,
        profileCreatedAt: Date = Date()
    ) {
        self.preferredName = preferredName
        self.ageRange = ageRange
        self.environmentType = environmentType
        self.sensorySensitivityAreas = sensorySensitivityAreas
        self.selfDescribedSensitivity = selfDescribedSensitivity
        self.optionalNotes = optionalNotes
        self.onboardingCompleted = onboardingCompleted
        self.profileCreatedAt = profileCreatedAt
    }
}
