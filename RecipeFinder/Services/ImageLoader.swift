import UIKit

protocol ImageLoaderProtocol {
    /// `completion` runs on the main thread, and never after `cancel()`.
    /// Returns `nil` when the image was cached and `completion` has already run.
    func loadImage(from url: URL, completion: @escaping (UIImage?) -> Void) -> Cancellable?
}

final class ImageLoader: ImageLoaderProtocol {
    private let session: URLSession
    private let cache = NSCache<NSString, UIImage>()

    init(session: URLSession = .withoutDiskCache()) {
        self.session = session
        cache.countLimit = 200
    }

    func loadImage(from url: URL, completion: @escaping (UIImage?) -> Void) -> Cancellable? {
        if let image = cache.object(forKey: Self.cacheKey(for: url)) {
            completion(image)
            return nil
        }
        let handle = ImageRequestHandle()
        handle.task = session.dataTask(with: url) { [weak self] data, response, _ in
            let image = Self.decode(data: data, response: response)
            DispatchQueue.main.async { [weak self] in
                if let image = image {
                    self?.cache.setObject(image, forKey: Self.cacheKey(for: url))
                }
                guard !handle.isCancelled else { return }
                completion(image)
            }
        }
        handle.task?.resume()
        return handle
    }

    /// Prepares the image for drawing here, on a background thread, to keep scrolling smooth.
    private static func decode(data: Data?, response: URLResponse?) -> UIImage? {
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let data = data,
              let image = UIImage(data: data) else { return nil }
        return image.preparingForDisplay() ?? image
    }

    /// Edamam signs its image links, so the same picture arrives with a different query each time.
    private static func cacheKey(for url: URL) -> NSString {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.query = nil
        return (components?.string ?? url.absoluteString) as NSString
    }
}

/// Used from the main thread only.
private final class ImageRequestHandle: Cancellable {
    var task: URLSessionDataTask?
    private(set) var isCancelled = false

    func cancel() {
        isCancelled = true
        task?.cancel()
    }
}
