import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/sample_data.dart';
import '../models/pos_models.dart';

// ───────────────────────── Events ─────────────────────────

sealed class PosEvent extends Equatable {
  const PosEvent();

  @override
  List<Object?> get props => [];
}

class PosStarted extends PosEvent {
  const PosStarted();
}

class PosCategorySelected extends PosEvent {
  const PosCategorySelected(this.category);
  final String category;

  @override
  List<Object?> get props => [category];
}

class PosSearchChanged extends PosEvent {
  const PosSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

class PosProductAdded extends PosEvent {
  const PosProductAdded(this.product);
  final Product product;

  @override
  List<Object?> get props => [product];
}

class PosQuantityChanged extends PosEvent {
  const PosQuantityChanged(this.productId, this.delta);
  final int productId;
  final int delta;

  @override
  List<Object?> get props => [productId, delta];
}

class PosItemRemoved extends PosEvent {
  const PosItemRemoved(this.productId);
  final int productId;

  @override
  List<Object?> get props => [productId];
}

class PosCartCleared extends PosEvent {
  const PosCartCleared();
}

class PosOrderTypeChanged extends PosEvent {
  const PosOrderTypeChanged(this.orderType);
  final OrderType orderType;

  @override
  List<Object?> get props => [orderType];
}

class PosCheckoutConfirmed extends PosEvent {
  const PosCheckoutConfirmed(this.method);
  final PaymentMethod method;

  @override
  List<Object?> get props => [method];
}

// ───────────────────────── State ─────────────────────────

class PosState extends Equatable {
  const PosState({
    this.products = const [],
    this.category = 'All',
    this.query = '',
    this.cart = const [],
    this.orderType = OrderType.dineIn,
    this.orderNumber = 1001,
    this.completedOrder,
  });

  static const double taxRate = 0.11; // PPN 11%

  final List<Product> products;
  final String category;
  final String query;
  final List<CartItem> cart;
  final OrderType orderType;
  final int orderNumber;
  final CompletedOrder? completedOrder;

  List<String> get categories => ['All', ...{for (final p in products) p.category}];

  List<Product> get filteredProducts {
    final q = query.trim().toLowerCase();
    return products.where((p) {
      final matchCategory = category == 'All' || p.category == category;
      final matchQuery = q.isEmpty || p.name.toLowerCase().contains(q);
      return matchCategory && matchQuery;
    }).toList();
  }

  Map<int, int> get quantities => {for (final i in cart) i.product.id: i.quantity};

  int get subtotal => cart.fold(0, (sum, item) => sum + item.total);
  int get tax => (subtotal * taxRate).round();
  int get total => subtotal + tax;
  int get itemCount => cart.fold(0, (sum, item) => sum + item.quantity);

  PosState copyWith({
    List<Product>? products,
    String? category,
    String? query,
    List<CartItem>? cart,
    OrderType? orderType,
    int? orderNumber,
    CompletedOrder? completedOrder,
  }) {
    return PosState(
      products: products ?? this.products,
      category: category ?? this.category,
      query: query ?? this.query,
      cart: cart ?? this.cart,
      orderType: orderType ?? this.orderType,
      orderNumber: orderNumber ?? this.orderNumber,
      completedOrder: completedOrder ?? this.completedOrder,
    );
  }

  @override
  List<Object?> get props => [
        products,
        category,
        query,
        cart,
        orderType,
        orderNumber,
        completedOrder,
      ];
}

// ───────────────────────── Bloc ─────────────────────────

class PosBloc extends Bloc<PosEvent, PosState> {
  PosBloc() : super(const PosState()) {
    on<PosStarted>(
      (event, emit) => emit(state.copyWith(products: SampleData.products)),
    );
    on<PosCategorySelected>(
      (event, emit) => emit(state.copyWith(category: event.category)),
    );
    on<PosSearchChanged>(
      (event, emit) => emit(state.copyWith(query: event.query)),
    );
    on<PosProductAdded>(_onProductAdded);
    on<PosQuantityChanged>(_onQuantityChanged);
    on<PosItemRemoved>(
      (event, emit) => emit(
        state.copyWith(
          cart: state.cart.where((i) => i.product.id != event.productId).toList(),
        ),
      ),
    );
    on<PosCartCleared>((event, emit) => emit(state.copyWith(cart: const [])));
    on<PosOrderTypeChanged>(
      (event, emit) => emit(state.copyWith(orderType: event.orderType)),
    );
    on<PosCheckoutConfirmed>(_onCheckoutConfirmed);
  }

  void _onProductAdded(PosProductAdded event, Emitter<PosState> emit) {
    final cart = [...state.cart];
    final index = cart.indexWhere((i) => i.product.id == event.product.id);
    if (index == -1) {
      cart.add(CartItem(product: event.product, quantity: 1));
    } else {
      cart[index] = cart[index].copyWith(quantity: cart[index].quantity + 1);
    }
    emit(state.copyWith(cart: cart));
  }

  void _onQuantityChanged(PosQuantityChanged event, Emitter<PosState> emit) {
    final cart = <CartItem>[];
    for (final item in state.cart) {
      if (item.product.id == event.productId) {
        final quantity = item.quantity + event.delta;
        if (quantity > 0) cart.add(item.copyWith(quantity: quantity));
      } else {
        cart.add(item);
      }
    }
    emit(state.copyWith(cart: cart));
  }

  void _onCheckoutConfirmed(
    PosCheckoutConfirmed event,
    Emitter<PosState> emit,
  ) {
    if (state.cart.isEmpty) return;

    // TODO(backend): POST the order, then emit on success.
    emit(
      state.copyWith(
        cart: const [],
        orderNumber: state.orderNumber + 1,
        completedOrder: CompletedOrder(
          number: state.orderNumber,
          total: state.total,
          itemCount: state.itemCount,
          method: event.method,
        ),
      ),
    );
  }
}
