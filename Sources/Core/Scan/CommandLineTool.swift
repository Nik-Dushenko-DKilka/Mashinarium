import Foundation

enum CommandLineTool {
    struct Output {
        let status: Int32
        let data: Data
    }

    /// Runs a program to its end; cancelling the task stops the program too.
    static func run(
        _ tool: URL, _ arguments: [String], input: URL? = nil, in folder: URL? = nil, atMost seconds: Double = 60
    ) async throws -> Output {
        let process = Process(), output = Pipe(), handle = Handle(process)
        process.executableURL = tool
        process.arguments = arguments
        process.currentDirectoryURL = folder
        // Apps started from the Dock know few folders, while a script needs its interpreter, which usually lies beside it.
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = [tool.deletingLastPathComponent().path, "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin"].joined(
            separator: ":")
        process.environment = environment
        process.standardInput = try input.map { try FileHandle(forReadingFrom: $0) } ?? FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let result: Output = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                DispatchQueue.global().async {
                    do { try handle.start() } catch { return continuation.resume(throwing: error) }
                    DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { handle.stop() }
                    let data = output.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()
                    continuation.resume(returning: Output(status: process.terminationStatus, data: data))
                }
            }
        } onCancel: {
            handle.stop()
        }
        try Task.checkCancellation()
        return result
    }

    private final class Handle: @unchecked Sendable {
        private let process: Process
        private let lock = NSLock()
        private var isStopped = false

        init(_ process: Process) { self.process = process }

        func start() throws {
            try lock.withLock {
                if isStopped { throw CancellationError() }
                try process.run()
            }
        }

        func stop() {
            lock.withLock {
                isStopped = true
                if process.isRunning { process.terminate() }
            }
        }
    }
}
