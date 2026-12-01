import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.icon,
  });

  final int id;
  final String name;
  final String category;
  final int price; // Rupiah, no decimals
  final IconData icon;

  @override
  List<Object?> get props => [id, name, category, price];
}

class CartItem extends Equatable {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  int get total => product.price * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(product: product, quantity: quantity ?? this.quantity);
  }

  @override
  List<Object?> get props => [product, quantity];
}

enum OrderType {
  dineIn('Dine in'),
  takeAway('Take away'),
  delivery('Delivery');

  const OrderType(this.label);
  final String label;
}

enum PaymentMethod {
  cash('Cash', Icons.payments_outlined),
  qris('QRIS', Icons.qr_code_2_rounded),
  card('Card', Icons.credit_card_rounded);

  const PaymentMethod(this.label, this.icon);
  final String label;
  final IconData icon;
}

class CompletedOrder extends Equatable {
  const CompletedOrder({
    required this.number,
    required this.total,
    required this.itemCount,
    required this.method,
  });

  final int number;
  final int total;
  final int itemCount;
  final PaymentMethod method;

  @override
  List<Object?> get props => [number, total, itemCount, method];
}
