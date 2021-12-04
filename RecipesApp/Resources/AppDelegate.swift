//
//  AppDelegate.swift
//  RecipesApp
//
//  Created by Muhammad Hassan Nawar on 12/4/21.
//

import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions
                        launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
       let window = UIWindow(frame: UIScreen.main.bounds)
        let wireFrame = SearchWireFrame()
        guard let MainViewController = SearchModule().configure(wireFrame: wireFrame) else { return false }
        
        let navigationController = UINavigationController(rootViewController: MainViewController)
        wireFrame.parentNavigationController = navigationController
        window.rootViewController = navigationController
        self.window = window
        window.makeKeyAndVisible()
        
        return true
    }
}

