import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String _baseUrl =
      'https://peripherals-recommendation-perceived-armed.trycloudflare.com';

  String get baseUrl => _baseUrl;

  String? _token;
  SharedPreferences? _prefs;

  String? get token => _token;
  bool get isAuthenticated => _token != null;
  SharedPreferences? get prefs => _prefs;

  // ─────────────────────────────────────────────────────────────
  // Init
  // ─────────────────────────────────────────────────────────────

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _token = _prefs?.getString('auth_token');
  }

  // ─────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────

  Map<String, String> _headers({bool withAuth = true}) {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (withAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  void _handleError(http.Response response) {
    if (response.statusCode >= 400) {
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['errors'] != null) {
          final errors = Map<String, dynamic>.from(data['errors']);
          final messages = <String>[];
          errors.forEach((key, value) {
            if (value is List) {
              messages.add(value.join(', '));
            } else {
              messages.add(value.toString());
            }
          });
          throw Exception(messages.join('\n'));
        }
        if (data is Map && data['message'] != null) {
          throw Exception(data['message']);
        }
      } catch (e) {
        if (e is Exception) rethrow;
      }
      throw Exception('حدث خطأ في الاتصال بالخادم (${response.statusCode})');
    }
  }

  /// Universal list extractor — handles all API response structures:
  /// - Direct list: [...]
  /// - { data: [...] }
  /// - { data: { data: [...] } }
  /// - { data: [{ status_code, message, data: [...] }] }  ← wrapper pattern
  /// - { data: { data: [{ status_code, message, data: [...] }] } }
  List<dynamic> _extractList(dynamic decoded, {List<String> listKeys = const ['data', 'items', 'records']}) {
    if (decoded is List) return decoded;
    if (decoded is! Map) return [];

    // Try common list keys directly
    for (final key in listKeys) {
      final val = decoded[key];
      if (val is List) {
        // Check if it's a wrapper list: [{status_code, message, data: [...]}]
        if (val.isNotEmpty && val[0] is Map) {
          final first = val[0] as Map;
          // Detect wrapper by presence of status_code or nested data list
          if (first['status_code'] != null || (first['message'] != null && first['data'] != null)) {
            final inner = first['data'];
            if (inner is List) return inner;
            if (inner is Map) {
              // data: [{..., data: {data: [...]}}] pattern
              final innerList = _extractList(inner, listKeys: listKeys);
              if (innerList.isNotEmpty) return innerList;
            }
          }
        }
        return val;
      }
      if (val is Map) {
        // One level deeper
        final result = _extractList(val, listKeys: listKeys);
        if (result.isNotEmpty) return result;
      }
    }
    return [];
  }

  // ─────────────────────────────────────────────────────────────
  // AUTH  ▸  POST /api/login  |  POST /api/register  |  POST /api/logout
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> login(String phone, String password) async {
    final url = Uri.parse('$_baseUrl/api/login');
    final response = await http.post(
      url,
      headers: _headers(withAuth: false),
      body: jsonEncode({'phone_number': phone, 'password': password}),
    );
    _handleError(response);

    final data = Map<String, dynamic>.from(jsonDecode(response.body));
    final token =
        data['token'] ?? data['access_token'] ?? data['data']?['token'];
    if (token != null) {
      _token = token.toString();
      await _prefs?.setString('auth_token', _token!);
    }
    return data;
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    required String password,
    required double latitude,
    required double longitude,
    required String shopName,
    required String address,
  }) async {
    final url = Uri.parse('$_baseUrl/api/register');
    final response = await http.post(
      url,
      headers: _headers(withAuth: false),
      body: jsonEncode({
        'name': name,
        'phone_number': phone,
        'password': password,
        'latitude': latitude,
        'longitude': longitude,
        'shop_name': shopName,
        'address': address,
        'fcm_token': 'dummy_token',
      }),
    );
    _handleError(response);

    final data = Map<String, dynamic>.from(jsonDecode(response.body));
    final token =
        data['token'] ?? data['access_token'] ?? data['data']?['token'];
    if (token != null) {
      _token = token.toString();
      await _prefs?.setString('auth_token', _token!);
    }
    return data;
  }

  Future<void> logout() async {
    if (_token == null) return;
    try {
      final url = Uri.parse('$_baseUrl/api/logout');
      await http.post(url, headers: _headers(withAuth: true));
    } catch (_) {
      // ignore network errors — clear session locally anyway
    } finally {
      _token = null;
      await _prefs?.remove('auth_token');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // PROFILES
  //   GET  /api/profile          → my profile
  //   PUT  /api/profile          → update profile
  //   GET  /api/profiles         → customers profiles  (admin)
  //   POST /api/delivery         → store delivery boy  (admin)
  //   GET  /api/delivery         → delivery boys       (admin)
  //   PUT  /api/delivery/{id}    → update delivery     (admin)
  //   DEL  /api/delivery/{id}    → delete delivery boy (admin)
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> fetchUserProfile() async {
    final url = Uri.parse('$_baseUrl/api/profile');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    debugPrint('👤 fetchUserProfile raw: ${response.body.substring(0, response.body.length > 400 ? 400 : response.body.length)}');
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String phone,
    required String shopName,
    required String address,
    double? latitude,
    double? longitude,
  }) async {
    final url = Uri.parse('$_baseUrl/api/profile');
    final response = await http.put(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'name': name,
        'phone_number': phone,
        'shop_name': shopName,
        'address': address,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      }),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<List<dynamic>> fetchCustomersProfiles() async {
    final url = Uri.parse('$_baseUrl/api/profiles');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    return _extractList(data, listKeys: ['data', 'profiles', 'users']);
  }

  Future<Map<String, dynamic>> storeDeliveryBoy(
      Map<String, dynamic> deliveryData) async {
    final url = Uri.parse('$_baseUrl/api/delivery');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(deliveryData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<List<dynamic>> fetchDeliveryBoys() async {
    final url = Uri.parse('$_baseUrl/api/delivery');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    if (data is List) return data;
    if (data is Map && data['data'] != null) return data['data'] as List;
    return [];
  }

  Future<Map<String, dynamic>> updateDeliveryBoy(
      int id, Map<String, dynamic> deliveryData) async {
    final url = Uri.parse('$_baseUrl/api/delivery/$id');
    final response = await http.put(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(deliveryData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<void> deleteDeliveryBoy(int id) async {
    final url = Uri.parse('$_baseUrl/api/delivery/$id');
    final response = await http.delete(url, headers: _headers(withAuth: true));
    _handleError(response);
  }

  // ─────────────────────────────────────────────────────────────
  // CATEGORIES
  //   GET  /api/categories-with-products
  //   GET  /api/categories
  //   POST /api/categories          → create
  //   GET  /api/categories/{id}     → show
  //   DEL  /api/categories/{id}     → delete
  //   POST /api/categories/{id}     → update  (Laravel POST-override)
  // ─────────────────────────────────────────────────────────────

  Future<List<dynamic>> fetchCategoriesWithProducts() async {
    final url = Uri.parse('$_baseUrl/api/categories/products');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    if (data is List) return data;
    if (data is Map) {
      if (data['data'] is List) return data['data'] as List;
      if (data['data'] is Map) {
        final innerData = data['data'] as Map;
        if (innerData['categories'] is List)
          return innerData['categories'] as List;
        if (innerData['data'] is List) return innerData['data'] as List;
      }
      if (data['categories'] is List) return data['categories'] as List;
    }
    return [];
  }

  Future<List<dynamic>> fetchCategories() async {
    final url = Uri.parse('$_baseUrl/api/categories');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    debugPrint('📂 fetchCategories raw: ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
    return _extractList(data, listKeys: ['data', 'categories', 'category']);
  }

  Future<Map<String, dynamic>> createCategory(
      Map<String, dynamic> categoryData) async {
    final url = Uri.parse('$_baseUrl/api/categories');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(categoryData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> showCategory(String id) async {
    final url = Uri.parse('$_baseUrl/api/categories/$id');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<void> deleteCategory(String id) async {
    final url = Uri.parse('$_baseUrl/api/categories/$id');
    final response = await http.delete(url, headers: _headers(withAuth: true));
    _handleError(response);
  }

  Future<Map<String, dynamic>> updateCategory(
      String id, Map<String, dynamic> categoryData) async {
    final url = Uri.parse('$_baseUrl/api/categories/$id');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(categoryData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  // ─────────────────────────────────────────────────────────────
  // PRODUCTS
  //   GET  /api/products
  //   POST /api/products          → store product
  //   GET  /api/products/{id}     → show product
  //   POST /api/products/{id}     → update product
  //   DEL  /api/products/{id}     → delete product
  //   PUT  /api/products/{id}/toggle-status
  //   POST /api/products/import   → import from excel
  // ─────────────────────────────────────────────────────────────

  Future<List<dynamic>> fetchProducts() async {
    final url = Uri.parse('$_baseUrl/api/products');
    try {
      final response = await http.get(url, headers: _headers(withAuth: true));
      _handleError(response);
      final data = jsonDecode(response.body);
      debugPrint('📦 fetchProducts raw: ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
      final list = _extractList(data, listKeys: ['data', 'products', 'product']);
      if (list.isNotEmpty) return list;
    } catch (_) {
      // fallback: extract from categories
    }
    return await _fetchProductsFromCategories();
  }

  Future<List<dynamic>> _fetchProductsFromCategories() async {
    final cats = await fetchCategoriesWithProducts();
    final all = <dynamic>[];
    for (var cat in cats) {
      if (cat is Map && cat['products'] is List) {
        for (var prod in cat['products'] as List) {
          if (prod is Map) {
            final p = Map<String, dynamic>.from(prod);
            if (p['category_id'] == null && cat['id'] != null) {
              p['category_id'] = cat['id'].toString();
            }
            all.add(p);
          }
        }
      }
    }
    return all;
  }

  Future<Map<String, dynamic>> storeProduct(
      Map<String, dynamic> productData) async {
    final url = Uri.parse('$_baseUrl/api/products');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(productData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> showProduct(String id) async {
    final url = Uri.parse('$_baseUrl/api/products/$id');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> updateProduct(
      String id, Map<String, dynamic> productData) async {
    final url = Uri.parse('$_baseUrl/api/products/$id');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(productData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<void> deleteProduct(String id) async {
    final url = Uri.parse('$_baseUrl/api/products/$id');
    final response = await http.delete(url, headers: _headers(withAuth: true));
    _handleError(response);
  }

  Future<Map<String, dynamic>> toggleProductStatus(String id) async {
    final url = Uri.parse('$_baseUrl/api/products/$id/toggle-status');
    final response = await http.put(url, headers: _headers(withAuth: true));
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  // ─────────────────────────────────────────────────────────────
  // OFFERS
  //   GET  /api/offers
  //   GET  /api/offers/{id}     → show offer
  //   POST /api/offers          → store offer
  //   DEL  /api/offers/{id}     → delete offer
  // ─────────────────────────────────────────────────────────────

  Future<List<dynamic>> fetchOffers() async {
    final url = Uri.parse('$_baseUrl/api/offers');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    debugPrint('📦 fetchOffers raw: ${response.body.substring(0, response.body.length > 400 ? 400 : response.body.length)}');

    if (data is List) return data;

    if (data is Map) {
      final outer = data['data'];

      // Case: data.data is a List
      if (outer is List) {
        // Sub-case: data.data[0] is a wrapper {status_code, data: [...actual offers...]}
        if (outer.isNotEmpty && outer[0] is Map) {
          final first = outer[0] as Map;
          // Detect wrapper by presence of status_code or nested data list
          if (first['status_code'] != null || first['message'] != null) {
            final inner = first['data'];
            if (inner is List) return inner;
          }
        }
        return outer;
      }

      // Case: data.data is a Map
      if (outer is Map) {
        if (outer['offers'] is List) return outer['offers'] as List;
        if (outer['data'] is List) return outer['data'] as List;
      }

      if (data['offers'] is List) return data['offers'] as List;
    }
    return [];
  }

  Future<Map<String, dynamic>> showOffer(String id) async {
    final url = Uri.parse('$_baseUrl/api/offers/$id');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> storeOffer(
      Map<String, dynamic> offerData) async {
    final url = Uri.parse('$_baseUrl/api/offers');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(offerData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<void> deleteOffer(String id) async {
    final url = Uri.parse('$_baseUrl/api/offers/$id');
    final response = await http.delete(url, headers: _headers(withAuth: true));
    _handleError(response);
  }

  // ─────────────────────────────────────────────────────────────
  // ORDERS
  //   GET  /api/orders/all         → admin: all orders
  //   GET  /api/orders/my-orders   → customer: my orders
  //   POST /api/orders             → create order
  //   GET  /api/orders/{id}        → show order
  //   PUT  /api/orders/{id}        → update order status
  // ─────────────────────────────────────────────────────────────

  Future<List<dynamic>> fetchOrders(bool isAdmin) async {
    final path = isAdmin ? 'api/orders/all' : 'api/orders/my-orders';
    final url = Uri.parse('$_baseUrl/$path');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final decoded = jsonDecode(response.body);
    debugPrint('📋 fetchOrders raw: ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
    return _extractList(decoded, listKeys: ['data', 'orders']);
  }

  Future<Map<String, dynamic>> createOrder(
      Map<String, dynamic> orderData) async {
    final url = Uri.parse('$_baseUrl/api/orders');
    debugPrint('📤 createOrder payload: ${jsonEncode(orderData)}');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(orderData),
    );
    debugPrint('📤 createOrder response (${response.statusCode}): ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> showOrder(String id) async {
    final url = Uri.parse('$_baseUrl/api/orders/$id');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    final url = Uri.parse('$_baseUrl/api/orders/$orderId');
    final response = await http.put(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode({'status': newStatus}),
    );
    _handleError(response);
  }

  // ─────────────────────────────────────────────────────────────
  // CARTS
  //   GET  /api/cart               → my cart
  //   POST /api/cart               → add to cart
  //   POST /api/cart/{id}          → update cart item
  //   DEL  /api/cart/{id}          → delete cart item
  //   DEL  /api/cart               → clear cart
  //   GET  /api/carts              → get users carts (admin)
  // ─────────────────────────────────────────────────────────────

  Future<List<dynamic>> fetchCart() async {
    final url = Uri.parse('$_baseUrl/api/cart');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final decoded = jsonDecode(response.body);
    debugPrint('🛒 fetchCart raw: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
    return _extractList(decoded, listKeys: ['data', 'cart', 'cart_items', 'items']);
  }

  Future<Map<String, dynamic>> addToCart({
    required int productId,
    required int quantity,
    required double price,
  }) async {
    final url = Uri.parse('$_baseUrl/api/cart');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'product_id': productId,
        'number_of_units': quantity,
        'unit_price': price,
      }),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> updateCartItem({
    required int cartItemId,
    required int quantity,
    required double price,
  }) async {
    final url = Uri.parse('$_baseUrl/api/cart/$cartItemId');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'number_of_units': quantity,
        'unit_price': price,
      }),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<void> deleteCartItem(int cartItemId) async {
    final url = Uri.parse('$_baseUrl/api/cart/$cartItemId');
    final response = await http.delete(url, headers: _headers(withAuth: true));
    _handleError(response);
  }

  Future<void> clearCart() async {
    final url = Uri.parse('$_baseUrl/api/cart');
    final response = await http.delete(url, headers: _headers(withAuth: true));
    _handleError(response);
  }

  Future<List<dynamic>> fetchAllUsersCarts() async {
    final url = Uri.parse('$_baseUrl/api/carts');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    if (data is List) return data;
    if (data is Map && data['data'] != null) return data['data'] as List;
    return [];
  }

  // ─────────────────────────────────────────────────────────────
  // SETTINGS
  //   GET  /api/settings
  //   PUT  /api/settings
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> fetchSettings() async {
    final url = Uri.parse('$_baseUrl/api/settings');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    debugPrint('⚙️ fetchSettings raw: ${response.body.substring(0, response.body.length > 400 ? 400 : response.body.length)}');
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> updateSettings(
      Map<String, dynamic> settings) async {
    final url = Uri.parse('$_baseUrl/api/settings');
    final response = await http.put(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(settings),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  // ─────────────────────────────────────────────────────────────
  // STATISTICS
  //   GET  /api/statistics
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> fetchStatistics() async {
    final url = Uri.parse('$_baseUrl/api/statistics');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  // ─────────────────────────────────────────────────────────────
  // TARGETS
  //   GET  /api/targets
  //   POST /api/targets          → create target
  //   GET  /api/targets/{id}     → show target
  //   POST /api/targets/{id}     → update target
  //   DEL  /api/targets/{id}     → delete target
  // ─────────────────────────────────────────────────────────────

  Future<List<dynamic>> fetchTargets() async {
    final url = Uri.parse('$_baseUrl/api/targets');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    debugPrint('🎯 fetchTargets raw: ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
    return _extractList(data, listKeys: ['data', 'targets']);
  }

  // ─────────────────────────────────────────────────────────────
  // USER TARGETS
  //   GET  /api/user-targets          → targets assigned to the user
  //   GET  /api/user-monthly-targets  → monthly targets for the user
  // ─────────────────────────────────────────────────────────────

  Future<List<dynamic>> fetchUserTargets() async {
    final url = Uri.parse('$_baseUrl/api/user-targets');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    debugPrint('🎯 fetchUserTargets raw: ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
    return _extractList(data, listKeys: ['data', 'targets', 'user_targets']);
  }

  Future<List<dynamic>> fetchUserMonthlyTargets() async {
    final url = Uri.parse('$_baseUrl/api/user-monthly-targets');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    final data = jsonDecode(response.body);
    debugPrint('🎯 fetchUserMonthlyTargets raw: ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
    return _extractList(data, listKeys: ['data', 'targets', 'monthly_targets']);
  }

  Future<Map<String, dynamic>> createTarget(
      Map<String, dynamic> targetData) async {
    final url = Uri.parse('$_baseUrl/api/targets');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(targetData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> showTarget(String id) async {
    final url = Uri.parse('$_baseUrl/api/targets/$id');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> updateTarget(
      String id, Map<String, dynamic> targetData) async {
    final url = Uri.parse('$_baseUrl/api/targets/$id');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(targetData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<void> deleteTarget(String id) async {
    final url = Uri.parse('$_baseUrl/api/targets/$id');
    final response = await http.delete(url, headers: _headers(withAuth: true));
    _handleError(response);
  }

  // ─────────────────────────────────────────────────────────────
  // WALLETS
  //   GET  /api/wallet           → my wallet
  //   POST /api/wallet/add       → add to wallet
  //   POST /api/wallet           → wallet action
  // ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> fetchMyWallet() async {
    final url = Uri.parse('$_baseUrl/api/wallet');
    final response = await http.get(url, headers: _headers(withAuth: true));
    _handleError(response);
    debugPrint('💰 fetchMyWallet raw: ${response.body.substring(0, response.body.length > 400 ? 400 : response.body.length)}');
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> addToWallet(
      Map<String, dynamic> walletData) async {
    final url = Uri.parse('$_baseUrl/api/wallet/add');
    debugPrint('💰 addToWallet payload: ${jsonEncode(walletData)}');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(walletData),
    );
    debugPrint('💰 addToWallet response (${response.statusCode}): ${response.body.substring(0, response.body.length > 300 ? 300 : response.body.length)}');
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }

  Future<Map<String, dynamic>> walletAction(
      Map<String, dynamic> walletData) async {
    final url = Uri.parse('$_baseUrl/api/wallet');
    final response = await http.post(
      url,
      headers: _headers(withAuth: true),
      body: jsonEncode(walletData),
    );
    _handleError(response);
    return Map<String, dynamic>.from(jsonDecode(response.body));
  }
}
