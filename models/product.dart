class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final double rating;
  final String unit;
  final String category;
  final int discountPercent;
  int stock; // Inventory stock level
  final int? maxQuantity; // Maximum quantity per order/user (if any)
  bool isAvailable; // Admin toggle to hide/show product

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.rating,
    required this.unit,
    required this.category,
    this.discountPercent = 0,
    this.stock = 9999, // Default stock count
    this.maxQuantity,
    this.isAvailable = true,
  });

  // Removed: bool get isAvailable => stock > 0;

  int get maxAllowedQuantity {
    if (maxQuantity != null && maxQuantity! > 0) {
      return maxQuantity! < stock ? maxQuantity! : stock;
    }
    return stock;
  }

  double get oldPrice {
    if (discountPercent > 0) {
      return price / (1 - (discountPercent / 100));
    }
    return price;
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    double? rating,
    String? unit,
    String? category,
    int? discountPercent,
    int? stock,
    int? maxQuantity,
    bool? isAvailable,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      unit: unit ?? this.unit,
      category: category ?? this.category,
      discountPercent: discountPercent ?? this.discountPercent,
      stock: stock ?? this.stock,
      maxQuantity: maxQuantity ?? this.maxQuantity,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }
}

class Category {
  final String id;
  final String name;
  final String icon;
  final String? imageUrl;

  Category({
    required this.id,
    required this.name,
    required this.icon,
    this.imageUrl,
  });
}

// Sample Categories
final List<Category> sampleCategories = [
  Category(
    id: 'juices',
    name: 'عصائر طازجة',
    icon: '🥤',
    imageUrl: 'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?w=500&q=80',
  ),
  Category(
    id: 'salads',
    name: 'سلطات منعشة',
    icon: '🥗',
    imageUrl: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=500&q=80',
  ),
  Category(
    id: 'grills',
    name: 'مشويات ساخنة',
    icon: '🍖',
    imageUrl: 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=500&q=80',
  ),
  Category(
    id: 'sweets',
    name: 'حلويات شرقية',
    icon: '🍰',
    imageUrl: 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=500&q=80',
  ),
  Category(
    id: 'fruits',
    name: 'فواكه مشكلة',
    icon: '🍎',
    imageUrl: 'https://images.unsplash.com/photo-1619546813926-a78fa6372cd2?w=500&q=80',
  ),
  Category(
    id: 'vegetables',
    name: 'خضروات طازجة',
    icon: '🥦',
    imageUrl: 'https://images.unsplash.com/photo-1566385101042-1a010c129fa6?w=500&q=80',
  ),
  Category(
    id: 'dairy',
    name: 'جبنات وألبان',
    icon: '🥛',
    imageUrl: 'https://images.unsplash.com/photo-1486299267070-83823f5448dd?w=500&q=80',
  ),
  Category(
    id: 'bakery',
    name: 'مخبوزات ساخنة',
    icon: '🍞',
    imageUrl: 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=500&q=80',
  ),
  Category(
    id: 'nuts',
    name: 'مكسرات وتسالي',
    icon: '🥜',
    imageUrl: 'https://images.unsplash.com/photo-1534080564583-6be75777b70a?w=500&q=80',
  ),
  Category(
    id: 'drinks',
    name: 'مشروبات ساقعة',
    icon: '🥤',
    imageUrl: 'https://images.unsplash.com/photo-1622483767028-3f66f32aef97?w=500&q=80',
  ),
  Category(
    id: 'cleaners',
    name: 'منظفات وعناية',
    icon: '🧼',
    imageUrl: 'https://images.unsplash.com/photo-1581578731548-c64695cc6952?w=500&q=80',
  ),
  Category(
    id: 'canned',
    name: 'جملة بالكرتونة',
    icon: '🥫',
    imageUrl: 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=500&q=80',
  ),
];

// Sample Products
final List<Product> sampleProducts = [
  Product(
    id: 'p1',
    name: 'عصير برتقال طبيعي',
    description: 'عصير برتقال طبيعي 100% بدون سكر مضاف، طازج يومياً، غني بفيتامين C.',
    price: 25.0,
    imageUrl: 'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?w=500&auto=format&fit=crop&q=60',
    rating: 4.8,
    unit: '500 مل',
    category: 'juices',
    discountPercent: 20,
  ),
  Product(
    id: 'p2',
    name: 'عصير مانجو طبيعي',
    description: 'عصير مانجو طبيعي طازج وحلو المذاق، محضر من أفضل ثمار المانجو الاستوائية.',
    price: 30.0,
    imageUrl: 'https://images.unsplash.com/photo-1546173159-315724a31696?w=500&auto=format&fit=crop&q=60',
    rating: 4.7,
    unit: '500 مل',
    category: 'juices',
  ),
  Product(
    id: 'p3',
    name: 'عصير رمان طبيعي',
    description: 'عصير رمان طازج غني بمضادات الأكسدة ومفيد جداً للصحة والنشاط اليومي.',
    price: 28.0,
    imageUrl: 'https://images.unsplash.com/photo-1618897996318-5a901fa6ca71?w=500&auto=format&fit=crop&q=60',
    rating: 4.9,
    unit: '500 مل',
    category: 'juices',
  ),
  Product(
    id: 'p4',
    name: 'عصير كوكتيل',
    description: 'مزيج رائع ولذيذ من الفواكه الاستوائية الطازجة المنتقاة بعناية.',
    price: 26.0,
    imageUrl: 'https://images.unsplash.com/photo-1536935338788-846bb9981813?w=500&auto=format&fit=crop&q=60',
    rating: 4.5,
    unit: '500 مل',
    category: 'juices',
  ),
  Product(
    id: 'p5',
    name: 'عصير جوافة',
    description: 'عصير جوافة طازج ولذيذ غني بالألياف والفيتامينات لإنعاش يومك.',
    price: 20.0,
    imageUrl: 'https://images.unsplash.com/photo-1525385133772-2abd01974160?w=500&auto=format&fit=crop&q=60',
    rating: 4.6,
    unit: '500 مل',
    category: 'juices',
  ),
  Product(
    id: 'p6',
    name: 'برتقال أبو سرة',
    description: 'برتقال أبو سرة مصري فاخر طازج وممتلئ بالعصير، مثالي للأكل أو العصر.',
    price: 15.0,
    imageUrl: 'https://images.unsplash.com/photo-1611080626919-7cf5a9dbab5b?w=500&auto=format&fit=crop&q=60',
    rating: 4.7,
    unit: '1 كجم',
    category: 'fruits',
    discountPercent: 20,
  ),
  Product(
    id: 'p7',
    name: 'أفوكادو',
    description: 'حبات أفوكادو ناضجة وزبدية القوام، غنية بالدهون الصحية ومثالية للسلطات والسموذي.',
    price: 20.0,
    imageUrl: 'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=500&auto=format&fit=crop&q=60',
    rating: 4.6,
    unit: '1 كجم',
    category: 'fruits',
  ),
  Product(
    id: 'p8',
    name: 'فراولة',
    description: 'فراولة طازجة وحلوة المذاق ذات لون أحمر زاهي ورائحة زكية.',
    price: 18.0,
    imageUrl: 'https://images.unsplash.com/photo-1464965911861-746a04b4bca6?w=500&auto=format&fit=crop&q=60',
    rating: 4.8,
    unit: '250 جم',
    category: 'fruits',
    discountPercent: 15,
  ),
  Product(
    id: 'p9',
    name: 'سلطة يونانية',
    description: 'سلطة يونانية طازجة مع قطع الطماطم، الخيار، الزيتون وجبنة الفيتا اللذيذة وزيت الزيتون.',
    price: 35.0,
    imageUrl: 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=500&auto=format&fit=crop&q=60',
    rating: 4.9,
    unit: '1 طبق',
    category: 'salads',
    discountPercent: 10,
  ),
  Product(
    id: 'p10',
    name: 'مياه معدنية',
    description: 'مياه معدنية نقية وطبيعية 100% لترطيب صحي طوال اليوم.',
    price: 10.0,
    imageUrl: 'https://images.unsplash.com/photo-1608885898957-a599fb18ec3f?w=500&auto=format&fit=crop&q=60',
    rating: 4.9,
    unit: '1.5 لتر',
    category: 'drinks',
  ),
];
