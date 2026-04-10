import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';
import '../models/restaurant_model.dart';
import '../models/table_model.dart';
import '../utils/app_constants.dart';

class RestaurantService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final _uuid = const Uuid();

  // ─── RESTAURANTS ───────────────────────────────────────

  Stream<List<RestaurantModel>> getRestaurants({String city = 'Rajkot'}) {
    return _firestore
        .collection(AppConstants.restaurantsCollection)
        .where('city', isEqualTo: city)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => RestaurantModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<RestaurantModel>> getAdminRestaurants(String adminId) {
    return _firestore
        .collection(AppConstants.restaurantsCollection)
        .where('adminId', isEqualTo: adminId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => RestaurantModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<RestaurantModel?> getRestaurant(String id) async {
    final doc = await _firestore
        .collection(AppConstants.restaurantsCollection)
        .doc(id)
        .get();
    if (doc.exists) {
      return RestaurantModel.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  // ─── ADD RESTAURANT ─────────────────────────────

  Future<String> addRestaurant(RestaurantModel restaurant) async {
    final ref =
    _firestore.collection(AppConstants.restaurantsCollection).doc();

    final toSave = RestaurantModel(
      id: ref.id,
      adminId: restaurant.adminId,
      name: restaurant.name,
      description: restaurant.description,
      cuisines: restaurant.cuisines,
      priceRange: restaurant.priceRange,
      address: restaurant.address,
      city: restaurant.city,
      images: restaurant.images, // 🔥 FIX HERE
      timeSlots: restaurant.timeSlots,
      phone: restaurant.phone,
      isActive: restaurant.isActive,
      latitude: restaurant.latitude,
      longitude: restaurant.longitude,
      googleMapsUrl: restaurant.googleMapsUrl,
      createdAt: restaurant.createdAt,
    );

    await ref.set(toSave.toMap());
    return ref.id;
  }

// ─── UPDATE RESTAURANT ─────────────────────────

  Future<void> updateRestaurant(RestaurantModel restaurant) async {
    final data = restaurant.toMap();

// 🔥 REMOVE images so it doesn't overwrite
    data.remove('images');

    await _firestore
        .collection(AppConstants.restaurantsCollection)
        .doc(restaurant.id)
        .update(data);
  }

// ─── ADD IMAGE TO RESTAURANT ───────────────────

  Future<void> updateRestaurantImages(
      String restaurantId, String imageUrl) async {
    await _firestore
        .collection(AppConstants.restaurantsCollection)
        .doc(restaurantId)
        .update({
      'images': FieldValue.arrayUnion([imageUrl])
    });
  }

  Future<void> deleteRestaurant(String id) async {
    await _firestore
        .collection(AppConstants.restaurantsCollection)
        .doc(id)
        .update({'isActive': false});
  }


  // ─── IMAGES (FIXED) ────────────────────────────────────

  Future<String> uploadRestaurantImage(
      File imageFile, String restaurantId) async {
    final fileName = '${_uuid.v4()}.jpg';

    final ref =
    _storage.ref().child('restaurants/$restaurantId/$fileName');

    await ref.putFile(imageFile);

    final downloadUrl = await ref.getDownloadURL();

    // ✅ IMPORTANT FIX: Save image URL to Firestore
    await _firestore
        .collection(AppConstants.restaurantsCollection)
        .doc(restaurantId)
        .update({
      'images': FieldValue.arrayUnion([downloadUrl])
    });

    return downloadUrl;
  }

  Future<void> deleteImage(String url, String restaurantId) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();

      // ✅ ALSO remove from Firestore
      await _firestore
          .collection(AppConstants.restaurantsCollection)
          .doc(restaurantId)
          .update({
        'images': FieldValue.arrayRemove([url])
      });
    } catch (_) {}
  }

  // ─── TABLES ────────────────────────────────────────────

  Stream<List<TableModel>> getTables(String restaurantId) {
    return _firestore
        .collection(AppConstants.tablesCollection)
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snap) {
      final all = snap.docs
          .map((d) => TableModel.fromMap(d.data(), d.id))
          .toList();
      all.removeWhere((t) => !t.isActive);
      all.sort((a, b) => a.tableNumber.compareTo(b.tableNumber));
      return all;
    });
  }

  Future<List<TableModel>> getTablesOnce(String restaurantId) async {
    final snap = await _firestore
        .collection(AppConstants.tablesCollection)
        .where('restaurantId', isEqualTo: restaurantId)
        .get();

    final all =
    snap.docs.map((d) => TableModel.fromMap(d.data(), d.id)).toList();

    all.removeWhere((t) => !t.isActive);
    all.sort((a, b) => a.tableNumber.compareTo(b.tableNumber));

    return all;
  }

  Future<String> addTable(TableModel table) async {
    final ref =
    _firestore.collection(AppConstants.tablesCollection).doc();

    final toSave = TableModel(
      id: ref.id,
      restaurantId: table.restaurantId,
      tableNumber: table.tableNumber,
      capacity: table.capacity,
      tableType: table.tableType,
      description: table.description,
      createdAt: table.createdAt,
    );

    await ref.set(toSave.toMap());
    return ref.id;
  }

  Future<void> updateTable(TableModel table) async {
    await _firestore
        .collection(AppConstants.tablesCollection)
        .doc(table.id)
        .update(table.toMap());
  }

  Future<void> deleteTable(String id) async {
    await _firestore
        .collection(AppConstants.tablesCollection)
        .doc(id)
        .update({'isActive': false});
  }
}