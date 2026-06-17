import 'package:flutter/material.dart';
import '../state/app_state.dart';

class CartSummaryBar extends StatelessWidget {
  final VoidCallback onContinueShopping;

  const CartSummaryBar({super.key, required this.onContinueShopping});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C);
    
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        if (appState.cartItemsCount == 0) return const SizedBox.shrink();

        final minOrderValue = appState.minOrderTotalPrice;
        final currentTotal = appState.total;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: primaryColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // "استكمال التسوق" and Cart Icon
                GestureDetector(
                  onTap: onContinueShopping,
                  child: Row(
                    children: [
                      const Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 28),
                      const SizedBox(width: 8),
                      const Text(
                        'استكمال التسوق',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // "الحد الأدني" and "إجمالي الطلب"
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'الحد الأدني ${minOrderValue.toStringAsFixed(1)} ج م',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'إجمالي الطلب ${currentTotal.toStringAsFixed(1)} ج م',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
