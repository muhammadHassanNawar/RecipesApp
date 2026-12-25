import Foundation

/// Work that can be stopped before it finishes.
protocol Cancellable: AnyObject {
    func cancel()
}
