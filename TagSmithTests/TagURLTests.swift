import XCTest
@testable import TagSmith

final class TagURLTests: XCTestCase {
    func testAcceptsLowercaseHTTPSWithoutWarnings() throws {
        let tagURL = try XCTUnwrap(TagURL(scanned: "https://example.com/tag/ABCDE"))
        XCTAssertEqual(tagURL.string, "https://example.com/tag/ABCDE")
        XCTAssertEqual(tagURL.warnings, [])
    }

    func testTrimsWhitespace() throws {
        let tagURL = try XCTUnwrap(TagURL(scanned: " https://example.com/tag/ABCDE\n"))
        XCTAssertEqual(tagURL.string, "https://example.com/tag/ABCDE")
    }

    func testWarnsWhenSchemeAndHostAreUppercase() throws {
        // The shape of the old all-uppercase QR codes that Android cameras showed as plain text.
        let tagURL = try XCTUnwrap(TagURL(scanned: "HTTPS://EXAMPLE.COM/TAG/ABCDE"))
        XCTAssertEqual(tagURL.warnings.count, 2)
    }

    func testWarnsOnPlainHTTP() throws {
        let tagURL = try XCTUnwrap(TagURL(scanned: "http://example.com/x"))
        XCTAssertEqual(tagURL.warnings, ["The scheme is not https."])
    }

    func testRejectsOtherSchemesAndHostlessText() {
        XCTAssertNil(TagURL(scanned: "WIFI:T:WPA;S:net;P:pw;;"))
        XCTAssertNil(TagURL(scanned: "ftp://example.com/x"))
        XCTAssertNil(TagURL(scanned: "https://"))
        XCTAssertNil(TagURL(scanned: "just some text"))
    }
}

final class URLCheckResultTests: XCTestCase {
    func testOnlyTwoHundredsPass() {
        func result(_ code: Int?) -> URLCheckResult {
            URLCheckResult(statusCode: code, finalURL: nil, errorDescription: nil)
        }
        XCTAssertTrue(result(200).passed)
        XCTAssertTrue(result(204).passed)
        XCTAssertFalse(result(301).passed)
        XCTAssertFalse(result(404).passed)
        XCTAssertFalse(result(nil).passed)
    }
}
