import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/restaurant_model.dart';
import '../models/table_model.dart';
import '../services/restaurant_service.dart';
import '../services/cloudinary_service.dart';
import 'package:geolocator/geolocator.dart';
class RestaurantProvider extends ChangeNotifier {
  final RestaurantService _service = RestaurantService();

  List<RestaurantModel> _restaurants = [];
  List<TableModel> _tables = [];
  RestaurantModel? _selectedRestaurant;
  bool _isLoading = false;
  bool _tablesLoading = false;
  String? _error;
  String _searchQuery = '';
  String _selectedCuisine = '';
  Position? _currentPosition;
  bool _nearbyOnly = false;
  String? _currentTableRestaurantId;

  StreamSubscription? _restaurantSub;
  StreamSubscription? _tableSub;

  List<RestaurantModel> get restaurants {
    var list = List<RestaurantModel>.from(_restaurants);

    // Search
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();

      list = list.where((r) =>
      r.name.toLowerCase().contains(q) ||
          r.cuisine.toLowerCase().contains(q) ||
          r.address.toLowerCase().contains(q))
          .toList();
    }

    // Cuisine
    if (_selectedCuisine.isNotEmpty) {
      list = list
          .where((r) => r.cuisines.contains(_selectedCuisine))
          .toList();
    }

    // Nearby filter
    if (_nearbyOnly && _currentPosition != null) {
      list = list.where((r) {
        if (r.latitude == null || r.longitude == null) {
          return false;
        }

        final distance = Geolocator.distanceBetween(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          r.latitude!,
          r.longitude!,
        );

        return distance <= 20000; // 20 km
      }).toList();

      list.sort((a, b) {
        final da = Geolocator.distanceBetween(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          a.latitude!,
          a.longitude!,
        );

        final db = Geolocator.distanceBetween(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
          b.latitude!,
          b.longitude!,
        );

        return da.compareTo(db);
      });
    }

    return list;
  }

  List<TableModel> get tables => _tables;
  RestaurantModel? get selectedRestaurant => _selectedRestaurant;
  bool get isLoading => _isLoading;
  bool get tablesLoading => _tablesLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCuisine => _selectedCuisine;
  Position? get currentPosition => _currentPosition;
  bool get nearbyOnly => _nearbyOnly;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCuisine(String cuisine) {
    _selectedCuisine = cuisine;
    notifyListeners();
  }

  Future<bool> getCurrentLocation() async {
    try {
      debugPrint("STEP 1: Checking location service...");

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      debugPrint("Location Service: $serviceEnabled");

      if (!serviceEnabled) {
        debugPrint("Opening Location Settings");
        await Geolocator.openLocationSettings();
        return false;
      }

      debugPrint("STEP 2: Checking permission...");

      LocationPermission permission =
      await Geolocator.checkPermission();

      debugPrint("Current Permission: $permission");

      if (permission == LocationPermission.denied) {
        debugPrint("Requesting Permission...");
        permission = await Geolocator.requestPermission();
        debugPrint("Permission After Request: $permission");
      }

      if (permission == LocationPermission.denied) {
        debugPrint("User denied permission");
        return false;
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint("Permission denied forever");
        await Geolocator.openAppSettings();
        return false;
      }

      debugPrint("STEP 3: Getting location...");

      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      debugPrint(
          "SUCCESS: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}");

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint("LOCATION ERROR: $e");
      return false;
    }
  }


  // ─── CUSTOMER: listen to all active Rajkot restaurants ──
  void listenToRestaurants() {
    _restaurantSub?.cancel();
    _restaurants = [];
    notifyListeners();

    _restaurantSub = _service.getRestaurants().listen(
          (list) {
        _restaurants = list;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        notifyListeners();
      },
    );
  }

  // ─── ADMIN: listen only to this admin's restaurants ─────
  void listenToAdminRestaurants(String adminId) {
    _restaurantSub?.cancel();
    _restaurants = [];
    notifyListeners();

    _restaurantSub = _service.getAdminRestaurants(adminId).listen(
          (list) {
        _restaurants = list;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        notifyListeners();
      },
    );
  }

  // ─── TABLES ─────────────────────────────────────────────
  void listenToTables(String restaurantId) {
    if (_currentTableRestaurantId == restaurantId) return;

    _currentTableRestaurantId = restaurantId;
    _tables = [];
    _tablesLoading = true;
    notifyListeners();

    _tableSub?.cancel();
    _tableSub = _service.getTables(restaurantId).listen(
          (list) {
        _tables = list;
        _tablesLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        _tablesLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> selectRestaurant(String restaurantId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _selectedRestaurant = await _service.getRestaurant(restaurantId);
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  // ─── ADD RESTAURANT ─────────────────────────────────────
  Future<bool> addRestaurant(
      RestaurantModel restaurant, List<File> imageFiles) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // 🔥 Upload images
      List<String> imageUrls = [];
      for (final file in imageFiles) {
        final url = await CloudinaryService.uploadImage(file);
        imageUrls.add(url);
      }

      // 🔥 Create model
      final toSave = RestaurantModel(
        id: '',
        adminId: restaurant.adminId,
        name: restaurant.name,
        description: restaurant.description,
        cuisines: restaurant.cuisines,
        priceRange: restaurant.priceRange,
        address: restaurant.address,
        city: restaurant.city,
        images: imageUrls,
        timeSlots: restaurant.timeSlots,
        phone: restaurant.phone,
        latitude: restaurant.latitude,
        longitude: restaurant.longitude,
        googleMapsUrl: restaurant.googleMapsUrl,
        createdAt: restaurant.createdAt,
      );

      // 🔥 SAVE & GET ID
      final id = await _service.addRestaurant(toSave);

      // 🔥 DOUBLE-SAFE SAVE (ensures Firestore gets images)
      for (final url in imageUrls) {
        await _service.updateRestaurantImages(id, url);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateRestaurant(
      RestaurantModel restaurant, List<File> newImages) async {
    try {
      _isLoading = true;
      notifyListeners();

      // 🔥 Upload images to Cloudinary
      for (final file in newImages) {
        final url = await CloudinaryService.uploadImage(file);

        await _service.updateRestaurantImages(restaurant.id, url);
      }

      // 🔥 Update other data
      await _service.updateRestaurant(restaurant);

      _error = null;
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteRestaurant(String id) async {
    try {
      await _service.deleteRestaurant(id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> addTable(TableModel table) async {
    try {
      await _service.addTable(table);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTable(TableModel table) async {
    try {
      await _service.updateTable(table);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTable(String tableId) async {
    try {
      await _service.deleteTable(tableId);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<List<TableModel>> getTablesOnce(String restaurantId) async {
    return await _service.getTablesOnce(restaurantId);
  }
  void toggleNearby(bool value) {
    _nearbyOnly = value;
    notifyListeners();
  }

  // ─── CLEAR ON LOGOUT ────────────────────────────────────
  void clearAllData() {
    _restaurantSub?.cancel();
    _restaurantSub = null;
    _tableSub?.cancel();
    _tableSub = null;
    _restaurants = [];
    _tables = [];
    _selectedRestaurant = null;
    _currentTableRestaurantId = null;
    _searchQuery = '';
    _selectedCuisine = '';
    _isLoading = false;
    _tablesLoading = false;
    _error = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void resetTableState() {
    _currentTableRestaurantId = null;
    _tables = [];
    _tablesLoading = false;
    _tableSub?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _restaurantSub?.cancel();
    _tableSub?.cancel();
    super.dispose();
  }
}
