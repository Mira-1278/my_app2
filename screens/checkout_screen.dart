import 'package:flutter/material.dart';
import '../state/app_state.dart';
import 'main_navigation_screen.dart';
import '../models/order.dart';
import 'edit_addresses_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final String _selectedPaymentMethod = 'cod'; // cod, card, wallet
  bool _isSubmitting = false;
  bool _useWallet = false;

  double get _walletDiscount {
    if (!_useWallet) return 0.0;
    return appState.walletBalance > appState.total ? appState.total : appState.walletBalance;
  }

  double get _finalTotal {
    final total = appState.total - _walletDiscount;
    return total < 0 ? 0 : total;
  }

  bool get _hasValidAddress {
    final addr = appState.deliveryAddress.trim();
    // Accept any non-empty address from the API
    return addr.isNotEmpty && addr.length > 3;
  }

  void _confirmOrder(BuildContext context, Color primaryColor) async {
    // Validate minimum order constraints
    final minProducts = appState.minOrderProductsCount;
    final minPrice = appState.minOrderTotalPrice;
    
    // Use unique product count (not total units) for minimum products check
    final uniqueProductsInCart = appState.cartUniqueProductsCount;
    
    if (uniqueProductsInCart < minProducts || (minPrice > 0 && appState.subtotal < minPrice)) {
      String msg = '';
      if (uniqueProductsInCart < minProducts) {
        msg = 'الحد الأدنى للطلب هو $minProducts منتجات. لديك $uniqueProductsInCart منتج فقط.';
      } else {
        msg = 'الحد الأدنى لقيمة الطلب هو ${minPrice.toStringAsFixed(0)} جنيه. الإجمالي الحالي ${appState.subtotal.toStringAsFixed(0)} جنيه.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFFE65100),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    // Validate address
    if (!_hasValidAddress) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'يرجى تحديد عنوان توصيل صحيح قبل تأكيد الطلب',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          action: SnackBarAction(
            label: 'تحديد العنوان',
            textColor: Colors.white,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const EditAddressesScreen()),
              );
            },
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    // Create Order
    final newOrder = Order(
      id: '${appState.orders.length + 1}',
      clientName:
          appState.userName.isEmpty ? 'عميل افتراضي' : appState.userName,
      clientPhone:
          appState.userPhone.isEmpty ? '01012345678' : appState.userPhone,
      clientAddress: appState.deliveryAddress,
      paymentMethod: _selectedPaymentMethod == 'cod'
          ? 'كاش عند الاستلام'
          : _selectedPaymentMethod == 'card'
              ? 'بطاقة ائتمان'
              : 'محفظة إلكترونية',
      dateTime: 'اليوم، ${TimeOfDay.now().format(context)}',
      status: 'جديد',
      useWallet: _useWallet,
      walletDiscount: _walletDiscount,
      walletPayment: _walletDiscount,
      items: appState.cart.entries.map((entry) {
        final product = appState.products.firstWhere((p) => p.id == entry.key);
        return OrderItem(product: product, quantity: entry.value);
      }).toList(),
    );

    try {
      await appState.addOrder(newOrder);

      if (!mounted) return;

      // Show a beautiful order success dialog
      // ignore: use_build_context_synchronously
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 80,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'تم تأكيد طلبك بنجاح!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'شكراً لك لتسوقك معنا. سيقوم مندوب التوصيل بالاتصال بك قريباً لتسليم الطلب.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      appState.clearCart();
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                                const MainNavigationScreen(initialTab: 0)),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'العودة للرئيسية',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل إرسال الطلب: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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
            'إتمام الطلب',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final minProducts = appState.minOrderProductsCount;
            final minPrice = appState.minOrderTotalPrice;
            final bool addressMissing = !_hasValidAddress;
            final bool belowMinimum = appState.cartUniqueProductsCount < minProducts || 
                (minPrice > 0 && appState.subtotal < minPrice);
            final bool canOrder = !addressMissing && !belowMinimum;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Delivery Address Card
                        const Text(
                          'عنوان التوصيل',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: addressMissing
                                ? Border.all(color: Colors.red.shade300, width: 1.5)
                                : Border.all(color: Colors.grey.shade100),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.01),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: addressMissing
                                    ? Colors.red.shade50
                                    : primaryColor.withValues(alpha: 0.08),
                                child: Icon(
                                  addressMissing ? Icons.location_off : Icons.location_on,
                                  color: addressMissing ? Colors.red : primaryColor,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      addressMissing ? 'لم يتم تحديد عنوان' : 'المنزل',
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: addressMissing
                                              ? Colors.red.shade700
                                              : Colors.black87),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      addressMissing
                                          ? 'يجب تحديد عنوان التوصيل قبل الطلب'
                                          : appState.deliveryAddress,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: addressMissing ? Colors.red.shade400 : Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const EditAddressesScreen(),
                                    ),
                                  );
                                  setState(() {}); // Refresh after returning
                                },
                                child: Text(
                                  addressMissing ? 'تحديد' : 'تغيير',
                                  style: TextStyle(
                                      color: addressMissing ? Colors.red : primaryColor,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Address required warning
                        if (addressMissing) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'لا يمكن تأكيد الطلب بدون عنوان توصيل محدد. يرجى إضافة عنوانك أولاً.',
                                    style: TextStyle(
                                      color: Colors.red.shade700,
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // 2. Minimum order warning
                        if (belowMinimum) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3CD),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFFFE083)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline, color: Color(0xFF856404), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    appState.cartItemsCount < minProducts
                                        ? 'الحد الأدنى للطلب هو $minProducts منتجات. لديك ${appState.cartItemsCount} منتج فقط.'
                                        : 'الحد الأدنى لقيمة الطلب هو ${minPrice.toStringAsFixed(0)} جنيه. الإجمالي الحالي ${appState.subtotal.toStringAsFixed(0)} جنيه.',
                                    style: const TextStyle(
                                      color: Color(0xFF856404),
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // 3. Payment Methods Card
                        const Text(
                          'طريقة الدفع',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: primaryColor.withValues(alpha: 0.15),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.01),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.payments_outlined,
                                  color: primaryColor,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Text(
                                          'الدفع نقداً عند الاستلام',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                                color: Colors.green.shade200,
                                                width: 0.5),
                                          ),
                                          child: Text(
                                            'نشط',
                                            style: TextStyle(
                                              color: Colors.green.shade700,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'ادفع نقداً بمجرد وصول طلبك إلى باب المنزل.',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (appState.walletBalance > 0) ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _useWallet ? primaryColor : Colors.grey.shade200,
                                width: _useWallet ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.account_balance_wallet, color: primaryColor),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('استخدام رصيد المحفظة', style: TextStyle(fontWeight: FontWeight.bold)),
                                      Text('الرصيد المتاح: ${appState.walletBalance.toStringAsFixed(0)} جنيه', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _useWallet,
                                  onChanged: (val) {
                                    setState(() => _useWallet = val);
                                  },
                                  activeColor: primaryColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Bottom Checkout Summary & Place Order Button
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
                          Text(
                            'ملخص الطلب (${appState.cartProducts.length} منتجات)',
                            style: const TextStyle(
                                fontSize: 13, color: Colors.grey),
                          ),
                          Text(
                            '${appState.subtotal.toStringAsFixed(0)} جنيه',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Divider(height: 1),
                      ),
                      if (_useWallet && _walletDiscount > 0) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'خصم المحفظة',
                              style: TextStyle(fontSize: 13, color: Colors.green),
                            ),
                            Text(
                              '- ${_walletDiscount.toStringAsFixed(0)} جنيه',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Divider(height: 1),
                        ),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'الإجمالي النهائي',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87),
                          ),
                          Text(
                            '${_finalTotal.toStringAsFixed(0)} جنيه',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Place Order Button
                      ElevatedButton(
                        onPressed: (_isSubmitting || !canOrder)
                            ? (!_isSubmitting && !canOrder
                                ? () {
                                    if (addressMissing) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: const Text('يرجى تحديد عنوان التوصيل أولاً'),
                                          backgroundColor: Colors.red.shade700,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10)),
                                        ),
                                      );
                                    } else if (belowMinimum) {
                                      String msg = '';
                                      if (appState.cartItemsCount < minProducts) {
                                        msg = 'الحد الأدنى للطلب هو $minProducts منتجات';
                                      } else {
                                        msg = 'الحد الأدنى لقيمة الطلب هو ${minPrice.toStringAsFixed(0)} جنيه';
                                      }
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(msg),
                                          backgroundColor: const Color(0xFFE65100),
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10)),
                                        ),
                                      );
                                    }
                                  }
                                : null)
                            : () => _confirmOrder(context, primaryColor),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: canOrder ? primaryColor : Colors.grey.shade400,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                addressMissing
                                    ? 'حدد عنوان التوصيل أولاً'
                                    : belowMinimum
                                        ? (appState.cartItemsCount < minProducts
                                            ? 'أضف $minProducts منتجات على الأقل'
                                            : 'الحد الأدنى للطلب ${minPrice.toStringAsFixed(0)} جنيه')
                                        : 'تأكيد الطلب',
                                style: const TextStyle(
                                  fontSize: 16,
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
}
