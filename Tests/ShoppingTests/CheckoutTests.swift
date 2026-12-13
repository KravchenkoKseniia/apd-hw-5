import XCTest
import CartDomain

final class CheckoutTests: XCTestCase {
    final class SpyStrategy: DiscountStrategy {
        let discount: (Int) -> Int
        private(set) var receivedSubtotals: [Int] = []
        init(_ discount: @escaping (Int) -> Int) { self.discount = discount }
        func discountCents(for subtotalCents: Int) -> Int {
            receivedSubtotals.append(subtotalCents)
            return discount(subtotalCents)
        }
    }

    func makeCart() throws -> Cart {
        var cart = Cart()
        let apple = Product(id: "a", name: "Apple", priceCents: 125)
        try cart.add(apple)
        try cart.add(apple)
        try cart.add(Product(id: "t", name: "Tea", priceCents: 340))
        return cart
    }

    func testStrategyIsAskedOnceWithSubtotal() throws {
        let tenPercent = SpyStrategy { $0 / 10 }
        XCTAssertEqual(try checkoutTotal(cart: makeCart(), strategy: tenPercent), 590 - 59)
        XCTAssertEqual(tenPercent.receivedSubtotals, [590])
    }

    func testBoundaryDiscountsAreAllowed() throws {
        XCTAssertEqual(try checkoutTotal(cart: makeCart(), strategy: SpyStrategy { _ in 0 }), 590)
        XCTAssertEqual(try checkoutTotal(cart: makeCart(), strategy: SpyStrategy { _ in 590 }), 0)
        XCTAssertEqual(try checkoutTotal(cart: Cart(), strategy: SpyStrategy { _ in 0 }), 0)
    }

    func testNegativeOrTooLargeDiscountThrows() throws {
        for discount in [-1, 591, Int.min, Int.max] {
            XCTAssertThrowsError(try checkoutTotal(cart: makeCart(), strategy: SpyStrategy { _ in discount }),
                                 "discount \(discount)") { error in
                XCTAssertEqual(error as? CheckoutError, .invalidDiscount)
            }
        }
    }

    func testCartOverflowPropagatesWithoutAskingStrategy() throws {
        var cart = Cart()
        try cart.add(Product(id: "big", name: "Big", priceCents: Int.max))
        try cart.add(Product(id: "one", name: "One", priceCents: 1))
        let strategy = SpyStrategy { _ in 0 }
        XCTAssertThrowsError(try checkoutTotal(cart: cart, strategy: strategy)) { error in
            XCTAssertEqual(error as? CartError, .overflow)
        }
        XCTAssertEqual(strategy.receivedSubtotals, [])
    }
}
