# GS-PAY — Unit Testing Documentation

Assignment: write a unit test for a simple feature of the Final Project Flutter app, following the Arrange - Act - Assert pattern.

## 1. Chosen feature

**Automatic ingredient deduction when a menu item is sold.**

In GS-PAY every menu item (Product) has a recipe: a list of ingredients and the quantity needed per serving.
When a cashier sells a menu item, the app must:

1. check that every ingredient is available,
2. reduce the stock of each ingredient according to the recipe,
3. calculate subtotal, 11% tax (PPN), and total,
4. restore the stock if the owner rejects a bank transfer payment.

This logic is important because a bug here means wrong stock numbers and wrong money.

## 2. Testable logic (isolated)

| Logic | Location | Why it is easy to test |
|---|---|---|
| `Availability.servingsLeft(product)` | `lib/data/inventory.dart` | Pure function, no UI, no I/O |
| `ShopRepository.placeOrder(...)` | `lib/data/shop_repository.dart` | In-memory, no network or database |
| `ShopRepository.reviewTransfer(...)` | `lib/data/shop_repository.dart` | Same repository, no UI |
| `rupiah`, `parseQty`, `formatQty` (extra) | `lib/core/utils/formatters.dart` | Pure string functions |

No widgets are needed, so plain `test()` is used instead of `testWidgets()`.

## 3. Test environment

- Package: `flutter_test` (already in `pubspec.yaml`):
  ```yaml
  dev_dependencies:
    flutter_test:
      sdk: flutter
  ```
- Folder: `test/`
- Files:
  - `test/stock_deduction_test.dart` — main test (stock deduction)
  - `test/formatters_test.dart` — extra test (formatting helpers)
- The default `test/widget_test.dart` must be deleted because it still references `MyApp`.

Run:

```bash
flutter test                                   # all tests
flutter test test/stock_deduction_test.dart    # one file
```

## 4. Test data (fixture)

| Item | Value |
|---|---|
| Coffee Beans (stock id 1) | 100 g, minimum 20 g |
| Milk (stock id 2) | 1000 ml, minimum 200 ml |
| Latte (product id 10) | Rp 30.000, recipe: 18 g beans + 200 ml milk |
| Mineral Water (product id 11) | Rp 8.000, no recipe (stock not tracked) |

## 5. Test cases

### 5.1 `Availability.servingsLeft`

| # | Test | Expected |
|---|---|---|
| 1 | Beans 100/18 = 5, milk 1000/200 = 5 | 5 servings (limited by the scarcest ingredient) |
| 2 | 36 g beans already reserved in the cart | (100 - 36)/18 = 3 servings |
| 3 | Product without recipe | `null` |
| 4 | Ingredient missing from stock | 0 |

### 5.2 `ShopRepository.placeOrder`

| # | Test | Expected |
|---|---|---|
| 1 | Sell 2 Lattes, pay cash Rp 100.000 | Beans 100 -> 64, milk 1000 -> 600; subtotal 60.000, tax 6.600, total 66.600, change 33.400; status `paid`; 2 sale movements (-36 and -400) |
| 2 | Sell 3 Mineral Water (no recipe) | Stock unchanged, no movements |
| 3 | Sell 6 Lattes (needs 108 g beans, only 100 g) | `InsufficientStockException`; stock unchanged; no order saved |
| 4 | Cash received Rp 10.000 for a Rp 33.300 total | `ArgumentError`; stock unchanged |

### 5.3 `ShopRepository.reviewTransfer`

| # | Test | Expected |
|---|---|---|
| 1 | Reject a pending transfer (2 Lattes) | Status `rejected`, not counted as sale; stock back to 100 g / 1000 ml; 2 `saleVoid` movements |
| 2 | Approve a pending transfer | Status `verified`, counted as sale; stock stays deducted (64 g) |
| 3 | Review an already-paid cash order | `StateError` (only pending transfers can be reviewed) |

### 5.4 Formatters (extra)

- `rupiah(1250000)` -> `Rp 1.250.000`, negatives keep the sign in front.
- `parseQty` accepts `2500`, `1,5`, `1.5`, `1.000`, `1.000,5`; returns `null` for empty or invalid text.
- `formatQty` drops trailing zeros and uses comma decimals; `formatSignedQty` adds `+` only for positive values.

## 6. Arrange - Act - Assert example

```dart
test('deducts ingredients per recipe and computes 11% tax', () async {
  // Arrange: repository with beans 100 g, milk 1000 ml and the Latte recipe
  final repo = newRepo();

  // Act: sell 2 lattes, paid cash
  final order = await repo.placeOrder(
    items: {10: 2},
    orderType: OrderType.dineIn,
    method: PaymentMethod.cash,
    cashierName: 'Rifa',
    cashReceived: 100000,
  );

  // Assert
  expect(qtyOf(repo, 1), 64);     // 100 - 2 * 18
  expect(qtyOf(repo, 2), 600);    // 1000 - 2 * 200
  expect(order.total, 66600);     // 60.000 + 11% tax
});
```

## 7. Expected result

All tests should pass:

```
00:02 +18: All tests passed!
```

(Total: 11 tests in `stock_deduction_test.dart` + 7 in `formatters_test.dart`. If the count differs slightly, that is fine as long as all pass.)

If a test fails, read the "Expected / Actual" lines in the output. Either the expectation in the test is wrong, or the app logic has a bug.

## 8. Notes

- Tests only touch the in-memory `ShopRepository`, so they are fast and need no database or backend.
- When the Next.js + PostgreSQL backend is added, these tests keep protecting the business rules: keep them against `InMemoryShopRepository` and add a separate integration test suite for the API.
