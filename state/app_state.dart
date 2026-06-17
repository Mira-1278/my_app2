import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/order.dart';
import '../services/api_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AppState — single source of truth, wires every API endpoint
// ─────────────────────────────────────────────────────────────────────────────

class AppState extends ChangeNotifier {
  final ApiService _api = ApiService();
  ApiService get api => _api;

  // ── Lists ─────────────────────────────────────────────────────────────────
  List<Category> _categories = [];
  List<Product> _products = [];
  final List<Order> _orders = [];
  final List<Map<String, String>> _banners = [];

  List<Category> get categories => _categories;
  List<Product> get products => _products;
  List<Order> get orders => _orders;
  List<Map<String, String>> get banners => _banners;

  // ── Auth ──────────────────────────────────────────────────────────────────
  bool _isLoggedIn = false;
  bool _isAdmin = false;
  String _userName = 'عميلنا العزيز';
  String _userPhone = '';
  String _shopName = '';
  String _deliveryAddress = 'المنزل - شارع النخيل، المعادي، القاهرة';
  double? _userLatitude;
  double? _userLongitude;
  String _supportPhone = '01556088817';
  double _totalOrdersPriceInCurrentMonth = 0.0;

  bool get isLoggedIn => _isLoggedIn;
  bool get isAdmin => _isAdmin;
  String get userName => _userName;
  String get userPhone => _userPhone;
  String get shopName => _shopName;
  String get deliveryAddress => _deliveryAddress;
  double? get userLatitude => _userLatitude;
  double? get userLongitude => _userLongitude;
  String get supportPhone => _supportPhone;
  double get totalOrdersPriceInCurrentMonth => _totalOrdersPriceInCurrentMonth;

  // ── Wallet ────────────────────────────────────────────────────────────────
  double _walletBalance = 0.0;
  List<dynamic> _walletTransactions = [];
  double get walletBalance => _walletBalance;
  List<dynamic> get walletTransactions => _walletTransactions;

  // ── Statistics ────────────────────────────────────────────────────────────
  Map<String, dynamic> _statistics = {};
  Map<String, dynamic> get statistics => _statistics;

  // ── Targets ───────────────────────────────────────────────────────────────
  List<dynamic> _targets = [];
  List<dynamic> _userTargets = [];
  List<dynamic> _userMonthlyTargets = [];

  List<dynamic> get targets => _targets;
  List<dynamic> get userTargets => _userTargets;
  List<dynamic> get userMonthlyTargets => _userMonthlyTargets;

  // ── Settings ──────────────────────────────────────────────────────────────
  Map<String, dynamic> _settings = {};
  Map<String, dynamic> get settings => _settings;

  // ── Offers ────────────────────────────────────────────────────────────────
  List<dynamic> _offers = [];
  List<dynamic> get offers => _offers;

  // ── Customers (admin) ─────────────────────────────────────────────────────
  List<dynamic> _customers = [];
  List<dynamic> get customers => _customers;

  // ── Delivery Boys (admin) ─────────────────────────────────────────────────
  List<dynamic> _deliveryBoys = [];
  List<dynamic> get deliveryBoys => _deliveryBoys;

  // ── All Users Carts (admin) ───────────────────────────────────────────────
  List<dynamic> _allUsersCarts = [];
  List<dynamic> get allUsersCarts => _allUsersCarts;

  // ─────────────────────────────────────────────────────────────────────────
  // Constructor — seed default banners + sample data as offline fallback
  // ─────────────────────────────────────────────────────────────────────────
  AppState() {
    _categories = [];
    _products = [];

    _banners.addAll([
      {
        'title': 'عصير طبيعي\n100% طازج يومياً',
        'imageUrl':
            'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?w=500&auto=format&fit=crop&q=60',
        'tag': 'عرض اليوم',
      },
      {
        'title': 'سلطات طازجة ومغذية\nخصم 10% اليوم',
        'imageUrl':
            'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=500&auto=format&fit=crop&q=60',
        'tag': 'عرض خاص',
      },
    ]);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Init — restore session then load fresh data
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> init() async {
    await _api.init();

    // Load cached settings immediately on startup
    final p = _api.prefs;
    if (p != null) {
      final cached = p.getString('app_settings_cache');
      if (cached != null) {
        try {
          _settings = Map<String, dynamic>.from(jsonDecode(cached));
          if (_settings['support_phone'] != null) {
            _supportPhone = _settings['support_phone'].toString();
          } else if (_settings['phone_number'] != null) {
            _supportPhone = _settings['phone_number'].toString();
          }
        } catch (e) {
          debugPrint('init settings cache error: $e');
        }
      }
    }

    if (!_api.isAuthenticated) return;

    _isLoggedIn = true;
    _restoreFromPrefs();
    notifyListeners();

    try {
      await refreshUserProfile();
    } catch (e) {
      debugPrint('Profile refresh failed: $e');
      if (_isUnauthorised(e)) {
        await logout();
        return;
      }
    }

    await loadInitialData();
  }

  bool _isUnauthorised(Object e) {
    final msg = e.toString();
    return msg.contains('401') || msg.contains('Unauthenticated');
  }

  void _restoreFromPrefs() {
    final p = _api.prefs;
    if (p == null) return;
    _userName = p.getString('user_name') ?? 'عميلنا العزيز';
    _userPhone = p.getString('user_phone') ?? '';
    _shopName = p.getString('user_shop_name') ?? '';
    _deliveryAddress = p.getString('user_address') ?? _deliveryAddress;
    _userLatitude = p.getDouble('user_latitude');
    _userLongitude = p.getDouble('user_longitude');
    _isAdmin = p.getBool('user_is_admin') ?? false;
  }

  Future<void> refreshUserProfile() async {
    final res = await _api.fetchUserProfile();
    debugPrint('👤 refreshUserProfile raw: $res');
    
    // Handle nested structures: {user: ...}, {data: {user: ...}}, {data: {data: ...}}
    dynamic user = res;
    if (user is Map) {
      if (user['user'] is Map) {
        user = user['user'];
      } else if (user['data'] is Map) {
        final d = user['data'];
        if (d['user'] is Map) {
          user = d['user'];
        } else if (d['data'] is Map) {
          final dd = d['data'];
          if (dd['user'] is Map) {
            user = dd['user'];
          } else {
            user = dd;
          }
        } else {
          user = d;
        }
      }
    }
    if (user is! Map) return;

    debugPrint('👤 Extracted user: $user');

    _userName = user['name']?.toString() ?? _userName;
    _userPhone = user['phone_number']?.toString() ?? _userPhone;
    _shopName = user['shop_name']?.toString() ?? _shopName;
    final apiAddress = user['address']?.toString();
    if (apiAddress != null && apiAddress.isNotEmpty) {
      _deliveryAddress = apiAddress;
    }
    _userLatitude =
        double.tryParse(user['latitude']?.toString() ?? '') ?? _userLatitude;
    _userLongitude =
        double.tryParse(user['longitude']?.toString() ?? '') ?? _userLongitude;
    _totalOrdersPriceInCurrentMonth =
        double.tryParse(user['total_orders_price_in_current_month']?.toString() ?? '0') ?? _totalOrdersPriceInCurrentMonth;
    _isAdmin = user['is_admin'] == true ||
        user['is_admin'] == 1 ||
        user['role'] == 'admin' ||
        _isAdmin;

    await _saveUserCache();
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Load all data after login
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> loadInitialData() async {
    // ─── Step 1: Load settings FIRST (min order, support phone, etc.) ───
    await fetchSettings();

    // ─── Step 2: Load products & categories & offers ───
    await Future.wait([
      fetchCategories(),
      fetchProducts(),
      fetchOffers(),
    ]);

    // Apply offers now that products are loaded
    _applyOffersToProducts();

    // ─── Step 3: Load everything else (including cart) ───
    await Future.wait([
      fetchCart(),
      fetchOrders(),
      fetchUserTargets(),
      fetchUserMonthlyTargets(),
      fetchWallet(),
      fetchTargets(), // All users need targets (for wallet goals screen)
      if (_isAdmin) fetchStatistics(),
      if (_isAdmin) fetchCustomers(),
      if (_isAdmin) fetchDeliveryBoys(),
      if (_isAdmin) fetchAllUsersCarts(),
    ]);

    debugPrint('✅ loadInitialData complete: ${_products.length} products, ${_categories.length} categories, ${_offers.length} offers, userTargets=${_userTargets.length}, allTargets=${_targets.length}');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Prefs cache helpers
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _saveUserCache() async {
    final p = _api.prefs;
    if (p == null) return;
    await p.setString('user_name', _userName);
    await p.setString('user_phone', _userPhone);
    await p.setString('user_shop_name', _shopName);
    await p.setString('user_address', _deliveryAddress);
    if (_userLatitude != null) {
      await p.setDouble('user_latitude', _userLatitude!);
    }
    if (_userLongitude != null) {
      await p.setDouble('user_longitude', _userLongitude!);
    }
    await p.setBool('user_is_admin', _isAdmin);
  }

  Future<void> _clearUserCache() async {
    final p = _api.prefs;
    if (p == null) return;
    for (final key in [
      'user_name',
      'user_phone',
      'user_shop_name',
      'user_address',
      'user_latitude',
      'user_longitude',
      'user_is_admin',
    ]) {
      await p.remove(key);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AUTH
  // ─────────────────────────────────────────────────────────────────────────

  /// Extract user Map from any nested API response
  Map<String, dynamic> _extractUser(Map<String, dynamic> res) {
    // Try direct: {user: {...}}
    if (res['user'] is Map) return Map<String, dynamic>.from(res['user'] as Map);
    
    // Try: {data: {user: {...}}}
    if (res['data'] is Map) {
      final d = res['data'] as Map;
      if (d['user'] is Map) return Map<String, dynamic>.from(d['user'] as Map);
      // Try: {data: {data: {user: {...}}}}
      if (d['data'] is Map) {
        final dd = d['data'] as Map;
        if (dd['user'] is Map) return Map<String, dynamic>.from(dd['user'] as Map);
        // {data: {data: {...actual user fields...}}}
        if (dd['name'] != null || dd['phone_number'] != null) {
          return Map<String, dynamic>.from(dd);
        }
      }
      // {data: {...actual user fields...}}
      if (d['name'] != null || d['phone_number'] != null) {
        return Map<String, dynamic>.from(d);
      }
    }
    
    // Fallback: res itself has user fields
    return res;
  }
  Future<bool> login(String phone, String password) async {
    final res = await _api.login(phone, password);
    debugPrint('🔑 login response: $res');
    final user = _extractUser(res);

    _isLoggedIn = true;
    _userName = user['name']?.toString() ?? 'عميلنا العزيز';
    _userPhone = user['phone_number']?.toString() ?? phone;
    _shopName = user['shop_name']?.toString() ?? '';
    final apiAddr = user['address']?.toString();
    if (apiAddr != null && apiAddr.isNotEmpty) {
      _deliveryAddress = apiAddr;
    }
    _userLatitude = double.tryParse(user['latitude']?.toString() ?? '');
    _userLongitude = double.tryParse(user['longitude']?.toString() ?? '');
    _totalOrdersPriceInCurrentMonth = double.tryParse(user['total_orders_price_in_current_month']?.toString() ?? '0') ?? 0.0;
    _isAdmin = user['is_admin'] == true ||
        user['is_admin'] == 1 ||
        user['role'] == 'admin';

    await _saveUserCache();
    await loadInitialData();
    notifyListeners();
    return true;
  }

  Future<bool> signUp(
    String name,
    String phone,
    String shopName,
    String address,
    double? lat,
    double? lng,
    String password, {
    bool isAdmin = false,
  }) async {
    final res = await _api.register(
      name: name,
      phone: phone,
      password: password,
      latitude: lat ?? 30.0,
      longitude: lng ?? 31.0,
      shopName: shopName,
      address: address,
    );
    final user = _extractUser(res);

    _isLoggedIn = true;
    _isAdmin = isAdmin ||
        user['is_admin'] == true ||
        user['is_admin'] == 1 ||
        user['role'] == 'admin';
    _userName = user['name']?.toString() ?? name;
    _userPhone = user['phone_number']?.toString() ?? phone;
    _shopName = user['shop_name']?.toString() ?? shopName;
    final apiAddr = user['address']?.toString();
    if (apiAddr != null && apiAddr.isNotEmpty) {
      _deliveryAddress = apiAddr;
    } else {
      _deliveryAddress = address;
    }
    _userLatitude = lat;
    _userLongitude = lng;
    _totalOrdersPriceInCurrentMonth = double.tryParse(user['total_orders_price_in_current_month']?.toString() ?? '0') ?? 0.0;

    await _saveUserCache();
    await loadInitialData();
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {}
    _isLoggedIn = false;
    _isAdmin = false;
    _userName = 'عميلنا العزيز';
    _userPhone = '';
    _shopName = '';
    _userLatitude = null;
    _userLongitude = null;
    _cart.clear();
    _cartItemIds.clear();
    _orders.clear();
    _walletBalance = 0;
    _walletTransactions = [];
    _targets = [];
    _userMonthlyTargets = [];
    _offers = [];
    _statistics = {};
    await _clearUserCache();
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PROFILE
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> updateProfile(
      String newName, String newPhone, String newShopName) async {
    _userName = newName;
    _userPhone = newPhone;
    _shopName = newShopName;
    notifyListeners();

    try {
      await _api.updateProfile(
        name: newName,
        phone: newPhone,
        shopName: newShopName,
        address: _deliveryAddress,
      );
    } catch (e) {
      debugPrint('updateProfile API error: $e');
    }
    await _saveUserCache();
  }

  Future<void> updateLocation(String newAddress, double? lat, double? lng) async {
    _deliveryAddress = newAddress;
    _userLatitude = lat;
    _userLongitude = lng;
    notifyListeners();

    try {
      await _api.updateProfile(
        name: _userName,
        phone: _userPhone,
        shopName: _shopName,
        address: newAddress,
        latitude: lat,
        longitude: lng,
      );
    } catch (e) {
      debugPrint('updateLocation API error: $e');
    }
    await _saveUserCache();
  }

  Future<void> updateAddress(String newAddress) async {
    await updateLocation(newAddress, _userLatitude, _userLongitude);
  }

  void updateSupportPhone(String newPhone) {
    _supportPhone = newPhone;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CUSTOMERS (admin)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchCustomers() async {
    try {
      _customers = await _api.fetchCustomersProfiles();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchCustomers error: $e');
    }
  }

  Future<void> fetchAllUsersCarts() async {
    if (!_isAdmin) return;
    try {
      _allUsersCarts = await _api.fetchAllUsersCarts();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchAllUsersCarts error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DELIVERY BOYS (admin)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchDeliveryBoys() async {
    try {
      _deliveryBoys = await _api.fetchDeliveryBoys();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchDeliveryBoys error: $e');
    }
  }

  Future<void> addDeliveryBoy(Map<String, dynamic> data) async {
    await _api.storeDeliveryBoy(data);
    await fetchDeliveryBoys();
  }

  Future<void> updateDeliveryBoy(int id, Map<String, dynamic> data) async {
    await _api.updateDeliveryBoy(id, data);
    await fetchDeliveryBoys();
  }

  Future<void> deleteDeliveryBoy(int id) async {
    await _api.deleteDeliveryBoy(id);
    await fetchDeliveryBoys();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CATEGORIES
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchCategories() async {
    try {
      final raw = await _api.fetchCategories();
      if (raw.isNotEmpty) {
        _categories = raw.map(_mapCategory).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('fetchCategories error: $e');
    }
  }

  Category _mapCategory(dynamic json) {
    String? imgUrl;
    if (json['media'] is List && (json['media'] as List).isNotEmpty) {
      imgUrl = json['media'][0]['original_url']?.toString();
    }
    imgUrl = _fixUrl(imgUrl);

    final name = (json['name'] ?? '').toString();
    final nameLower = name.toLowerCase();

    if (imgUrl == null || imgUrl.isEmpty || imgUrl.contains('localhost')) {
      if (nameLower.contains('عصير') || nameLower.contains('عصائر')) {
        imgUrl = 'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?w=500&q=80';
      } else if (nameLower.contains('سلط')) {
        imgUrl = 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=500&q=80';
      } else if (nameLower.contains('مشو') || nameLower.contains('لحم')) {
        imgUrl = 'https://images.unsplash.com/photo-1529193591184-b1d58069ecdd?w=500&q=80';
      } else if (nameLower.contains('حلو') || nameLower.contains('حلويات')) {
        imgUrl = 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=500&q=80';
      } else if (nameLower.contains('فاكه') || nameLower.contains('فواك')) {
        imgUrl = 'https://images.unsplash.com/photo-1610832958506-aa56368176cf?w=500&q=80';
      } else if (nameLower.contains('خضار') || nameLower.contains('خضروات')) {
        imgUrl = 'https://images.unsplash.com/photo-1597362925123-77861d3fbac7?w=500&q=80';
      } else if (nameLower.contains('جبن') || nameLower.contains('ألبان') || nameLower.contains('لبن')) {
        imgUrl = 'https://images.unsplash.com/photo-1486299267070-83823f5448dd?w=500&q=80';
      } else if (nameLower.contains('مخبوز') || nameLower.contains('خبز')) {
        imgUrl = 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=500&q=80';
      } else if (nameLower.contains('مكسر') || nameLower.contains('تسالي')) {
        imgUrl = 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=500&q=80';
      } else if (nameLower.contains('مشروب')) {
        imgUrl = 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=500&q=80';
      } else if (nameLower.contains('منظف') || nameLower.contains('عناية')) {
        imgUrl = 'https://images.unsplash.com/photo-1581578731548-c64695cc6952?w=500&q=80';
      } else if (nameLower.contains('كرتون') || nameLower.contains('جملة') || nameLower.contains('معلب')) {
        imgUrl = 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&q=80';
      } else {
        imgUrl = 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&q=80';
      }
    }

    String icon = '🛒';
    if (nameLower.contains('عصير') || nameLower.contains('مشروب')) {
      icon = '🥤';
    } else if (nameLower.contains('سلط')) {
      icon = '🥗';
    } else if (nameLower.contains('فاكه') || nameLower.contains('فواك')) {
      icon = '🍎';
    } else if (nameLower.contains('خضار') || nameLower.contains('خضروات')) {
      icon = '🥦';
    } else if (nameLower.contains('لبن') || nameLower.contains('ألبان')) {
      icon = '🥛';
    } else if (nameLower.contains('مخبوز') || nameLower.contains('خبز')) {
      icon = '🍞';
    } else if (nameLower.contains('مكسر')) {
      icon = '🥜';
    } else if (nameLower.contains('معلب')) {
      icon = '🥫';
    } else if (nameLower.contains('منظف')) {
      icon = '🧼';
    } else if (nameLower.contains('حلو') || nameLower.contains('حلويات')) {
      icon = '🍰';
    } else if (nameLower.contains('مشوي') || nameLower.contains('لحم')) {
      icon = '🍖';
    }

    return Category(
      id: json['id'].toString(),
      name: json['name'] ?? '',
      icon: icon,
      imageUrl: imgUrl,
    );
  }

  void addCategory(Category category) {
    _categories.add(category);
    notifyListeners();
  }

  void updateCategory(String id, String newName, String newIcon) {
    final i = _categories.indexWhere((c) => c.id == id);
    if (i != -1) {
      _categories[i] = Category(id: id, name: newName, icon: newIcon);
      notifyListeners();
    }
  }

  void deleteCategory(String id) {
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PRODUCTS
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchProducts() async {
    try {
      final raw = await _api.fetchProducts();
      if (raw.isNotEmpty) {
        _products = raw.map(_mapProduct).toList();
        _applyOffersToProducts();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('fetchProducts error: $e');
    }
  }

  void _applyOffersToProducts() {
    if (_products.isEmpty || _offers.isEmpty) return;
    debugPrint('🏷️ Applying ${_offers.length} offers to ${_products.length} products');
    for (final offer in _offers) {
      if (offer is! Map) continue;
      final productId = offer['product_id']?.toString()
          ?? offer['product']?['id']?.toString();
      if (productId == null) {
        debugPrint('🏷️ SKIPPED offer (no product_id): $offer');
        continue;
      }
      final priceAfterDiscount = double.tryParse(
          offer['price_after_discount']?.toString() ?? '');
      if (priceAfterDiscount == null) {
        debugPrint('🏷️ SKIPPED offer for product $productId (no price_after_discount)');
        continue;
      }

      final productIndex = _products.indexWhere((p) => p.id == productId);
      if (productIndex != -1) {
        final p = _products[productIndex];
        final double originalPrice = p.price;
        final discountPercent = originalPrice > 0
            ? (((originalPrice - priceAfterDiscount) / originalPrice) * 100)
                .round()
            : 0;

        _products[productIndex] = p.copyWith(
          price: priceAfterDiscount,
          discountPercent: discountPercent > 0 ? discountPercent : 0,
          maxQuantity: int.tryParse(
                  offer['product']?['max_quantity']?.toString() ?? '') ??
              p.maxQuantity,
        );
        debugPrint('🏷️ Applied offer to product $productId: ${p.price} → $priceAfterDiscount (-$discountPercent%)');
      } else {
        debugPrint('🏷️ SKIPPED offer for product $productId — not found in products list');
      }
    }
  }

  Product _mapProduct(dynamic json) {
    String imgUrl = '';
    if (json['media'] is List && (json['media'] as List).isNotEmpty) {
      imgUrl = json['media'][0]['original_url']?.toString() ?? '';
    }
    if (imgUrl.isEmpty) {
      imgUrl = json['image_url']?.toString() ??
          json['imageUrl']?.toString() ??
          'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?w=500&auto=format&fit=crop&q=60';
    }
    imgUrl = _fixUrl(imgUrl) ?? imgUrl;

    final price = double.tryParse(json['unit_price']?.toString() ??
            json['price']?.toString() ??
            '0') ??
        0.0;

    return Product(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: price,
      imageUrl: imgUrl,
      rating: double.tryParse(json['rating']?.toString() ?? '') ?? 4.5,
      unit: json['unit']?.toString() ?? 'قطعة',
      category:
          json['category_id']?.toString() ?? json['category']?.toString() ?? '',
      discountPercent: int.tryParse(json['discount_percent']?.toString() ??
              json['discountPercent']?.toString() ??
              '0') ??
          0,
      stock: int.tryParse(json['stock']?.toString() ?? '9999') ?? 9999,
      maxQuantity: int.tryParse(json['max_quantity']?.toString() ?? ''),
      isAvailable: json['is_available'] == true || json['is_available'] == 1 || json['is_available']?.toString() == '1' || json['is_available']?.toString() == 'true',
    );
  }

  void addProduct(Product product) {
    _products.add(product);
    notifyListeners();
  }

  Future<void> createProduct(Map<String, dynamic> data) async {
    try {
      await _api.storeProduct(data);
      await fetchProducts();
    } catch (e) {
      debugPrint('createProduct error: $e');
      rethrow;
    }
  }

  Future<void> updateProduct(Product updated) async {
    try {
      final Map<String, dynamic> data = {
        'name': updated.name,
        'description': updated.description,
        'price': updated.price,
        'category': updated.category,
        'stock': updated.stock,
        'unit': updated.unit,
        'image': updated.imageUrl,
        'is_available': updated.isAvailable,
        'max_quantity': updated.maxQuantity,
      };
      
      // Update locally first for fast UI
      final i = _products.indexWhere((p) => p.id == updated.id);
      if (i != -1) {
        _products[i] = updated;
        notifyListeners();
      }

      await _api.updateProduct(updated.id, data);
      await fetchProducts(); // Refresh to ensure sync
    } catch (e) {
      debugPrint('updateProduct error: $e');
    }
  }

  Future<void> deleteProduct(String id) async {
    try {
      _products.removeWhere((p) => p.id == id);
      notifyListeners();
      await _api.deleteProduct(id);
    } catch (e) {
      debugPrint('deleteProduct error: $e');
    }
  }

  Future<void> toggleProductAvailability(String id) async {
    try {
      // Optimistic update
      final i = _products.indexWhere((p) => p.id == id);
      if (i != -1) {
        _products[i].isAvailable = !_products[i].isAvailable;
        notifyListeners();
      }
      
      await _api.toggleProductStatus(id);
    } catch (e) {
      debugPrint('toggleProductAvailability error: $e');
      // Revert on error
      final i = _products.indexWhere((p) => p.id == id);
      if (i != -1) {
        _products[i].isAvailable = !_products[i].isAvailable;
        notifyListeners();
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // OFFERS
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchOffers() async {
    try {
      _offers = await _api.fetchOffers();
      _applyOffersToProducts();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchOffers error: $e');
    }
  }

  Future<void> addOffer(Map<String, dynamic> data) async {
    await _api.storeOffer(data);
    await fetchOffers();
  }

  Future<void> deleteOffer(String id) async {
    await _api.deleteOffer(id);
    await fetchOffers();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ORDERS
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchOrders() async {
    try {
      final raw = await _api.fetchOrders(_isAdmin);
      _orders.clear();
      for (final json in raw) {
        _orders.add(_mapOrder(json));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('fetchOrders error: $e');
    }
  }

  Order _mapOrder(dynamic json) {
    final items = <OrderItem>[];
    if (json['products'] is List) {
      for (final p in json['products'] as List) {
        final productId = p['id']?.toString() ?? '';
        final pivot = p['pivot'] ?? {};
        final qty =
            int.tryParse(pivot['number_of_units']?.toString() ?? '1') ?? 1;
        final price = double.tryParse(pivot['unit_price']?.toString() ??
                p['unit_price']?.toString() ??
                '0') ??
            0.0;
        final product = _products.firstWhere(
          (pr) => pr.id == productId,
          orElse: () => Product(
            id: productId,
            name: p['name']?.toString() ?? 'منتج',
            description: p['description']?.toString() ?? '',
            price: price,
            imageUrl: p['image_url']?.toString() ?? '',
            rating: 4.5,
            unit: p['unit']?.toString() ?? '',
            category: p['category_id']?.toString() ?? '',
          ),
        );
        items.add(OrderItem(product: product, quantity: qty));
      }
    }
    return Order(
      id: json['id'].toString(),
      clientName: json['user']?['name']?.toString() ?? _userName,
      clientPhone: json['user']?['phone_number']?.toString() ?? _userPhone,
      clientAddress: json['user']?['address']?.toString() ?? _deliveryAddress,
      paymentMethod: json['payment_method']?.toString() ?? 'كاش عند الاستلام',
      dateTime: json['created_at'] != null
          ? _formatDate(json['created_at'].toString())
          : 'اليوم',
      status: json['status']?.toString() ?? 'جديد',
      items: items,
      deliveryFee:
          double.tryParse(json['delivery_fee']?.toString() ?? '0') ?? 0.0,
    );
  }

  Future<bool> addOrder(Order order) async {
    try {
      final itemsList = order.items
          .map((i) => {'product_id': i.product.id, 'quantity': i.quantity})
          .toList();

      final orderPayload = <String, dynamic>{
        'client_name': order.clientName,
        'client_phone': order.clientPhone,
        'client_address': order.clientAddress,
        'payment_method': order.paymentMethod,
        'items': itemsList,
        'delivery_fee': order.deliveryFee,
        'status': order.status,
      };

      // Add wallet fields if wallet is being used
      if (order.useWallet == true && (order.walletDiscount ?? 0) > 0) {
        orderPayload['use_wallet'] = true;
        orderPayload['wallet_amount'] = order.walletDiscount;
        orderPayload['wallet_deduction'] = order.walletDiscount;
        orderPayload['wallet_payment'] = order.walletPayment;
      }

      await _api.createOrder(orderPayload);

      await fetchOrders();
      await fetchWallet();
      await fetchUserTargets();
      await fetchUserMonthlyTargets();
      await refreshUserProfile();

      // تحقق تلقائي من الأهداف المحققة وأضف المكافأة
      try {
        // نتحقق من user-targets اللي فيها current_amount فعلي للمستخدم
        for (final t in _userTargets) {
          if (t is! Map) continue;
          final targetAmount = double.tryParse(
                  t['goal']?.toString() ?? t['target_amount']?.toString() ?? '0') ?? 0.0;
          final currentAmount =
              double.tryParse(t['current_amount']?.toString() ?? '0') ?? 0.0;
          final rewardAmount = double.tryParse(
                  t['points']?.toString() ?? t['reward_amount']?.toString() ?? '0') ?? 0.0;
          final isRewarded =
              t['is_rewarded'] == true || t['is_rewarded'] == 1 || t['is_rewarded'] == '1';

          if (targetAmount > 0 && currentAmount >= targetAmount && rewardAmount > 0 && !isRewarded) {
            final targetId = t['id']?.toString() ?? '';
            if (targetId.isNotEmpty) {
              await claimTargetReward(
                targetId,
                rewardAmount,
                'مكافأة هدف: ${targetAmount.toStringAsFixed(0)} جنيه مشتريات',
              );
            }
          }
        }
        // نتحقق من user-monthly-targets
        for (final t in _userMonthlyTargets) {
          if (t is! Map) continue;
          final targetAmount = double.tryParse(
                  t['goal']?.toString() ?? t['target_amount']?.toString() ?? '0') ?? 0.0;
          final currentAmount =
              double.tryParse(t['current_amount']?.toString() ?? '0') ?? _totalOrdersPriceInCurrentMonth;
          final rewardAmount = double.tryParse(
                  t['points']?.toString() ?? t['reward_amount']?.toString() ?? '0') ?? 0.0;
          final isRewarded =
              t['is_rewarded'] == true || t['is_rewarded'] == 1 || t['is_rewarded'] == '1';

          if (targetAmount > 0 && currentAmount >= targetAmount && rewardAmount > 0 && !isRewarded) {
            final targetId = t['id']?.toString() ?? '';
            if (targetId.isNotEmpty) {
              await claimTargetReward(
                targetId,
                rewardAmount,
                'مكافأة شهرية: ${targetAmount.toStringAsFixed(0)} جنيه مشتريات',
              );
            }
          }
        }
      } catch (targetErr) {
        debugPrint('Auto-claim rewards after order error: $targetErr');
      }

      await clearCart();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('addOrder API error: $e');
      rethrow;
    }
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    final i = _orders.indexWhere((o) => o.id == orderId);
    if (i != -1) {
      _orders[i].status = newStatus;
      notifyListeners();
    }
    try {
      await _api.updateOrderStatus(orderId, newStatus);
    } catch (e) {
      debugPrint('updateOrderStatus API error: $e');
    }
  }

  void updateOrderItemQuantity(String orderId, String productId, int newQty) {
    final oi = _orders.indexWhere((o) => o.id == orderId);
    if (oi == -1) return;
    final items = _orders[oi].items;
    final ii = items.indexWhere((i) => i.product.id == productId);
    if (ii == -1) return;
    if (newQty <= 0) {
      items.removeAt(ii);
    } else {
      items[ii].quantity = newQty;
    }
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CART
  // ─────────────────────────────────────────────────────────────────────────

  final Map<String, int> _cart = {};
  final Map<String, int> _cartItemIds = {};
  final Map<String, double> _cartPrices = {}; // prices from cart API for subtotal fallback

  Map<String, int> get cart => _cart;

  List<Product> get cartProducts => _cart.keys
      .where((id) => _products.any((p) => p.id == id))
      .map((id) => _products.firstWhere((p) => p.id == id))
      .toList();

  int getProductQuantity(String productId) => _cart[productId] ?? 0;

  Future<void> fetchCart() async {
    if (!_isLoggedIn) return;
    try {
      final raw = await _api.fetchCart();
      debugPrint('🛒 fetchCart got ${raw.length} items');
      _cart.clear();
      _cartItemIds.clear();
      _cartPrices.clear();
      for (final json in raw) {
        debugPrint('🛒 cart item: $json');
        // Try both "product_id" and nested "product" -> "id"
        final productId = json['product_id']?.toString()
            ?? json['product']?['id']?.toString();
        final cartItemId = int.tryParse(json['id']?.toString() ?? '');
        final units =
            int.tryParse(json['number_of_units']?.toString() ?? '1') ?? 1;
        // Store unit price from cart item for subtotal fallback
        final unitPrice = double.tryParse(
          json['unit_price']?.toString()
          ?? json['price']?.toString()
          ?? json['product']?['unit_price']?.toString()
          ?? json['product']?['price']?.toString()
          ?? '0') ?? 0.0;
        if (productId != null && cartItemId != null) {
          _cart[productId] = units;
          _cartItemIds[productId] = cartItemId;
          if (unitPrice > 0) _cartPrices[productId] = unitPrice;
          debugPrint('🛒 Added to cart: productId=$productId, qty=$units, cartItemId=$cartItemId, price=$unitPrice');

          // Check if product details exist in memory, if not, parse nested or fetch from API
          final exists = _products.any((p) => p.id == productId);
          if (!exists) {
            if (json['product'] != null) {
              try {
                final prod = _mapProduct(json['product']);
                _products.add(prod);
                if (unitPrice > 0) _cartPrices[productId] = unitPrice; // override with cart price
                debugPrint('🛒 Loaded nested product details for productId=$productId');
              } catch (e) {
                debugPrint('Error mapping nested product: $e');
              }
            } else {
              try {
                final res = await _api.showProduct(productId);
                final prodData = res['data'] ?? res;
                final prod = _mapProduct(prodData);
                _products.add(prod);
                debugPrint('🛒 Fetched missing product details from API for productId=$productId');
              } catch (e) {
                debugPrint('Error fetching product details for productId=$productId: $e');
              }
            }
          }
        } else {
          debugPrint('🛒 SKIPPED item — productId=$productId, cartItemId=$cartItemId');
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('fetchCart error: $e');
    }
  }

  Future<void> addToCart(Product product, {int qty = 1}) async {
    final currentQty = _cart[product.id] ?? 0;
    final maxLimit = product.maxAllowedQuantity;
    final targetQty = (currentQty + qty) > maxLimit ? maxLimit : (currentQty + qty);

    _cart[product.id] = targetQty;
    notifyListeners();

    if (!_isLoggedIn) return;
    try {
      final prodId = int.tryParse(product.id);
      if (prodId == null) return;
      final res = await _api.addToCart(
        productId: prodId,
        quantity: _cart[product.id]!,
        price: product.price,
      );
      final item = res['data']?['data'] ?? res['data'];
      if (item != null && item['id'] != null) {
        _cartItemIds[product.id] = int.parse(item['id'].toString());
      }
      // Store the product price for subtotal fallback
      _cartPrices[product.id] = product.price;
    } catch (e) {
      debugPrint('addToCart API error: $e');
    }
  }

  Future<void> updateQuantity(String productId, int newQty) async {
    final product = _products.firstWhere((p) => p.id == productId,
        orElse: () => _products.first);
    final maxLimit = product.maxAllowedQuantity;
    if (newQty > maxLimit) {
      newQty = maxLimit;
    }

    if (newQty <= 0) {
      _cart.remove(productId);
      _cartPrices.remove(productId);
    } else {
      _cart[productId] = newQty;
      // Update the stored price if we know the product
      if (_cartPrices.containsKey(productId) && product.price > 0) {
        _cartPrices[productId] = product.price;
      }
    }
    notifyListeners();

    if (!_isLoggedIn) return;
    try {
      if (newQty <= 0) {
        final cid = _cartItemIds[productId];
        if (cid != null) {
          await _api.deleteCartItem(cid);
          _cartItemIds.remove(productId);
        }
      } else {
        final cid = _cartItemIds[productId];
        if (cid != null) {
          await _api.updateCartItem(
              cartItemId: cid, quantity: newQty, price: product.price);
        } else {
          final pid = int.tryParse(productId);
          if (pid != null) {
            final res = await _api.addToCart(
                productId: pid, quantity: newQty, price: product.price);
            final item = res['data']?['data'] ?? res['data'];
            if (item != null && item['id'] != null) {
              _cartItemIds[productId] = int.parse(item['id'].toString());
            }
          }
        }
      }
    } catch (e) {
      debugPrint('updateQuantity API error: $e');
    }
  }

  Future<void> removeFromCart(String productId) async {
    _cart.remove(productId);
    _cartPrices.remove(productId);
    notifyListeners();

    if (!_isLoggedIn) return;
    try {
      final cid = _cartItemIds[productId];
      if (cid != null) {
        await _api.deleteCartItem(cid);
        _cartItemIds.remove(productId);
      }
    } catch (e) {
      debugPrint('removeFromCart API error: $e');
    }
  }

  Future<void> clearCart() async {
    _cart.clear();
    _cartItemIds.clear();
    _cartPrices.clear();
    notifyListeners();

    if (!_isLoggedIn) return;
    try {
      await _api.clearCart();
    } catch (e) {
      debugPrint('clearCart API error: $e');
    }
  }

  double get subtotal {
    double total = 0.0;
    _cart.forEach((id, qty) {
      // Try to find the product in _products list (primary source)
      final matches = _products.where((p) => p.id == id);
      if (matches.isNotEmpty) {
        total += matches.first.price * qty;
      } else if (_cartPrices.containsKey(id)) {
        // Fallback: use the price we stored directly from the cart API response
        total += _cartPrices[id]! * qty;
        debugPrint('💰 subtotal fallback price for product $id: ${_cartPrices[id]}');
      }
    });
    return total;
  }

  double get deliveryFee => 0.0;
  double get total => subtotal;
  double get totalSavings {
    double savings = 0.0;
    _cart.forEach((id, qty) {
      final matches = _products.where((p) => p.id == id);
      if (matches.isNotEmpty) {
        final p = matches.first;
        if (p.discountPercent > 0) {
          savings += (p.oldPrice - p.price) * qty;
        }
      }
    });
    return savings;
  }

  /// Total number of product units in cart (e.g. 3 boxes + 2 bottles = 5)
  int get cartItemsCount => _cart.values.fold(0, (s, q) => s + q);

  /// Number of unique products in cart (e.g. 3 boxes + 2 bottles = 2 unique products)
  int get cartUniqueProductsCount => _cart.keys.length;

  // ─────────────────────────────────────────────────────────────────────────
  // FAVOURITES
  // ─────────────────────────────────────────────────────────────────────────

  final Set<String> _favorites = {};
  Set<String> get favorites => _favorites;
  bool isFavorite(String id) => _favorites.contains(id);

  void toggleFavorite(String id) {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SETTINGS
  // ─────────────────────────────────────────────────────────────────────────

  int get minOrderProductsCount {
    final val = _settings['min_order_products_count'];
    if (val != null) {
      return int.tryParse(val.toString()) ?? 1;
    }
    return 1;
  }

  double get minOrderTotalPrice {
    final val = _settings['min_order_total_price'];
    if (val != null) {
      return double.tryParse(val.toString()) ?? 0.0;
    }
    return 0.0; // No minimum by default
  }

  Map<String, dynamic> _parseSettings(Map<String, dynamic> raw) {
    debugPrint('⚙️ _parseSettings input keys: ${raw.keys.toList()}');
    dynamic current = raw;
    
    // Unwrap nested data layers (up to 4 levels deep)
    for (int i = 0; i < 4; i++) {
      if (current is Map) {
        // Check for 'settings' key directly
        if (current['settings'] is Map) {
          current = current['settings'];
          continue;
        }
        if (current['data'] != null) {
          final inner = current['data'];
          // Handle array wrapper: data: [{status_code, data: {...settings...}}]
          if (inner is List && inner.isNotEmpty && inner[0] is Map) {
            final first = inner[0] as Map;
            if (first['data'] is Map) {
              current = first['data'];
              continue;
            } else if (first['data'] is List && (first['data'] as List).isNotEmpty) {
              final innerFirst = (first['data'] as List)[0];
              if (innerFirst is Map) {
                current = innerFirst;
                continue;
              }
            } else if (first.containsKey('min_order_total_price') || first.containsKey('min_order_products_count')) {
              current = first;
              break;
            }
          }
          if (inner is Map) {
            // Check if inner has settings keys directly
            if (inner.containsKey('min_order_total_price') || inner.containsKey('min_order_products_count') ||
                inner.containsKey('support_phone') || inner.containsKey('phone_number')) {
              current = inner;
              break;
            }
            current = inner;
          } else {
            break;
          }
        } else {
          break;
        }
      } else {
        break;
      }
    }
    
    final result = current is Map ? Map<String, dynamic>.from(current) : raw;
    debugPrint('⚙️ _parseSettings result keys: ${result.keys.toList()}');
    debugPrint('⚙️ min_order_total_price = ${result["min_order_total_price"]}');
    return result;
  }

  Future<void> fetchSettings() async {
    try {
      final raw = await _api.fetchSettings();
      _settings = _parseSettings(raw);
      final p = _api.prefs;
      if (p != null) {
        await p.setString('app_settings_cache', jsonEncode(_settings));
      }
      if (_settings['support_phone'] != null) {
        _supportPhone = _settings['support_phone'].toString();
      } else if (_settings['phone_number'] != null) {
        _supportPhone = _settings['phone_number'].toString();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('fetchSettings error: $e');
      final p = _api.prefs;
      if (p != null) {
        final cached = p.getString('app_settings_cache');
        if (cached != null) {
          try {
            _settings = Map<String, dynamic>.from(jsonDecode(cached));
            if (_settings['support_phone'] != null) {
              _supportPhone = _settings['support_phone'].toString();
            } else if (_settings['phone_number'] != null) {
              _supportPhone = _settings['phone_number'].toString();
            }
            notifyListeners();
          } catch (_) {}
        }
      }
    }
  }

  Future<void> saveSettings(Map<String, dynamic> data) async {
    try {
      final raw = await _api.updateSettings(data);
      _settings = _parseSettings(raw);
      final p = _api.prefs;
      if (p != null) {
        await p.setString('app_settings_cache', jsonEncode(_settings));
      }
      if (_settings['support_phone'] != null) {
        _supportPhone = _settings['support_phone'].toString();
      } else if (_settings['phone_number'] != null) {
        _supportPhone = _settings['phone_number'].toString();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('saveSettings API error, saving locally: $e');
      _settings = Map<String, dynamic>.from(data);
      final p = _api.prefs;
      if (p != null) {
        await p.setString('app_settings_cache', jsonEncode(_settings));
      }
      if (_settings['support_phone'] != null) {
        _supportPhone = _settings['support_phone'].toString();
      } else if (_settings['phone_number'] != null) {
        _supportPhone = _settings['phone_number'].toString();
      }
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // STATISTICS (admin)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchStatistics() async {
    try {
      _statistics = await _api.fetchStatistics();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchStatistics error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // TARGETS
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchTargets() async {
    try {
      _targets = await _api.fetchTargets();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchTargets error: $e');
    }
  }

  Future<void> fetchUserTargets() async {
    try {
      _userTargets = await _api.fetchUserTargets();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchUserTargets error: $e');
    }
  }

  Future<void> fetchUserMonthlyTargets() async {
    try {
      _userMonthlyTargets = await _api.fetchUserMonthlyTargets();
      notifyListeners();
    } catch (e) {
      debugPrint('fetchUserMonthlyTargets error: $e');
    }
  }

  Future<void> createTarget(Map<String, dynamic> data) async {
    await _api.createTarget(data);
    await fetchTargets();
  }

  Future<void> updateTarget(String id, Map<String, dynamic> data) async {
    await _api.updateTarget(id, data);
    await fetchTargets();
  }

  Future<void> deleteTarget(String id) async {
    await _api.deleteTarget(id);
    await fetchTargets();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // WALLET
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> fetchWallet() async {
    if (!_isLoggedIn) return;
    try {
      final res = await _api.fetchMyWallet();
      // Possible structures:
      // { status, message, data: { message, userWallet: { balance, transactions } } }
      // { data: { balance, transactions } }
      // { balance, transactions }
      Map<String, dynamic>? walletData;

      void tryExtract(dynamic d) {
        if (d is! Map) return;
        if (d['userWallet'] is Map) {
          walletData = Map<String, dynamic>.from(d['userWallet'] as Map);
        } else if (d['wallet'] is Map) {
          walletData = Map<String, dynamic>.from(d['wallet'] as Map);
        } else if (d['balance'] != null) {
          walletData = Map<String, dynamic>.from(d as Map);
        } else if (d['data'] != null) {
          tryExtract(d['data']);
        }
      }

      tryExtract(res);

      if (walletData != null) {
        _walletBalance =
            double.tryParse(walletData!['balance']?.toString() ?? '0') ?? 0.0;
        final txRaw = walletData!['transactions'];
        if (txRaw is List) {
          _walletTransactions = txRaw;
        } else {
          _walletTransactions = [];
        }
        debugPrint('💰 Wallet balance: $_walletBalance, transactions: ${_walletTransactions.length}');
      } else {
        debugPrint('💰 fetchWallet: could not extract wallet from: $res');
      }
      notifyListeners();
    } catch (e) {
      debugPrint('fetchWallet error: $e');
    }
  }

  Future<void> addToWallet(Map<String, dynamic> data) async {
    await _api.addToWallet(data);
    await fetchWallet();
  }

  Future<void> claimTargetReward(String targetId, double amount, String label) async {
    try {
      await _api.addToWallet({
        'amount': amount,
        'type': 'credit',
        'note': label,
        'target_id': targetId,
      });
      // حاول تحديث is_rewarded في الـ API
      try {
        await _api.updateTarget(targetId, {
          'is_rewarded': true,
        });
      } catch (e) {
        debugPrint('claimTargetReward updateTarget error: $e');
      }
      // refresh المحفظة والأهداف بعد التفعيل
      await fetchWallet();
      await fetchUserTargets();
      await fetchUserMonthlyTargets();
    } catch (e) {
      debugPrint('claimTargetReward error: $e');
      rethrow;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BANNERS (local CRUD — no backend endpoint)
  // ─────────────────────────────────────────────────────────────────────────

  void addBanner(String title, String imageUrl, String tag) {
    _banners.add({'title': title, 'imageUrl': imageUrl, 'tag': tag});
    notifyListeners();
  }

  void updateBanner(int index, String title, String imageUrl, String tag) {
    if (index >= 0 && index < _banners.length) {
      _banners[index] = {'title': title, 'imageUrl': imageUrl, 'tag': tag};
      notifyListeners();
    }
  }

  void deleteBanner(int index) {
    if (_banners.length > 1) {
      _banners.removeAt(index);
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────────

  String? _fixUrl(String? url) {
    if (url == null) return null;
    if (url.contains('localhost')) {
      return url.replaceAll(
        'http://localhost',
        _api.baseUrl,
      );
    }
    return url;
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'اليوم';
    }
  }
}

// Global singleton
final appState = AppState();
