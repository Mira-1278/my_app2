import 'package:flutter/material.dart';
import '../models/product.dart';
import '../state/app_state.dart';

import 'product_detail_screen.dart';
import 'cart_screen.dart';
import '../widgets/cart_summary_bar.dart';
class CategoryProductsScreen extends StatefulWidget {
  final String categoryId;

  const CategoryProductsScreen({super.key, required this.categoryId});

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  String _selectedSubTab = 'all';

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C); // Emerald Green

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        // Find category details
        final category = appState.categories.firstWhere(
          (cat) => cat.id == widget.categoryId,
          orElse: () => Category(id: 'unknown', name: 'المنتجات', icon: '📦'),
        );

        // Get products for this category
        final categoryProducts = appState.products.where((p) => p.category == widget.categoryId).toList();

    // Setup sub-tabs
    final List<Map<String, String>> subTabs = [
      {'id': 'all', 'name': 'الكل'},
      {'id': 'natural', 'name': 'طبيعي'},
      {'id': 'refresh', 'name': 'منعش'},
      {'id': 'drinks', 'name': 'مشروبات'},
    ];

    // Filter products by selected sub-tab
    List<Product> displayedProducts = categoryProducts;
    if (_selectedSubTab == 'natural') {
      displayedProducts = categoryProducts.where((p) => p.name.contains('طبيعي')).toList();
    } else if (_selectedSubTab == 'refresh') {
      displayedProducts = categoryProducts.where((p) => p.rating >= 4.8).toList();
    } else if (_selectedSubTab == 'drinks') {
      displayedProducts = categoryProducts.where((p) => p.unit.contains('مل') || p.unit.contains('لتر')).toList();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: Text(
            category.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.tune),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Subtabs row
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: subTabs.map((tab) {
                      final isSelected = _selectedSubTab == tab['id'];
                      return Padding(
                        padding: const EdgeInsets.only(left: 10.0),
                        child: ChoiceChip(
                          label: Text(
                            tab['name']!,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: primaryColor,
                          backgroundColor: Colors.grey.shade100,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected ? Colors.transparent : Colors.grey.shade200,
                            ),
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedSubTab = tab['id']!;
                              });
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Product list
              Expanded(
                child: displayedProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.hourglass_empty, size: 60, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            const Text(
                              'لا توجد منتجات مطابقة للتصفية',
                              style: TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: displayedProducts.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final product = displayedProducts[index];
                          return _buildCategoryProductRow(context, product, primaryColor);
                        },
                      ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: CartSummaryBar(
          onContinueShopping: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CartScreen()),
            );
          },
        ),
      ),
    );
      },
    );
  }

  Widget _buildCategoryProductRow(BuildContext context, Product product, Color primaryColor) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: product),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.015),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Product Image Container
            Container(
              width: 85,
              height: 85,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Hero(
                tag: 'product-img-${product.id}',
                child: Image.network(
                  product.imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Product Details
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
                  const SizedBox(height: 4),
                  Text(
                    product.unit,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${product.price.toStringAsFixed(0)} جنيه',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            // Add Button
            ListenableBuilder(
              listenable: appState,
              builder: (context, _) {
                final qtyInCart = appState.getProductQuantity(product.id);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (qtyInCart == 0)
                      GestureDetector(
                        onTap: () {
                          appState.addToCart(product, qty: 1);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade600,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'اضافة للسلة +',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => appState.removeFromCart(product.id),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(Icons.delete_outline, color: Colors.red, size: 24),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.amber.shade600,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                InkWell(
                                  onTap: () {
                                    appState.updateQuantity(product.id, qtyInCart - 1);
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    child: Icon(Icons.remove, color: Colors.white, size: 18),
                                  ),
                                ),
                                Text(
                                  '$qtyInCart',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                InkWell(
                                  onTap: () {
                                    if (qtyInCart >= product.maxAllowedQuantity) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('عذراً، أقصى كمية متاحة هي ${product.maxAllowedQuantity}'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    } else {
                                      appState.updateQuantity(product.id, qtyInCart + 1);
                                    }
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    child: Icon(Icons.add, color: Colors.white, size: 18),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 6),
                    Text(
                      'أقصى كميه للشراء : ${product.maxQuantity ?? "غير محدود"}',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade800, fontWeight: FontWeight.w600),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
