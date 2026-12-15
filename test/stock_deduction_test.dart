import 'package:flutter_test/flutter_test.dart';
import 'package:gs_pay/data/inventory.dart';
import 'package:gs_pay/data/models/order.dart';
import 'package:gs_pay/data/models/product.dart';
import 'package:gs_pay/data/models/stock.dart';
import 'package:gs_pay/data/shop_repository.dart';

/// Feature under test: automatic ingredient deduction when a menu item is sold.
///
/// Logic under test:
///  - Availability.servingsLeft()      (pure function)
///  - ShopRepository.placeOrder()      (recipe-based stock deduction + tax)
///  - ShopRepository.reviewTransfer()  (rejecting a transfer restores stock)
void main() {
  // Fixture: 1 Latte = 18 g beans + 200 ml milk, Rp 30.000
  const beans = StockItem(
    id: 1,
    name: 'Coffee Beans',
    unit: 'g',
    quantity: 100,
    minQuantity: 20,
  );
  const milk = StockItem(
    id: 2,
    name: 'Milk',
    unit: 'ml',
    quantity: 1000,
    minQuantity: 200,
  );
  const latte = Product(
    id: 10,
    name: 'Latte',
    category: 'Coffee',
    price: 30000,
    recipe: [
      RecipeLine(stockItemId: 1, quantity: 18),
      RecipeLine(stockItemId: 2, quantity: 200),
    ],
  );
  const water = Product(
    id: 11,
    name: 'Mineral Water',
    category: 'Drinks',
    price: 8000,
  ); // no recipe -> stock not tracked

  ShopRepository newRepo() => ShopRepository(
        initial: const ShopSnapshot(
          products: [latte, water],
          stockItems: [beans, milk],
        ),
      );

  double qtyOf(ShopRepository repo, int stockId) =>
      repo.current.stockItems.firstWhere((s) => s.id == stockId).quantity;

  group('Availability.servingsLeft', () {
    test('is limited by the scarcest ingredient', () {
      // Arrange
      final availability = Availability({1: beans, 2: milk});

      // Act
      final servings = availability.servingsLeft(latte);

      // Assert: beans 100/18 = 5.55 -> 5, milk 1000/200 = 5 -> 5
      expect(servings, 5);
    });

    test('subtracts reserved stock (items already in the cart)', () {
      final availability = Availability({1: beans, 2: milk}, {1: 36});

      // beans (100 - 36) / 18 = 3.55 -> 3
      expect(availability.servingsLeft(latte), 3);
    });

    test('returns null when the product has no recipe', () {
      final availability = Availability({1: beans, 2: milk});

      expect(availability.servingsLeft(water), isNull);
    });

    test('returns 0 when an ingredient is missing from stock', () {
      final availability = Availability({1: beans}); // milk not present

      expect(availability.servingsLeft(latte), 0);
    });
  });

  group('ShopRepository.placeOrder', () {
    test('deducts ingredients per recipe and computes 11% tax', () async {
      // Arrange
      final repo = newRepo();

      // Act: 2 lattes, paid cash
      final order = await repo.placeOrder(
        items: {10: 2},
        orderType: OrderType.dineIn,
        method: PaymentMethod.cash,
        cashierName: 'Rifa',
        cashReceived: 100000,
      );

      // Assert: stock
      expect(qtyOf(repo, 1), 64); // 100 - 2 * 18
      expect(qtyOf(repo, 2), 600); // 1000 - 2 * 200

      // Assert: money (int Rupiah)
      expect(order.subtotal, 60000);
      expect(order.tax, 6600);
      expect(order.total, 66600);
      expect(order.change, 33400);
      expect(order.status, PaymentStatus.paid);

      // Assert: one sale movement per ingredient
      final sales = repo.current.movements
          .where((m) => m.type == MovementType.sale)
          .toList();
      expect(sales.length, 2);
      expect(sales.map((m) => m.quantityChange).toSet(), {-36.0, -400.0});
    });

    test('does not touch stock for a product without recipe', () async {
      final repo = newRepo();

      await repo.placeOrder(
        items: {11: 3},
        orderType: OrderType.takeAway,
        method: PaymentMethod.cash,
        cashierName: 'Rifa',
        cashReceived: 50000,
      );

      expect(qtyOf(repo, 1), 100);
      expect(qtyOf(repo, 2), 1000);
      expect(repo.current.movements, isEmpty);
    });

    test('throws InsufficientStockException and leaves stock unchanged',
        () async {
      final repo = newRepo();

      // 6 lattes need 108 g beans but only 100 g exist
      await expectLater(
        repo.placeOrder(
          items: {10: 6},
          orderType: OrderType.dineIn,
          method: PaymentMethod.transfer,
          cashierName: 'Rifa',
        ),
        throwsA(isA<InsufficientStockException>()),
      );

      expect(qtyOf(repo, 1), 100);
      expect(qtyOf(repo, 2), 1000);
      expect(repo.current.orders, isEmpty);
    });

    test('rejects cash payment smaller than the total', () async {
      final repo = newRepo();

      await expectLater(
        repo.placeOrder(
          items: {10: 1},
          orderType: OrderType.dineIn,
          method: PaymentMethod.cash,
          cashierName: 'Rifa',
          cashReceived: 10000, // total is 33.300
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(qtyOf(repo, 1), 100);
    });
  });

  group('ShopRepository.reviewTransfer', () {
    test('rejecting a transfer restores the deducted ingredients', () async {
      // Arrange: transfer order stays "pending" and already consumed stock
      final repo = newRepo();
      final order = await repo.placeOrder(
        items: {10: 2},
        orderType: OrderType.dineIn,
        method: PaymentMethod.transfer,
        cashierName: 'Rifa',
      );
      expect(order.status, PaymentStatus.pending);
      expect(qtyOf(repo, 1), 64);

      // Act
      final reviewed = await repo.reviewTransfer(
        orderId: order.id,
        approve: false,
        actor: 'Owner',
      );

      // Assert
      expect(reviewed.status, PaymentStatus.rejected);
      expect(reviewed.status.countsAsSale, isFalse);
      expect(qtyOf(repo, 1), 100);
      expect(qtyOf(repo, 2), 1000);
      expect(
        repo.current.movements.where((m) => m.type == MovementType.saleVoid),
        hasLength(2),
      );
    });

    test('approving a transfer keeps stock deducted', () async {
      final repo = newRepo();
      final order = await repo.placeOrder(
        items: {10: 2},
        orderType: OrderType.dineIn,
        method: PaymentMethod.transfer,
        cashierName: 'Rifa',
      );

      final reviewed = await repo.reviewTransfer(
        orderId: order.id,
        approve: true,
        actor: 'Owner',
      );

      expect(reviewed.status, PaymentStatus.verified);
      expect(reviewed.status.countsAsSale, isTrue);
      expect(qtyOf(repo, 1), 64);
    });

    test('a finished order cannot be reviewed again', () async {
      final repo = newRepo();
      final order = await repo.placeOrder(
        items: {10: 1},
        orderType: OrderType.dineIn,
        method: PaymentMethod.cash,
        cashierName: 'Rifa',
        cashReceived: 50000,
      );

      await expectLater(
        repo.reviewTransfer(orderId: order.id, approve: false, actor: 'Owner'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
