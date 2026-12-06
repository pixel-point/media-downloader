@testable import MediaDownloader
import XCTest

final class GIFExportTests: XCTestCase {
    func testDetectsXAnimatedGIF() {
        let line = MediaDownloaderService.metadataPrefix + "Twitter\thttps://video.twimg.com/tweet_video/GabcDEF123.mp4"
        XCTAssertTrue(MediaDownloaderService.isAnimatedGIF(metadataLine: line))
    }

    func testIgnoresRegularXVideo() {
        let line = MediaDownloaderService.metadataPrefix
            + "Twitter\thttps://video.twimg.com/ext_tw_video/123/pu/vid/avc1/1280x720/abc.mp4"
        XCTAssertFalse(MediaDownloaderService.isAnimatedGIF(metadataLine: line))
    }

    func testIgnoresOtherSites() {
        let line = MediaDownloaderService.metadataPrefix + "Youtube\thttps://example.com/tweet_video/x.mp4"
        XCTAssertFalse(MediaDownloaderService.isAnimatedGIF(metadataLine: line))
    }

    func testIgnoresMalformedLine() {
        XCTAssertFalse(MediaDownloaderService.isAnimatedGIF(metadataLine: MediaDownloaderService.metadataPrefix + "Twitter"))
    }

    func testGIFArgumentsProduceLoopingSilentGIF() {
        let source = URL(fileURLWithPath: "/tmp/source.mp4")
        let output = URL(fileURLWithPath: "/tmp/source.gif")
        let arguments = TrimExportService.gifArguments(sourceURL: source, selection: nil, outputURL: output)

        XCTAssertEqual(arguments.first, "ffmpeg")
        XCTAssertFalse(arguments.contains("-ss"))
        XCTAssertTrue(arguments.contains("-an"))
        XCTAssertTrue(arguments.contains { $0.contains("palettegen") && $0.contains("paletteuse") })
        XCTAssertEqual(Array(arguments.suffix(3)), ["-loop", "0", output.path])
    }

    func testGIFArgumentsHonorTrimSelection() {
        let arguments = TrimExportService.gifArguments(
            sourceURL: URL(fileURLWithPath: "/tmp/source.mp4"),
            selection: TrimSelection(start: 1.5, end: 3.0),
            outputURL: URL(fileURLWithPath: "/tmp/out.gif")
        )

        let ssIndex = arguments.firstIndex(of: "-ss")
        XCTAssertNotNil(ssIndex)
        XCTAssertEqual(ssIndex.map { arguments[$0 + 1] }, "1.500")
        XCTAssertEqual(arguments.firstIndex(of: "-t").map { arguments[$0 + 1] }, "1.500")
    }
}
