import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../state/app_state.dart';
import 'map_picker_screen.dart';

class EditAddressesScreen extends StatefulWidget {
  const EditAddressesScreen({super.key});

  @override
  State<EditAddressesScreen> createState() => _EditAddressesScreenState();
}

class _EditAddressesScreenState extends State<EditAddressesScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _addressController;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(text: appState.deliveryAddress);
    _latitude = appState.userLatitude;
    _longitude = appState.userLongitude;
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  void _saveAddress() {
    if (_formKey.currentState!.validate()) {
      appState.updateLocation(
        _addressController.text.trim(),
        _latitude,
        _longitude,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('تم تحديث العنوان بنجاح'),
          backgroundColor: const Color(0xFF1E6F5C),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text('عناويني', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),

                // Current Address Card
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, color: primaryColor, size: 24),
                            const SizedBox(width: 8),
                            const Text(
                              'عنوان التوصيل الحالي',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Editable Address Field
                        TextFormField(
                          controller: _addressController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'العنوان بالتفصيل',
                            hintText: 'مثال: شارع النخيل، المعادي، القاهرة',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: primaryColor, width: 2),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'يرجى إدخال العنوان بالتفصيل';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Map location indicator
                        if (_latitude != null && _longitude != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.check_circle, color: Colors.green, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'موقع الخريطة محدد بدقة',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Button to open Map Picker
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: primaryColor,
                    side: BorderSide(color: primaryColor, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.map_outlined),
                  onPressed: () async {
                    LatLng initialLoc = const LatLng(30.0444, 31.2357);
                    if (_latitude != null && _longitude != null) {
                      initialLoc = LatLng(_latitude!, _longitude!);
                    }

                    final Map<String, dynamic>? result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MapPickerScreen(initialLocation: initialLoc),
                      ),
                    );

                    if (result != null) {
                      setState(() {
                        _latitude = result['latitude'];
                        _longitude = result['longitude'];
                        _addressController.text = result['address'];
                      });
                    }
                  },
                  label: const Text(
                    'تعديل الموقع من الخريطة التفاعلية',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),

                const SizedBox(height: 30),

                // Save Button
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  onPressed: _saveAddress,
                  child: const Text(
                    'حفظ العنوان',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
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
