import Foundation

/// The services shared by the app's modules, created once at launch.
struct AppDependencies {
    let recipeService: RecipeServiceProtocol
    let searchHistory: SearchHistoryStoreProtocol
    let imageLoader: ImageLoaderProtocol

    static func make() -> AppDependencies {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains(SampleRecipeService.launchArgument) {
            return AppDependencies(recipeService: SampleRecipeService(),
                                   searchHistory: SampleSearchHistoryStore(),
                                   imageLoader: ImageLoader())
        }
        #endif
        return AppDependencies(recipeService: EdamamRecipeService(client: HTTPClient(),
                                                                  credentials: EdamamCredentials(bundle: .main)),
                               searchHistory: SearchHistoryStore(),
                               imageLoader: ImageLoader())
    }
}
