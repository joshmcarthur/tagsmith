import CoreNFC
import XCTest
@testable import TagSmith

final class NFCPayloadTests: XCTestCase {
    private let url = URL(string: "https://wild-steps.example.com/tag/ABCDE")!

    func testMessageRoundTripsTheURL() throws {
        let message = try XCTUnwrap(NFCTagWriter.message(for: url))
        XCTAssertTrue(NFCTagWriter.matches(message, url))
    }

    func testMismatchedURLDoesNotMatch() throws {
        let message = try XCTUnwrap(NFCTagWriter.message(for: url))
        XCTAssertFalse(NFCTagWriter.matches(message, URL(string: "https://wild-steps.example.com/tag/ZZZZZ")!))
    }

    func testEmptyOrNonURIMessagesDoNotMatch() {
        XCTAssertFalse(NFCTagWriter.matches(nil, url))
        let text = NFCNDEFPayload.wellKnownTypeTextPayload(string: "hello", locale: Locale(identifier: "en"))!
        XCTAssertFalse(NFCTagWriter.matches(NFCNDEFMessage(records: [text]), url))
    }
}
