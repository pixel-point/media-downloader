@testable import MediaDownloader
import XCTest

final class PreferencesStoreTests: XCTestCase {
    func testDefaultDownloadFolderIsSystemDownloadsFolder() {
        let suiteName = "PreferencesStoreTests.default.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PreferencesStore(defaults: defaults)
        let expected = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads", isDirectory: true)

        XCTAssertEqual(store.downloadFolder.standardizedFileURL.path, expected.standardizedFileURL.path)
        XCTAssertFalse(store.downloadFolder.lastPathComponent == "Media Downloader")
    }

    func testCustomDownloadFolderPersists() {
        let suiteName = "PreferencesStoreTests.custom.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PreferencesStore(defaults: defaults)
        let customURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("MediaDownloaderCustom", isDirectory: true)

        store.downloadFolder = customURL

        XCTAssertEqual(store.downloadFolder.standardizedFileURL.path, customURL.standardizedFileURL.path)
    }

    func testDefaultVideoQualityIsBest() {
        let suiteName = "PreferencesStoreTests.quality.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PreferencesStore(defaults: defaults)

        XCTAssertEqual(store.videoQuality, .best)
    }

    func testVideoQualityPersists() {
        let suiteName = "PreferencesStoreTests.qualityPersist.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PreferencesStore(defaults: defaults)
        store.videoQuality = .hd720

        XCTAssertEqual(store.videoQuality, .hd720)
        XCTAssertEqual(PreferencesStore(defaults: defaults).videoQuality, .hd720)
    }

    func testUnknownVideoQualityFallsBackToDefault() {
        let suiteName = "PreferencesStoreTests.qualityUnknown.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set("mystery", forKey: "videoQuality")

        XCTAssertEqual(PreferencesStore(defaults: defaults).videoQuality, .default)
    }

    func testVideoQualityFormatSortPrefersResolutionFirst() {
        XCTAssertEqual(VideoQuality.best.formatSort, "res,vcodec:h264,acodec:aac,ext:mp4:m4a")
        XCTAssertEqual(VideoQuality.fhd1080.formatSort, "res:1080,vcodec:h264,acodec:aac,ext:mp4:m4a")
        XCTAssertEqual(VideoQuality.allCases.count, Set(VideoQuality.allCases.map(\.displayName)).count)
    }
}
