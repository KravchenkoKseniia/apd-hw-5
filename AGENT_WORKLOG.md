# Agent worklog

## Tools

- Claude Code (CLI, model Claude Opus 5.5), working as a pair: we discuss each step, the agent
  proposes and implements, I review and approve.
- Swift toolchain (`swift build`, `swift test`, `swift package dump-package`) for verification.

## Process note

The agent's first attempt implemented the whole assignment in one go. I rejected that approach,
asked it to discard everything (code, plan, worklog), and restarted step by step.

## Step 0: plan

- I described each module's responsibility in my own words; the agent refined the wording, and
  we wrote `PLAN.md` together (module responsibilities, milestones, acceptance checks).

## Step 1: Package.swift

- I identified the missing dependencies: `CatalogData → CartDomain`, `ShoppingApp → CatalogData`.
- Decision: own tests live in a separate `ShoppingTests` target, because graders replace the
  `ArchitectureTests` source and a name clash would break the build.
- Verified: `swift build` succeeds; `swift package dump-package` matches the required table.

## Step 2: CartDomain (add, remove, subtotal)

- We discussed the scenarios first. I listed the main cases; the agent added the edge cases
  (empty id/name, negative price, same id with different fields, overflow, unchanged cart
  on failure). I corrected my understanding of removal: at quantity 1 the line disappears;
  only a later removal of the same id throws `unknownProduct`.
- Agent wrote tests first, confirmed they failed on the stubs, then implemented.
- Decisions:
  - All checks run before `lines` is modified, so failures leave the cart unchanged.
  - Overflow detection uses `addingReportingOverflow` / `multipliedReportingOverflow`.
  - After a full removal, the id may be reused by a different product (the conflict rule
    applies only to products currently "in the cart").
  - The `add` quantity-overflow branch cannot be tested through the public API (it would need
    ~2^63 adds), so it is covered by code review only.
- I reviewed the code; I removed the doc comments the agent had added.
- Verified: `swift test` passes 14 own tests (`CartAddTests`, `CartRemoveTests`,
  `CartSubtotalTests`) and `PublicTests.testAddingSameProductIncrementsQuantity`.

## Step 3: Bonus (checkoutTotal)

- I defined the valid discount range (no negative values, nothing above the subtotal); the agent
  added the boundaries (0 and exactly the subtotal are valid) and the order of operations
  (subtotal first, so cart overflow propagates and the strategy is never asked).
- Agent implemented `checkoutTotal` and `CheckoutTests` with a recording `SpyStrategy` that
  checks the strategy is called exactly once with the subtotal.
- I reviewed the code and removed all comments from the tests.
- Verified: `swift test` passes 18 own tests.

## Step 4: CatalogData

- I proposed a shared decoding function to avoid duplication between the two catalogs; the
  agent made it a file-private helper.
- Decision: no validation in `CatalogData`; invalid products are returned as decoded, and
  `Cart.add` rejects them. Validation rules stay in one place (`CartDomain`).
- Agent wrote `CatalogTests` (order, empty array, no validation, five malformed-JSON cases,
  fetch called exactly once per load, transport and decoding errors propagate). The tests
  failed on the stubs (15 errors) and passed after implementation.
- I reviewed the code.
- Verified: `swift test` passes 25 own tests.

## Step 5: ShoppingApp

- We discussed why `reload()` sets `.loading` first: the method is synchronous, so the UI never
  sees `.loading`; only the injected source can observe it during `load()`. We also agreed
  that in `.failed` state `add` throws `unknownProduct`, while `remove` still works because it
  goes straight to the cart.
- Agent implemented `Shop` and wrote `ShopTests` with a `SpySource` (queued results, call
  counter, `onLoad` hook to read the state during loading). The tests failed on the stubs
  (22 errors) and passed after implementation.
- I reviewed the code.
- Verified: `swift test` passes 36 own tests and both provided `PublicTests`.

## Step 6: Discount in the demo UI

- I ran `swift run ShopDemo` and noticed the provided UI had no way to apply a discount.
- Decision: add it only to `ShopDemo` (not graded), leaving the three graded modules untouched.
  Concrete strategies `NoDiscount` and `PercentDiscount` are private to `ShopDemo`, so
  `CartDomain` keeps only the protocol.
- `PercentDiscount` divides before multiplying to avoid `Int` overflow on large subtotals while
  keeping cents (590 → discount 59).
- Verified: `swift build` without warnings, `swift test` still green.

## Manual verification

- I ran `swift run ShopDemo` and checked: initial "Catalog not loaded"; reload shows Apple and
  Tea; Add / Remove one update the cart and the subtotal; the 10% discount toggle changes Total
  (590 → 531; after removing one Apple: 465 → 419).
