import 'package:flutter/material.dart';
import '../models/product.dart';
import '../state/app_state.dart';
import 'main_navigation_screen.dart'; // to reference appState
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  final bool showBackButton;

  const CartScreen({super.key, this.showBackButton = false});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshCart();
  }

  Future<void> _refreshCart() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      await appState.fetchCart();
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C); // Emerald Green

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text(
            'السلة',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          leading: widget.showBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                )
              : null,
          actions: [
            ListenableBuilder(
              listenable: appState,
              builder: (context, _) {
                if (appState.cart.isEmpty) return const SizedBox.shrink();
                return TextButton(
                  onPressed: () {
                    // Show a confirm clear dialog
                    showDialog(
                      context: context,
                      builder: (context) => Directionality(
                        textDirection: TextDirection.rtl,
                        child: AlertDialog(
                          title: const Text('تفريغ السلة'),
                          content: const Text('هل أنت متأكد من تفريغ كافة محتويات السلة؟'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('إلغاء'),
                            ),
                            TextButton(
                              onPressed: () {
                                appState.clearCart();
                                Navigator.pop(context);
                              },
                              child: const Text('نعم، فرغ', style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'تعديل',
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final cartItems = appState.cart;
            final cartProducts = appState.cartProducts;
            final totalQty = appState.cartItemsCount;

            if (cartItems.isEmpty) {
              return RefreshIndicator(
                onRefresh: _refreshCart,
                color: primaryColor,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 80),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_basket_outlined,
                            size: 90,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'سلتك فارغة حالياً',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'تصفح الفئات وأضف المنتجات التي ترغب في شرائها.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          // Back to shopping button
                          ElevatedButton(
                            onPressed: () {
                              // Navigate to Home Tab (Tab 0)
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (context) => const MainNavigationScreen(initialTab: 0)),
                                (route) => false,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text('ابدأ التسوق الآن'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            // Minimum order warning
            final minProducts = appState.minOrderProductsCount;
            final minPrice = appState.minOrderTotalPrice;
            final bool belowMinimum = totalQty < minProducts || appState.subtotal < minPrice;

            return Column(
              children: [
                // (minimum order check is silently enforced - no banner shown)

                // 1. Cart Items List
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshCart,
                    color: primaryColor,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: cartProducts.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final product = cartProducts[index];
                        final qty = cartItems[product.id] ?? 0;
                        return _buildCartRow(context, product, qty, primaryColor);
                      },
                    ),
                  ),
                ),

                // 2. Pricing Summary Card (Subtotal, Total)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 10,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'المجموع الفرعي',
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                          Text(
                            '${appState.subtotal.toStringAsFixed(0)} جنيه',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10.0),
                        child: Divider(height: 1),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'الإجمالي',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          Text(
                            '${appState.total.toStringAsFixed(0)} جنيه',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Checkout Button - blocked if below minimum
                      ElevatedButton(
                        onPressed: belowMinimum
                            ? () {
                                String msg = '';
                                if (totalQty < minProducts) {
                                  msg = 'الحد الأدنى للطلب هو $minProducts منتجات. لديك $totalQty منتج فقط.';
                                } else {
                                  msg = 'الحد الأدنى لقيمة الطلب هو ${minPrice.toStringAsFixed(0)} جنيه. الإجمالي الحالي ${appState.subtotal.toStringAsFixed(0)} جنيه.';
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(msg),
                                    backgroundColor: const Color(0xFFE65100),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                );
                              }
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const CheckoutScreen()),
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: belowMinimum ? Colors.grey.shade400 : primaryColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          belowMinimum
                              ? (totalQty < minProducts
                                  ? 'أضف $minProducts منتجات على الأقل للطلب'
                                  : 'الحد الأدنى للطلب ${minPrice.toStringAsFixed(0)} جنيه')
                              : 'إتمام الطلب',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCartRow(BuildContext context, Product product, int qty, Color primaryColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Delete button
          IconButton(
            onPressed: () {
              appState.removeFromCart(product.id);
            },
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
          // Product Image
          Container(
            width: 70,
            height: 70,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Image.network(
              product.imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.image_not_supported,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  product.unit,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product.price.toStringAsFixed(0)} جنيه',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),
          // Quantity Adjuster
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    appState.updateQuantity(product.id, qty - 1);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    child: Icon(
                      Icons.remove,
                      size: 16,
                      color: qty <= 1 ? Colors.grey.shade400 : Colors.red,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10.0),
                  child: Text(
                    '$qty',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    final maxLimit = product.maxAllowedQuantity;
                    if (qty < maxLimit) {
                      appState.updateQuantity(product.id, qty + 1);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('عذراً، الحد الأقصى المسموح به لهذا المنتج هو $maxLimit قطعة.'),
                          backgroundColor: Colors.orange.shade800,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    child: Icon(
                      Icons.add,
                      size: 16,
                      color: qty >= product.maxAllowedQuantity ? Colors.grey.shade400 : primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
