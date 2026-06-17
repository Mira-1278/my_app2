import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import 'admin_order_details_screen.dart';

class AdminCustomerDetailsScreen extends StatelessWidget {
  final dynamic customer;

  const AdminCustomerDetailsScreen({super.key, required this.customer});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C); // Emerald Green
    final name = customer['name'] ?? 'بدون اسم';
    final phone = customer['phone_number'] ?? '';
    final email = customer['email'] ?? 'غير متوفر';
    final customerId = customer['id']?.toString() ?? '';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: Colors.black87,
          title: const Text('ملف العميل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          centerTitle: true,
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            // Find customer's orders (by phone)
            final customerOrders = appState.orders.where((o) => o.clientPhone == phone).toList();
            
            // Find customer's cart
            // The API response for allUsersCarts structure might vary, 
            // usually it's a list of carts, each containing user info and items.
            // We do a basic search by matching user_id or phone if available.
            dynamic customerCart;
            try {
              customerCart = appState.allUsersCarts.firstWhere((cart) {
                final uId = cart['user_id']?.toString() ?? cart['user']?['id']?.toString();
                final uPhone = cart['user']?['phone_number']?.toString();
                return uId == customerId || uPhone == phone;
              }, orElse: () => null);
            } catch (e) {
              customerCart = null;
            }

            final cartItems = (customerCart != null && customerCart['items'] != null) 
                ? (customerCart['items'] as List) 
                : [];

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Customer Profile Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: primaryColor.withValues(alpha: 0.1),
                          child: const Icon(Icons.person, color: primaryColor, size: 40),
                        ),
                        const SizedBox(height: 12),
                        Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)),
                        const SizedBox(height: 4),
                        Text(phone, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildQuickAction(Icons.call, 'اتصال', Colors.green, () {}),
                            const SizedBox(width: 16),
                            _buildQuickAction(Icons.chat_bubble, 'مراسلة', Colors.blue, () {}),
                            const SizedBox(width: 16),
                            _buildQuickAction(Icons.email, 'بريد', Colors.orange, () {}),
                          ],
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Current Cart
                  const Text('محتويات سلة العميل حالياً', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                  const SizedBox(height: 12),
                  if (cartItems.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.shopping_cart_outlined, color: Colors.grey, size: 40),
                          SizedBox(height: 8),
                          Text('السلة فارغة حالياً', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      height: 130,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: cartItems.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final item = cartItems[index];
                          final product = item['product'] ?? {};
                          final pName = product['name'] ?? 'منتج';
                          final pImage = product['image'] ?? product['image_url'] ?? '';
                          final pPrice = double.tryParse(product['price']?.toString() ?? '0') ?? 0;
                          final qty = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;

                          return Container(
                            width: 110,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    pImage,
                                    height: 50,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) => Container(
                                      height: 50,
                                      color: Colors.grey.shade100,
                                      child: const Icon(Icons.fastfood, color: Colors.grey),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(pName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text('${pPrice.toStringAsFixed(0)} ج | كمية: $qty', style: const TextStyle(fontSize: 10, color: primaryColor, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 24),

                  // 3. Order History
                  const Text('تاريخ الطلبات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                  const SizedBox(height: 12),
                  if (customerOrders.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Center(child: Text('لا يوجد طلبات سابقة لهذا العميل', style: TextStyle(color: Colors.grey))),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: customerOrders.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = customerOrders[index];

                        Color statusColor;
                        if (order.status == 'ناجحة' || order.status == 'تم التسليم') {
                          statusColor = Colors.green;
                        } else if (order.status == 'جاري التحضير' || order.status == 'قيد التحضير' || order.status == 'جديد') {
                          statusColor = Colors.orange;
                        } else {
                          statusColor = Colors.red;
                        }

                        int min(int a, int b) => a < b ? a : b;
                        final shortId = order.id.substring(0, min(order.id.length, 5));

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => AdminOrderDetailsScreen(orderId: order.id)),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('طلب #$shortId', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                    const SizedBox(height: 4),
                                    Text(
                                      order.dateTime.length > 10 ? order.dateTime.substring(0, 10) : order.dateTime,
                                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('${order.totalAmount.toStringAsFixed(0)} ج.م', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: primaryColor)),
                                    const SizedBox(height: 4),
                                    Text(order.status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
