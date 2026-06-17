import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import '../../models/product.dart';

class AdminProductFormScreen extends StatefulWidget {
  final Product? productToEdit; // If null, it's a new product

  const AdminProductFormScreen({super.key, this.productToEdit});

  @override
  State<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends State<AdminProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  late TextEditingController _imageUrlController;
  late TextEditingController _maxQtyController;
  
  String _selectedCategory = '';
  String _selectedUnit = 'كيلو';
  bool _isAvailable = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.productToEdit?.name ?? '');
    _priceController = TextEditingController(text: widget.productToEdit?.price.toString() ?? '');
    _stockController = TextEditingController(text: widget.productToEdit?.stock.toString() ?? '');
    _imageUrlController = TextEditingController(text: widget.productToEdit?.imageUrl ?? '');
    _maxQtyController = TextEditingController(text: widget.productToEdit?.maxQuantity?.toString() ?? '');
    
    if (widget.productToEdit != null) {
      _selectedCategory = widget.productToEdit!.category;
      _selectedUnit = widget.productToEdit!.unit;
      _isAvailable = widget.productToEdit!.isAvailable;
    } else {
      if (appState.categories.isNotEmpty) {
        _selectedCategory = appState.categories.first.id;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _imageUrlController.dispose();
    _maxQtyController.dispose();
    super.dispose();
  }

  void _saveProduct() {
    if (_formKey.currentState!.validate()) {
      final newProduct = Product(
        id: widget.productToEdit?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        description: widget.productToEdit?.description ?? '',
        price: double.parse(_priceController.text.trim()),
        rating: widget.productToEdit?.rating ?? 4.5,
        stock: int.parse(_stockController.text.trim()),
        unit: _selectedUnit,
        category: _selectedCategory,
        imageUrl: _imageUrlController.text.trim(),
        isAvailable: _isAvailable,
        maxQuantity: _maxQtyController.text.trim().isNotEmpty ? int.parse(_maxQtyController.text.trim()) : null,
      );

      if (widget.productToEdit == null) {
        // Create Product
        appState.createProduct({
          'name': newProduct.name,
          'price': newProduct.price,
          'stock': newProduct.stock,
          'unit': newProduct.unit,
          'category': newProduct.category,
          'image': newProduct.imageUrl,
          'is_available': newProduct.isAvailable,
          'max_quantity': newProduct.maxQuantity,
        }).then((_) {
          Navigator.pop(context);
        });
      } else {
        // Update Product
        appState.updateProduct(newProduct).then((_) {
          Navigator.pop(context);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C);
    final isEditing = widget.productToEdit != null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            isEditing ? 'تعديل المنتج' : 'إضافة منتج جديد',
            style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Uploader Placeholder
                Center(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, color: Colors.grey.shade400, size: 40),
                        const SizedBox(height: 8),
                        Text('صورة المنتج', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                _buildLabel('اسم المنتج'),
                _buildTextField(_nameController, 'مثل: طماطم طازجة'),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('السعر (ج.م)'),
                          _buildTextField(_priceController, '0.00', keyboardType: TextInputType.number),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('الكمية المتاحة (المخزون)'),
                          _buildTextField(_stockController, '0', keyboardType: TextInputType.number),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('التصنيف'),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedCategory,
                                isExpanded: true,
                                items: appState.categories.map((c) {
                                  return DropdownMenuItem(value: c.id, child: Text(c.name));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedCategory = val);
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('الوحدة'),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedUnit,
                                isExpanded: true,
                                items: ['كيلو', 'نصف كيلو', 'حبة', 'ربطة'].map((u) {
                                  return DropdownMenuItem(value: u, child: Text(u));
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedUnit = val);
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildLabel('أقصى كمية مسموحة للطلب (اختياري)'),
                _buildTextField(_maxQtyController, 'مثال: 5', keyboardType: TextInputType.number, requiredField: false),
                const SizedBox(height: 16),

                _buildLabel('رابط الصورة (مؤقتاً)'),
                _buildTextField(_imageUrlController, 'https://...', requiredField: false),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('إظهار للعملاء', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Switch(
                        value: _isAvailable,
                        activeColor: primaryColor,
                        onChanged: (val) => setState(() => _isAvailable = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saveProduct,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: Text(
                      isEditing ? 'حفظ التعديلات' : 'إضافة المنتج',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
                if (isEditing) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: TextButton(
                      onPressed: () {
                        appState.deleteProduct(widget.productToEdit!.id).then((_) {
                          Navigator.pop(context);
                        });
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('حذف المنتج', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, right: 4.0),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {TextInputType keyboardType = TextInputType.text, bool requiredField = true}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xFF1E6F5C), width: 1.5),
        ),
      ),
      validator: requiredField
          ? (val) {
              if (val == null || val.isEmpty) return 'هذا الحقل مطلوب';
              return null;
            }
          : null,
    );
  }
}
