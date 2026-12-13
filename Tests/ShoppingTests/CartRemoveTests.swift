import XCTest
import CartDomain

final class CartRemoveTests: XCTestCase {
    let apple = Product(id: "a", name: "Apple", priceCents: 125)
    let tea = Product(id: "t", name: "Tea", priceCents: 340)

    func testRemoveDecrementsQuantity() throws {
        var cart = Cart()
        try cart.add(apple)
        try cart.add(apple)
        try cart.remove(id: "a")
        XCTAssertEqual(cart.lines, [CartLine(product: apple, quantity: 1)])
    }

    func testRemovingLastUnitRemovesLine() throws {
        var cart = Cart()
        try cart.add(apple)
        try cart.add(tea)
        try cart.remove(id: "a")
        XCTAssertEqual(cart.lines, [CartLine(product: tea, quantity: 1)])
    }

    func testRemovingUnknownIdThrowsAndLeavesCartUnchanged() throws {
        var cart = Cart()
        XCTAssertThrowsError(try cart.remove(id: "a")) { error in
            XCTAssertEqual(error as? CartError, .unknownProduct)
        }
        try cart.add(apple)
        try cart.add(tea)
        try cart.remove(id: "a")
        let before = cart.lines
        for id in ["a", "zzz", ""] {
            XCTAssertThrowsError(try cart.remove(id: id), id) { error in
                XCTAssertEqual(error as? CartError, .unknownProduct)
            }
            XCTAssertEqual(cart.lines, before)
        }
    }

    func testReAddedProductGoesToEnd() throws {
        var cart = Cart()
        try cart.add(apple)
        try cart.add(tea)
        try cart.remove(id: "a")
        try cart.add(apple)
        XCTAssertEqual(cart.lines, [CartLine(product: tea, quantity: 1),
                                    CartLine(product: apple, quantity: 1)])
    }

    func testIdCanBeReusedAfterFullRemoval() throws {
        var cart = Cart()
        try cart.add(apple)
        try cart.remove(id: "a")
        let greenApple = Product(id: "a", name: "Green apple", priceCents: 99)
        try cart.add(greenApple)
        XCTAssertEqual(cart.lines, [CartLine(product: greenApple, quantity: 1)])
    }
}
