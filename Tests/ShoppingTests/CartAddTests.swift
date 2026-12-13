import XCTest
import CartDomain

final class CartAddTests: XCTestCase {
    let apple = Product(id: "a", name: "Apple", priceCents: 125)
    let tea = Product(id: "t", name: "Tea", priceCents: 340)

    func testNewProductsAreAppendedInOrder() throws {
        var cart = Cart()
        try cart.add(apple)
        try cart.add(tea)
        XCTAssertEqual(cart.lines, [CartLine(product: apple, quantity: 1),
                                    CartLine(product: tea, quantity: 1)])
    }

    func testIdenticalProductIncrementsQuantity() throws {
        var cart = Cart()
        try cart.add(apple)
        try cart.add(tea)
        try cart.add(apple)
        XCTAssertEqual(cart.lines, [CartLine(product: apple, quantity: 2),
                                    CartLine(product: tea, quantity: 1)])
    }

    func testInvalidProductsThrowAndLeaveCartUnchanged() throws {
        var cart = Cart()
        try cart.add(apple)
        let before = cart.lines
        let invalid = [
            Product(id: "", name: "Empty id", priceCents: 1),
            Product(id: "x", name: "", priceCents: 1),
            Product(id: "x", name: "Negative", priceCents: -1),
            Product(id: "a", name: "Apple", priceCents: 999),  // same id, different price
            Product(id: "a", name: "Green apple", priceCents: 125), // same id, different name
        ]
        for product in invalid {
            XCTAssertThrowsError(try cart.add(product), "\(product)") { error in
                XCTAssertEqual(error as? CartError, .invalidProduct)
            }
            XCTAssertEqual(cart.lines, before, "cart changed after \(product)")
        }
    }

    func testWhitespaceNameAndZeroPriceAreAllowed() throws {
        var cart = Cart()
        let product = Product(id: "w", name: "   ", priceCents: 0)
        try cart.add(product)
        XCTAssertEqual(cart.lines, [CartLine(product: product, quantity: 1)])
    }
}
