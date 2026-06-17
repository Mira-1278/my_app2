import 'package:flutter/material.dart';

import 'category_products_screen.dart';
import '../state/app_state.dart';

class CategoriesScreen extends StatelessWidget {
  final Function(int)? onNavigateToTab;

  const CategoriesScreen({super.key, this.onNavigateToTab});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C); // Emerald Green

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'الفئات',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search),
          ),
          IconButton(
            onPressed: () {
              if (onNavigateToTab != null) {
                onNavigateToTab!(3); // Cart tab
              }
            },
            icon: const Icon(Icons.shopping_basket_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListenableBuilder(
            listenable: appState,
            builder: (context, _) {
              return GridView.builder(
                itemCount: appState.categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (context, index) {
                  final category = appState.categories[index];
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CategoryProductsScreen(categoryId: category.id),
                    ),
                  );
                },
                child: Container(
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 55,
                        height: 55,
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.06),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: ClipOval(
                          child: category.imageUrl != null && category.imageUrl!.isNotEmpty
                              ? Image.network(
                                  category.imageUrl!,
                                  width: 55,
                                  height: 55,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Text(
                                    category.icon,
                                    style: const TextStyle(fontSize: 28),
                                  ),
                                )
                              : Text(
                                  category.icon,
                                  style: const TextStyle(fontSize: 28),
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        category.name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
