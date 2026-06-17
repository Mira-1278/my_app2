import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../state/app_state.dart';
import '../../models/product.dart';

class AdminOffersScreen extends StatefulWidget {
  const AdminOffersScreen({super.key});

  @override
  State<AdminOffersScreen> createState() => _AdminOffersScreenState();
}

class _AdminOffersScreenState extends State<AdminOffersScreen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshOffers();
  }

  Future<void> _refreshOffers() async {
    setState(() => _isLoading = true);
    try {
      await appState.fetchOffers();
      await appState.fetchProducts();
    } catch (e) {
      debugPrint('Error refreshing offers: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openAddOfferDialog(BuildContext context, Color primaryColor) {
    Product? selectedProduct;
    final priceController = TextEditingController();
    final titleController = TextEditingController();
    final descController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 30));
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'إضافة عرض جديد للمتجر',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Select Product
                      DropdownButtonFormField<Product>(
                        decoration: InputDecoration(
                          labelText: 'المنتج المشمول بالعرض',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.shopping_bag_outlined),
                        ),
                        items: appState.products.map((p) {
                          return DropdownMenuItem<Product>(
                            value: p,
                            child: Text('${p.name} (${p.price.toStringAsFixed(0)} ج.م)'),
                          );
                        }).toList(),
                        value: selectedProduct,
                        validator: (value) =>
                            value == null ? 'يرجى اختيار المنتج' : null,
                        onChanged: (val) {
                          setDialogState(() {
                            selectedProduct = val;
                            if (val != null) {
                              titleController.text = 'خصم مميز على ${val.name}';
                              descController.text = 'احصل على ${val.name} بسعر خاص ولفترة محدودة!';
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // Title
                      TextFormField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: 'عنوان العرض',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.title),
                        ),
                        validator: (value) => value == null || value.trim().isEmpty
                            ? 'يرجى إدخال عنوان العرض'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Description
                      TextFormField(
                        controller: descController,
                        decoration: InputDecoration(
                          labelText: 'وصف العرض',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.description_outlined),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),

                      // Price after discount
                      TextFormField(
                        controller: priceController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'السعر الجديد بعد الخصم (ج.م)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.discount_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال السعر بعد الخصم';
                          }
                          final parsed = double.tryParse(value.trim());
                          if (parsed == null || parsed <= 0) {
                            return 'يرجى إدخال سعر صحيح أكبر من 0';
                          }
                          if (selectedProduct != null && parsed >= selectedProduct!.price) {
                            return 'يجب أن يكون سعر العرض أقل من السعر الأصلي (${selectedProduct!.price.toStringAsFixed(0)} ج.م)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Expiry Date Selection
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade400),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.calendar_today, color: primaryColor),
                                  const SizedBox(width: 12),
                                  const Text('تاريخ انتهاء العرض:'),
                                ],
                              ),
                              Text(
                                DateFormat('yyyy-MM-dd').format(selectedDate),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Action Button
                      ElevatedButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          if (selectedProduct == null) return;

                          Navigator.pop(context);
                          setState(() => _isLoading = true);

                          try {
                            final formattedDate =
                                '${DateFormat('yyyy-MM-dd').format(selectedDate)} 23:59:59';
                            
                            await appState.addOffer({
                              'product_id': int.parse(selectedProduct!.id),
                              'price_after_discount': priceController.text.trim(),
                              'title': titleController.text.trim(),
                              'description': descController.text.trim(),
                              'end_date': formattedDate,
                            });

                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('تمت إضافة العرض بنجاح في النظام'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('حدث خطأ أثناء إضافة العرض: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          } finally {
                            _refreshOffers();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('إضافة وتأكيد العرض'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteOffer(BuildContext context, String offerId, String title, Color primaryColor) {
    showDialog(
      context: context,
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('حذف العرض'),
            content: Text('هل أنت متأكد من حذف العرض "$title"؟ ستتم إعادة سعر المنتج إلى السعر الأصلي.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);
                  try {
                    await appState.deleteOffer(offerId);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم حذف العرض وإعادة سعر المنتج لطبيعته'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('فشل حذف العرض: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  } finally {
                    _refreshOffers();
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('حذف'),
              ),
            ],
          ),
        );
      },
    );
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
            'تكوين وإدارة العروض',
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
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _refreshOffers,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: primaryColor))
            : appState.offers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_offer_outlined, size: 80, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        const Text(
                          'لا توجد عروض مضافة حالياً بالمتجر',
                          style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'اضغط على زر الإضافة بالأسفل لإنشاء عرض جديد.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: appState.offers.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final offer = appState.offers[index];
                      final id = offer['id'].toString();
                      final title = offer['title']?.toString() ?? 'عرض بدون عنوان';
                      final priceAfter = double.tryParse(offer['price_after_discount']?.toString() ?? '0') ?? 0.0;
                      final endDate = offer['end_date']?.toString() ?? 'غير محدد';
                      final product = offer['product'];
                      
                      final productName = product?['name']?.toString() ?? 'منتج غير معروف';
                      final originalPrice = double.tryParse(product?['unit_price']?.toString() ?? '0') ?? 0.0;
                      final maxQty = product?['max_quantity'] ?? 0;
                      
                      final discountPercent = originalPrice > 0 
                          ? (((originalPrice - priceAfter) / originalPrice) * 100).round() 
                          : 0;

                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.local_offer, color: primaryColor, size: 30),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'المنتج: $productName',
                                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        '${priceAfter.toStringAsFixed(0)} ج.م',
                                        style: const TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${originalPrice.toStringAsFixed(0)} ج.م',
                                        style: TextStyle(
                                          color: Colors.grey.shade400,
                                          decoration: TextDecoration.lineThrough,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade50,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'خصم $discountPercent%',
                                          style: TextStyle(color: Colors.red.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (maxQty > 0) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'أقصى كمية مسموحة: $maxQty قطعة',
                                      style: const TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.delete_outline, color: Colors.red.shade700),
                                  onPressed: () => _confirmDeleteOffer(context, id, title, primaryColor),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openAddOfferDialog(context, primaryColor),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('إضافة عرض جديد'),
        ),
      ),
    );
  }
}
