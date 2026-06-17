import 'package:flutter/material.dart';
import '../../state/app_state.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _minProductsController;
  late TextEditingController _minPriceController;
  late TextEditingController _phoneController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Initialize fields with current settings values
    _minProductsController = TextEditingController(
      text: '${appState.minOrderProductsCount}',
    );
    _minPriceController = TextEditingController(
      text: '${appState.minOrderTotalPrice.toInt()}',
    );
    _phoneController = TextEditingController(
      text: appState.supportPhone,
    );
  }

  @override
  void dispose() {
    _minProductsController.dispose();
    _minPriceController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings(Color primaryColor) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final updatedData = {
        'min_order_products_count': int.parse(_minProductsController.text.trim()),
        'min_order_total_price': double.parse(_minPriceController.text.trim()),
        'phone_number': _phoneController.text.trim(),
        'support_phone': _phoneController.text.trim(),
      };

      await appState.saveSettings(updatedData);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 8),
              Text('تم حفظ الإعدادات بنجاح في النظام'),
            ],
          ),
          backgroundColor: primaryColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ أثناء حفظ الإعدادات: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
            'الإعدادات العامة للطلب',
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
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: primaryColor),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Alert banner
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: primaryColor.withValues(alpha: 0.15),
                            width: 1,
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: primaryColor, size: 24),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'التحكم في قيود السلة والطلب التي تظهر للمستخدم عند تقديم طلباته.',
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Card settings
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'شروط وبنود تأكيد الطلب',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Min Products Count
                            TextFormField(
                              controller: _minProductsController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'الحد الأدنى لعدد المنتجات في السلة',
                                helperText: 'أقل عدد من السلع ليسمح للمستخدم بإتمام الطلب.',
                                prefixIcon: const Icon(Icons.shopping_basket_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: primaryColor, width: 2),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'يرجى إدخال الحد الأدنى للمنتجات';
                                }
                                final parsed = int.tryParse(value.trim());
                                if (parsed == null || parsed < 1) {
                                  return 'الحد الأدنى يجب أن يكون 1 على الأقل';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // Min Price
                            TextFormField(
                              controller: _minPriceController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'الحد الأدنى لقيمة الفاتورة (جنيه)',
                                helperText: 'أقل مبلغ مطلوب من المنتجات لتفعيل زر إتمام الطلب.',
                                prefixIcon: const Icon(Icons.monetization_on_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: primaryColor, width: 2),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'يرجى إدخال الحد الأدنى لقيمة الفاتورة';
                                }
                                final parsed = double.tryParse(value.trim());
                                if (parsed == null || parsed < 0) {
                                  return 'القيمة يجب أن تكون أكبر من أو تساوي 0';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // Contact Phone Number
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'رقم هاتف الدعم / التواصل',
                                helperText: 'الرقم الذي يظهر للعملاء للتواصل معنا.',
                                prefixIcon: const Icon(Icons.phone_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: primaryColor, width: 2),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'يرجى إدخال رقم الهاتف';
                                }
                                if (value.trim().length < 8) {
                                  return 'يرجى إدخال رقم هاتف صحيح';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Save Button
                      ElevatedButton.icon(
                        onPressed: () => _saveSettings(primaryColor),
                        icon: const Icon(Icons.save_outlined, color: Colors.white),
                        label: const Text(
                          'حفظ التغييرات في النظام',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
