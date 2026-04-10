import 'dart:async';
import 'package:flutter/material.dart';
import '../models/booking_model.dart';
import '../services/booking_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/notification_service.dart';

class BookingProvider extends ChangeNotifier {
  final BookingService _service = BookingService();

  List<BookingModel> _customerBookings = [];
  List<BookingModel> _restaurantBookings = [];
  List<String> _bookedSlots = [];
  bool _isLoading = false;
  bool _slotsLoading = false;
  String? _error;

  StreamSubscription? _customerSub;
  StreamSubscription? _restaurantSub;
  StreamSubscription? _slotsSub;

  String? _slotsRestaurantId;
  String? _slotsTableId;
  DateTime? _slotsDate;

  List<BookingModel> get customerBookings => _customerBookings;
  List<BookingModel> get restaurantBookings => _restaurantBookings;
  List<BookingModel> get pendingBookings =>
      _restaurantBookings.where((b) => b.isPending).toList();
  List<String> get bookedSlots => _bookedSlots;
  bool get isLoading => _isLoading;
  bool get slotsLoading => _slotsLoading;
  String? get error => _error;

  final Map<String, StreamSubscription> _restaurantSubs = {};

  // ─── CUSTOMER BOOKINGS ─────────────────────────────
  void listenToCustomerBookings(String customerId) {

    _customerSub?.cancel();
    _customerSub = _service.getCustomerBookings(customerId).listen(
          (list) {
        _customerBookings = list;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        notifyListeners();
      },
    );
  }

  // ─── ADMIN BOOKINGS ────────────────────────────────
  void listenToRestaurantBookings(String restaurantId) {
    if (_restaurantSubs.containsKey(restaurantId)) return;

    final sub = _service.getRestaurantBookings(restaurantId).listen(
          (newBookings) {
        _restaurantBookings
            .removeWhere((b) => b.restaurantId == restaurantId);
        _restaurantBookings.addAll(newBookings);
        _restaurantBookings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        notifyListeners();
      },
    );

    _restaurantSubs[restaurantId] = sub;
  }

  // ─── SLOT LISTENER ────────────────────────────────
  void listenToBookedSlots({
    required String restaurantId,
    required String tableId,
    required DateTime date,
  }) {
    final sameContext = _slotsRestaurantId == restaurantId &&
        _slotsTableId == tableId &&
        _slotsDate?.day == date.day &&
        _slotsDate?.month == date.month &&
        _slotsDate?.year == date.year;

    if (sameContext) return;

    _slotsRestaurantId = restaurantId;
    _slotsTableId = tableId;
    _slotsDate = date;
    _bookedSlots = [];
    _slotsLoading = true;
    notifyListeners();

    _slotsSub?.cancel();
    _slotsSub = _service
        .streamBookedSlots(
        restaurantId: restaurantId, tableId: tableId, date: date)
        .listen(
          (slots) {
        _bookedSlots = slots;
        _slotsLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        _slotsLoading = false;
        notifyListeners();
      },
    );
  }

  void resetSlots() {
    _slotsSub?.cancel();
    _slotsSub = null;
    _slotsRestaurantId = null;
    _slotsTableId = null;
    _slotsDate = null;
    _bookedSlots = [];
    _slotsLoading = false;
    notifyListeners();
  }

  bool isSlotBooked(String slot) => _bookedSlots.contains(slot);

  // ─── CREATE BOOKING (FINAL FIXED) ─────────────────
  Future<BookingModel?> createBooking(BookingModel booking) async {
    try {

      _isLoading = true;
      _error = null;
      notifyListeners();

      final created = await _service.createBooking(booking);

      // 🔥 GET RESTAURANT OWNER
      final restaurantDoc = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(booking.restaurantId)
          .get();

      final ownerId = restaurantDoc.data()?['adminId'];

      // 🔥 GET OWNER PLAYER ID
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .get();

      final playerId = userDoc.data()?['playerId'];
      print("👤 Owner ID: $ownerId");
      print("📱 Player ID: $playerId");

      // 🔥 SEND NOTIFICATION
      if (playerId != null) {
        await NotificationService.sendToOwner(
          playerId: playerId,
          customerName: booking.customerName,
          timeSlot: booking.timeSlot,
        );
      } else {
        debugPrint("❌ Owner playerId is null");
      }

      _isLoading = false;
      notifyListeners();
      return created;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // ─── STATUS ──────────────────────────────────────
  Future<bool> cancelBooking(String bookingId) async {
    try {
      await _service.cancelBooking(bookingId);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> acceptBooking(String bookingId) async {
    try {
      await _service.acceptBooking(bookingId);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectBooking(String bookingId) async {
    try {
      await _service.rejectBooking(bookingId);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ─── CLEAR ───────────────────────────────────────
  void clearAllData() {
    _customerSub?.cancel();
    _restaurantSub?.cancel();
    for (final sub in _restaurantSubs.values) {
      sub.cancel();
    }
    _slotsSub?.cancel();

    _customerBookings = [];
    _restaurantBookings = [];
    _bookedSlots = [];
    _isLoading = false;
    _slotsLoading = false;
    _error = null;

    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _customerSub?.cancel();
    _restaurantSub?.cancel();
    for (final sub in _restaurantSubs.values) {
      sub.cancel();
    }
    _slotsSub?.cancel();
    super.dispose();
  }
}