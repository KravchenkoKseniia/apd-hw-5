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
