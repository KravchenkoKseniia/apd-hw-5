import XCTest
import CartDomain
import CatalogData
import ShoppingApp

final class ShopTests: XCTestCase {
    struct LoadError: Error {}

    final class SpySource: CatalogSource {
        private var results: [Result<[Product], Error>]
        private(set) var calls = 0
        var onLoad: (() -> Void)?

        init(_ results: [Result<[Product], Error>]) { self.results = results }

        func load() throws -> [Product] {
            calls += 1
            onLoad?()
            return try results.removeFirst().get()
        }
    }

    let apple = Product(id: "a", name: "Apple", priceCents: 125)
    let tea = Product(id: "t", name: "Tea", priceCents: 340)

    func testInitialStateIsIdleWithEmptyCart() {
        let source = SpySource([])
        let shop = Shop(source: source)
        XCTAssertEqual(shop.catalogState, .idle)
        XCTAssertEqual(shop.cart.lines, [])
        XCTAssertEqual(source.calls, 0)
    }

    func testReloadLoadsProductsFromInjectedSourceOnce() {
        let source = SpySource([.success([apple, tea])])
        let shop = Shop(source: source)
        shop.reload()
        XCTAssertEqual(shop.catalogState, .loaded([apple, tea]))
        XCTAssertEqual(source.calls, 1)
    }

    func testLoadingIsObservableInsideSource() {
        let source = SpySource([.success([apple])])
        let shop = Shop(source: source)
        var stateDuringLoad: CatalogState?
        source.onLoad = { [unowned shop] in stateDuringLoad = shop.catalogState }
        shop.reload()
        XCTAssertEqual(stateDuringLoad, .loading)
    }

    func testEmptyCatalogIsLoaded() {
        let shop = Shop(source: SpySource([.success([])]))
        shop.reload()
        XCTAssertEqual(shop.catalogState, .loaded([]))
    }

    func testSourceFailureSetsFailed() {
        let shop = Shop(source: SpySource([.failure(LoadError())]))
        shop.reload()
        XCTAssertEqual(shop.catalogState, .failed)
    }

    func testEachReloadCallsSourceAgainAndReplacesState() {
        let source = SpySource([.success([apple]), .failure(LoadError()), .success([tea])])
        let shop = Shop(source: source)
        shop.reload()
        XCTAssertEqual(shop.catalogState, .loaded([apple]))
        shop.reload()
        XCTAssertEqual(shop.catalogState, .failed)
        shop.reload()
        XCTAssertEqual(shop.catalogState, .loaded([tea]))
        XCTAssertEqual(source.calls, 3)
    }

    func testAddAndRemoveUpdateCartThroughShop() throws {
        let shop = Shop(source: SpySource([.success([apple, tea])]))
        shop.reload()
        try shop.add(id: "a")
        try shop.add(id: "a")
        try shop.add(id: "t")
        XCTAssertEqual(shop.cart.lines, [CartLine(product: apple, quantity: 2),
                                         CartLine(product: tea, quantity: 1)])
        try shop.remove(id: "a")
        XCTAssertEqual(try shop.cart.subtotalCents(), 125 + 340)
    }

    func testAddUsesFirstProductWithMatchingId() throws {
        let otherApple = Product(id: "a", name: "Other apple", priceCents: 1)
        let shop = Shop(source: SpySource([.success([apple, otherApple])]))
        shop.reload()
        try shop.add(id: "a")
        XCTAssertEqual(shop.cart.lines, [CartLine(product: apple, quantity: 1)])
    }

    func testAddThrowsUnknownProductWhenNotLoadedOrMissing() {
        let idle = Shop(source: SpySource([]))
        XCTAssertThrowsError(try idle.add(id: "a")) { XCTAssertEqual($0 as? CartError, .unknownProduct) }

        let failed = Shop(source: SpySource([.failure(LoadError())]))
        failed.reload()
        XCTAssertThrowsError(try failed.add(id: "a")) { XCTAssertEqual($0 as? CartError, .unknownProduct) }

        let loaded = Shop(source: SpySource([.success([apple])]))
        loaded.reload()
        XCTAssertThrowsError(try loaded.add(id: "missing")) { XCTAssertEqual($0 as? CartError, .unknownProduct) }
        XCTAssertEqual(loaded.cart.lines, [])
    }

    func testReloadKeepsCartAndRemoveWorksInFailedState() throws {
        let shop = Shop(source: SpySource([.success([apple]), .failure(LoadError())]))
        shop.reload()
        try shop.add(id: "a")
        try shop.add(id: "a")
        shop.reload()
        XCTAssertEqual(shop.catalogState, .failed)
        XCTAssertEqual(shop.cart.lines, [CartLine(product: apple, quantity: 2)])
        XCTAssertThrowsError(try shop.add(id: "a")) { XCTAssertEqual($0 as? CartError, .unknownProduct) }
        try shop.remove(id: "a")
        XCTAssertEqual(shop.cart.lines, [CartLine(product: apple, quantity: 1)])
    }

    func testCartErrorsPropagateThroughShopAndLeaveCartUnchanged() throws {
        let invalid = Product(id: "bad", name: "", priceCents: 1)
        let shop = Shop(source: SpySource([.success([apple, invalid])]))
        shop.reload()
        try shop.add(id: "a")
        XCTAssertThrowsError(try shop.add(id: "bad")) { XCTAssertEqual($0 as? CartError, .invalidProduct) }
        XCTAssertThrowsError(try shop.remove(id: "zzz")) { XCTAssertEqual($0 as? CartError, .unknownProduct) }
        XCTAssertEqual(shop.cart.lines, [CartLine(product: apple, quantity: 1)])
    }
}
