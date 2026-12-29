import Foundation

enum Download {
    /// Saves a file to `target` and reports how much of it has arrived, from 0 to 1.
    static func file(_ url: URL, to target: URL, onProgress: @escaping @Sendable (Double) -> Void) async throws {
        let handle = Handle()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                let task = URLSession.shared.downloadTask(with: url) { file, response, error in
                    continuation.resume(
                        with: Result {
                            guard let file, (response as? HTTPURLResponse)?.statusCode == 200 else {
                                throw error ?? AppError.unavailable
                            }
                            // The system deletes its copy as soon as this block ends.
                            do { try FileManager.default.moveItem(at: file, to: target) } catch { throw AppError.cannotStore }
                        })
                }
                handle.start(task, onProgress: onProgress)
            }
        } onCancel: {
            handle.cancel()
        }
    }

    private final class Handle: @unchecked Sendable {
        private let lock = NSLock()
        private var task: URLSessionTask?
        private var observation: NSKeyValueObservation?
        private var isCancelled = false

        func start(_ task: URLSessionTask, onProgress: @escaping @Sendable (Double) -> Void) {
            lock.withLock {
                self.task = task
                observation = task.progress.observe(\.fractionCompleted) { progress, _ in onProgress(progress.fractionCompleted) }
                if isCancelled { task.cancel() }
            }
            task.resume()
        }

        func cancel() {
            lock.withLock {
                isCancelled = true
                task?.cancel()
            }
        }
    }
}
