import Foundation

enum RecipeFilter: CaseIterable {
    case all, lowSugar, keto, vegan

    var title: String {
        switch self {
        case .all: return "All"
        case .lowSugar: return "Low Sugar"
        case .keto: return "Keto"
        case .vegan: return "Vegan"
        }
    }

    /// The name Edamam uses for this filter.
    var healthLabel: String? {
        switch self {
        case .all: return nil
        case .lowSugar: return "low-sugar"
        case .keto: return "keto-friendly"
        case .vegan: return "vegan"
        }
    }
}
