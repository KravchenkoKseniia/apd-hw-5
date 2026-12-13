import XCTest
import CartDomain

final class CartSubtotalTests: XCTestCase {
    let apple = Product(id: "a", name: "Apple", priceCents: 125)
    let tea = Product(id: "t", name: "Tea", priceCents: 340)

    func testEmptyCartSubtotalIsZero() throws {
        XCTAssertEqual(try Cart().subtotalCents(), 0)
    }

    func testSubtotalIsSumOfQuantityTimesPrice() throws {
        var cart = Cart()
        try cart.add(apple)
        try cart.add(apple)
        try cart.add(tea)
        XCTAssertEqual(try cart.subtotalCents(), 2 * 125 + 340)
        try cart.remove(id: "a")
        XCTAssertEqual(try cart.subtotalCents(), 125 + 340)
    }

    func testSubtotalUpToIntMaxIsFine() throws {
        var cart = Cart()
        try cart.add(Product(id: "big", name: "Big", priceCents: Int.max))
        XCTAssertEqual(try cart.subtotalCents(), Int.max)
    }

    // Overflow place 1: price × quantity of a single line.
    func testMultiplicationOverflowThrows() throws {
        var cart = Cart()
        let half = Product(id: "h", name: "Half", priceCents: Int.max / 2 + 1)
        try cart.add(half)
        try cart.add(half)
        XCTAssertThrowsError(try cart.subtotalCents()) { error in
            XCTAssertEqual(error as? CartError, .overflow)
        }
    }

    func testAdditionOverflowThrows() throws {
        var cart = Cart()
        try cart.add(Product(id: "big", name: "Big", priceCents: Int.max))
        try cart.add(Product(id: "one", name: "One", priceCents: 1))
        XCTAssertThrowsError(try cart.subtotalCents()) { error in
            XCTAssertEqual(error as? CartError, .overflow)
        }
    }
}
