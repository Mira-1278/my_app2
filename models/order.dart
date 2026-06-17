import 'product.dart';

class OrderItem {
  final Product product;
  int quantity;

  OrderItem({
    required this.product,
    required this.quantity,
  });

  double get total => product.price * quantity;
}

class Order {
  final String id;
  final String clientName;
  final String clientPhone;
  final String clientAddress;
  final String paymentMethod;
  final String dateTime;
  final List<OrderItem> items;
  String status; // 'جديد', 'قيد التحضير', 'تم التسليم'
  final double deliveryFee;
  final bool useWallet;
  final double walletDiscount;
  final double walletPayment;

  Order({
    required this.id,
    required this.clientName,
    required this.clientPhone,
    required this.clientAddress,
    required this.paymentMethod,
    required this.dateTime,
    required this.items,
    required this.status,
    this.deliveryFee = 0.0,
    this.useWallet = false,
    this.walletDiscount = 0.0,
    this.walletPayment = 0.0,
  });

  double get subtotal {
    return items.fold(0.0, (sum, item) => sum + item.total);
  }

  double get totalAmount => subtotal + deliveryFee;
}
