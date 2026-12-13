# Plan

## Module responsibilities

- **CartDomain**: domain logic: `Product`, `Cart` (add, remove, subtotal, validation), errors,
  and the discount strategy. Has no dependencies: it is the core set of business rules and must
  not change because of how data is loaded or how the UI looks.
- **CatalogData**: loads products from JSON through the `CatalogSource` protocol.
  `LocalCatalog` decodes in-memory data; `RemoteCatalog` calls an injected `fetch` closure
  (no real networking, easy to test). Depends only on `CartDomain`, because it returns
  `Product` values.
- **ShoppingApp**: presentation state for the UI. `Shop` receives a `CatalogSource` through its
  initializer, exposes `catalogState` (`idle` / `loading` / `loaded` / `failed`) and the `cart`,
  and delegates cart operations to `Cart`. Depends on `CartDomain` and `CatalogData`.

## Milestones

1. **Package.swift**: add the missing dependencies so the package builds.
2. **CartDomain**: cart behavior and validation.
3. **CatalogData**: local and remote catalog loading.
4. **ShoppingApp**: `Shop` state and cart operations.
5. **Bonus**: `checkoutTotal` with an injected discount strategy.
6. **AGENT_WORKLOG.md**: updated after each step, reviewed at the end.

Order follows the dependency direction: each module builds on one that is already done and tested.

## Acceptance checks

- `swift test` passes: the provided tests plus our own tests that cover every rule in
  `TASKS_AND_GRADES.md`, including edge cases.
- `swift package dump-package` shows exactly the required dependencies:
  `CartDomain` none, `CatalogData` → `CartDomain`, `ShoppingApp` → `CartDomain`, `CatalogData`.
- `README.md`, `PLAN.md` and `AGENT_WORKLOG.md` are filled in.
- Work is committed to a public GitHub repository; CI is green on the submitted commit SHA.
