import Foundation

struct DownloadItem: Identifiable, Codable, Hashable {
    let id: UUID
    let sourceURL: String
    let title: String
    let filePath: String
    let thumbnailPath: String?
    let createdAt: Date
    /// Converted .gif for X GIF downloads. The MP4 at `filePath` is kept for preview and trimming.
    let gifPath: String?

    init(
        id: UUID = UUID(),
        sourceURL: String,
        title: String,
        filePath: String,
        thumbnailPath: String?,
        createdAt: Date,
        gifPath: String? = nil
    ) {
        self.id = id
        self.sourceURL = sourceURL
        self.title = title
        self.filePath = filePath
        self.thumbnailPath = thumbnailPath
        self.createdAt = createdAt
        self.gifPath = gifPath
    }

    /// The file to copy or reveal: the GIF when there is one, otherwise the video.
    var shareFilePath: String {
        if let gifPath, FileManager.default.fileExists(atPath: gifPath) {
            return gifPath
        }

        return filePath
    }

    var displayName: String {
        if !title.isEmpty {
            return title
        }

        return fileName
    }

    var fileName: String {
        URL(fileURLWithPath: filePath).lastPathComponent
    }

    var sourceName: String {
        guard let host = URLComponents(string: sourceURL)?.host else {
            return "Web"
        }

        let normalizedHost = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        let source = normalizedHost.split(separator: ".").first.map(String.init) ?? normalizedHost

        switch source.lowercased() {
        case "instagram":
            return "Instagram"
        case "youtube", "youtu":
            return "YouTube"
        case "tiktok":
            return "TikTok"
        case "x", "twitter":
            return "X"
        case "vimeo":
            return "Vimeo"
        default:
            return source.prefix(1).uppercased() + source.dropFirst()
        }
    }
}
