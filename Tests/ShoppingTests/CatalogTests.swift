import XCTest
import CartDomain
import CatalogData

final class CatalogTests: XCTestCase {
    struct TransportError: Error {}

    let json = Data("""
    [{"id":"t","name":"Tea","priceCents":340},
     {"id":"a","name":"Apple","priceCents":125}]
    """.utf8)
    let expected = [Product(id: "t", name: "Tea", priceCents: 340),
                    Product(id: "a", name: "Apple", priceCents: 125)]

    func testLocalDecodesProductsInArrayOrder() throws {
        XCTAssertEqual(try LocalCatalog(data: json).load(), expected)
    }

    func testLocalDecodesEmptyArray() throws {
        XCTAssertEqual(try LocalCatalog(data: Data("[]".utf8)).load(), [])
    }

    func testLocalDoesNotValidateProducts() throws {
        let data = Data(#"[{"id":"","name":"","priceCents":-5}]"#.utf8)
        XCTAssertEqual(try LocalCatalog(data: data).load(), [Product(id: "", name: "", priceCents: -5)])
    }

    func testLocalMalformedJSONThrowsDecodingError() {
        let malformed = [
            "not json",
            #"{"id":"a","name":"Apple","priceCents":125}"#,
            #"[{"id":"a","title":"Apple","priceCents":125}]"#,
            #"[{"id":"a","name":"Apple","price_cents":125}]"#,
            #"[{"id":"a","name":"Apple","priceCents":"125"}]"#,
        ]
        for raw in malformed {
            XCTAssertThrowsError(try LocalCatalog(data: Data(raw.utf8)).load(), raw) { error in
                XCTAssertTrue(error is DecodingError, "\(raw): \(error)")
            }
        }
    }

    func testRemoteCallsFetchExactlyOncePerLoad() throws {
        var calls = 0
        let catalog = RemoteCatalog {
            calls += 1
            return self.json
        }
        XCTAssertEqual(calls, 0)
        XCTAssertEqual(try catalog.load(), expected)
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(try catalog.load(), expected)
        XCTAssertEqual(calls, 2)
    }

    func testRemoteTransportErrorPropagates() {
        var calls = 0
        let catalog = RemoteCatalog {
            calls += 1
            throw TransportError()
        }
        XCTAssertThrowsError(try catalog.load()) { error in
            XCTAssertTrue(error is TransportError)
        }
        XCTAssertEqual(calls, 1)
    }

    func testRemoteDecodingErrorPropagates() {
        var calls = 0
        let catalog = RemoteCatalog {
            calls += 1
            return Data("not json".utf8)
        }
        XCTAssertThrowsError(try catalog.load()) { error in
            XCTAssertTrue(error is DecodingError)
        }
        XCTAssertEqual(calls, 1)
    }
}
