import Foundation

enum TrimExportError: LocalizedError {
    case invalidRange
    case processFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidRange:
            return "Choose a longer trim range."
        case .processFailed(let message):
            return message.isEmpty ? "Trim export failed." : message
        }
    }
}

actor TrimExportService {
    private let fileManager = FileManager.default

    func exportTrim(sourceURL: URL, selection: TrimSelection, to outputURL: URL) async throws -> URL {
        guard selection.end - selection.start >= 0.25 else {
            throw TrimExportError.invalidRange
        }

        try? fileManager.removeItem(at: outputURL)
        try fileManager.createDirectory(
            at: outputURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let arguments = Self.exportArguments(sourceURL: sourceURL, selection: selection, outputURL: outputURL)

        try await runProcess(executable: "/usr/bin/env", arguments: arguments)
        return outputURL
    }

    nonisolated static func exportArguments(sourceURL: URL, selection: TrimSelection, outputURL: URL) -> [String] {
        [
            "ffmpeg",
            "-y",
            "-i", sourceURL.path,
            "-ss", formatTime(selection.start),
            "-t", formatTime(selection.end - selection.start),
            "-map", "0:v:0",
            "-map", "0:a?",
            "-c:v", "libx264",
            "-preset", "veryfast",
            "-crf", "18",
            "-pix_fmt", "yuv420p",
            "-c:a", "aac",
            "-b:a", "192k",
            "-movflags", "+faststart",
            outputURL.path
        ]
    }

    /// Converts a video (or a trimmed range of it) to an animated GIF.
    /// Uses a two-stage palette in one ffmpeg pass so colors stay clean.
    func exportGIF(sourceURL: URL, selection: TrimSelection?, to outputURL: URL) async throws -> URL {
        if let selection, selection.end - selection.start < 0.25 {
            throw TrimExportError.invalidRange
        }

        try? fileManager.removeItem(at: outputURL)
        try fileManager.createDirectory(
            at: outputURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let arguments = Self.gifArguments(sourceURL: sourceURL, selection: selection, outputURL: outputURL)
        try await runProcess(executable: "/usr/bin/env", arguments: arguments)
        return outputURL
    }

    nonisolated static let gifMaxWidth = 480
    nonisolated static let gifFrameRate = 15

    nonisolated static func gifArguments(sourceURL: URL, selection: TrimSelection?, outputURL: URL) -> [String] {
        var arguments = ["ffmpeg", "-y", "-i", sourceURL.path]

        if let selection {
            arguments += [
                "-ss", formatTime(selection.start),
                "-t", formatTime(selection.end - selection.start)
            ]
        }

        // Scale down, build a palette from the clip, then dither onto it (one pass, two branches).
        let filter = "fps=\(gifFrameRate),scale='min(\(gifMaxWidth),iw)':-2:flags=lanczos,split[a][b];"
            + "[a]palettegen=stats_mode=diff[p];"
            + "[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle"

        arguments += [
            "-an",
            "-vf", filter,
            "-loop", "0",
            outputURL.path
        ]
        return arguments
    }

    func gifSaveURL(for sourceURL: URL, selection: TrimSelection?) -> URL {
        let folder = sourceURL.deletingLastPathComponent()
        var name = sourceURL.deletingPathExtension().lastPathComponent
        if let selection {
            name += " trim \(Int(selection.start.rounded()))-\(Int(selection.end.rounded()))s"
        }
        return folder.appendingPathComponent(name).appendingPathExtension("gif")
    }

    func saveURL(for sourceURL: URL, selection: TrimSelection) -> URL {
        let folder = sourceURL.deletingLastPathComponent()
        let name = sourceURL.deletingPathExtension().lastPathComponent
        let start = Int(selection.start.rounded())
        let end = Int(selection.end.rounded())
        return folder
            .appendingPathComponent("\(name) trim \(start)-\(end)s")
            .appendingPathExtension("mp4")
    }

    func temporaryURL(for sourceURL: URL) throws -> URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)
        let directory = support.appendingPathComponent("MediaDownloader/TrimExports", isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mp4")
    }

    private nonisolated static func formatTime(_ seconds: Double) -> String {
        String(format: "%.3f", seconds)
    }

    private func runProcess(executable: String, arguments: [String]) async throws {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            let stdout = Pipe()
            let stderr = Pipe()

            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            process.environment = DependencyChecker.processEnvironment
            process.standardOutput = stdout
            process.standardError = stderr

            process.terminationHandler = { process in
                let errorData = stderr.fileHandleForReading.readDataToEndOfFile()
                let error = String(data: errorData, encoding: .utf8) ?? ""

                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: TrimExportError.processFailed(error))
                }
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
