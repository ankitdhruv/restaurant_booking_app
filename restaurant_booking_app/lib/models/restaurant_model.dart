class RestaurantModel {
  final String id;
  final String adminId;
  final String name;
  final String description;
  final List<String> cuisines;
  final String priceRange;
  final String address;
  final String city;
  final double rating;
  final int reviewCount;
  final List<String> images;
  final List<String> timeSlots;
  final String? phone;
  final String? website;
  final bool isActive;
  final Map<String, String>? openingHours;
  final double? latitude;
  final double? longitude;
  final String? googleMapsUrl;
  final DateTime createdAt;

  RestaurantModel({
    required this.id,
    required this.adminId,
    required this.name,
    required this.description,
    required this.cuisines,
    required this.priceRange,
    required this.address,
    required this.city,
    this.rating = 0.0,
    this.reviewCount = 0,
    required this.images,
    required this.timeSlots,
    this.phone,
    this.website,
    this.isActive = true,
    this.openingHours,
    this.latitude,
    this.longitude,
    this.googleMapsUrl,
    required this.createdAt,
  });

  /// Convenience getter — joins all cuisines with comma
  String get cuisine => cuisines.join(', ');

  /// Whether this restaurant has a valid map location set
  bool get hasLocation => latitude != null && longitude != null;

  factory RestaurantModel.fromMap(Map<String, dynamic> map, String docId) {
    // Backward compatible: support old single-string cuisine field
    List<String> parsedCuisines;
    if (map['cuisines'] != null) {
      parsedCuisines = List<String>.from(map['cuisines']);
    } else if (map['cuisine'] != null && map['cuisine'] is String && (map['cuisine'] as String).isNotEmpty) {
      parsedCuisines = [map['cuisine'] as String];
    } else {
      parsedCuisines = [];
    }

    return RestaurantModel(
      id: docId,
      adminId: map['adminId'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      cuisines: parsedCuisines,
      priceRange: map['priceRange'] ?? '\$\$',
      address: map['address'] ?? '',
      city: map['city'] ?? 'Rajkot',
      rating: (map['rating'] ?? 0.0).toDouble(),
      reviewCount: map['reviewCount'] ?? 0,
      images: List<String>.from(map['images'] ?? []),
      timeSlots: List<String>.from(map['timeSlots'] ?? []),
      phone: map['phone'],
      website: map['website'],
      isActive: map['isActive'] ?? true,
      openingHours: map['openingHours'] != null
          ? Map<String, String>.from(map['openingHours'])
          : null,
      latitude: map['latitude'] != null ? (map['latitude'] as num).toDouble() : null,
      longitude: map['longitude'] != null ? (map['longitude'] as num).toDouble() : null,
      googleMapsUrl: map['googleMapsUrl'],
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'adminId': adminId,
      'name': name,
      'description': description,
      'cuisines': cuisines,
      'cuisine': cuisines.isNotEmpty ? cuisines.first : '', // backward compat
      'priceRange': priceRange,
      'address': address,
      'city': city,
      'rating': rating,
      'reviewCount': reviewCount,
      'images': images,
      'timeSlots': timeSlots,
      'phone': phone,
      'website': website,
      'isActive': isActive,
      'openingHours': openingHours,
      'latitude': latitude,
      'longitude': longitude,
      'googleMapsUrl': googleMapsUrl,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  RestaurantModel copyWith({
    String? name,
    String? description,
    List<String>? cuisines,
    String? priceRange,
    String? address,
    List<String>? images,
    List<String>? timeSlots,
    String? phone,
    bool? isActive,
    double? rating,
    int? reviewCount,
    double? latitude,
    double? longitude,
    String? googleMapsUrl,
  }) {
    return RestaurantModel(
      id: id,
      adminId: adminId,
      name: name ?? this.name,
      description: description ?? this.description,
      cuisines: cuisines ?? this.cuisines,
      priceRange: priceRange ?? this.priceRange,
      address: address ?? this.address,
      city: city,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      images: images ?? this.images,
      timeSlots: timeSlots ?? this.timeSlots,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      googleMapsUrl: googleMapsUrl ?? this.googleMapsUrl,
      createdAt: createdAt,
    );
  }
}
