import Foundation

enum VideoQuality: String, CaseIterable {
    case best
    case uhd2160
    case fhd1080
    case hd720

    static let `default` = VideoQuality.best

    var displayName: String {
        switch self {
        case .best:
            return "Best available"
        case .uhd2160:
            return "Up to 4K (2160p)"
        case .fhd1080:
            return "Up to 1080p"
        case .hd720:
            return "Up to 720p"
        }
    }

    /// Value for yt-dlp's `-S` format sorting. Resolution comes first so the
    /// highest (capped) resolution wins; H.264/AAC/MP4 are preferred among
    /// equal resolutions so QuickTime-friendly files are picked when available.
    var formatSort: String {
        let compatibility = "vcodec:h264,acodec:aac,ext:mp4:m4a"
        switch self {
        case .best:
            return "res,\(compatibility)"
        case .uhd2160:
            return "res:2160,\(compatibility)"
        case .fhd1080:
            return "res:1080,\(compatibility)"
        case .hd720:
            return "res:720,\(compatibility)"
        }
    }
}
