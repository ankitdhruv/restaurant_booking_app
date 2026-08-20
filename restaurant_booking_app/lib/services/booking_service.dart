import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/booking_model.dart';
import '../utils/app_constants.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── REAL-TIME BOOKED SLOTS STREAM ────────────────────────────
  Stream<List<String>> streamBookedSlots({
    required String restaurantId,
    required String tableId,
    required DateTime date,
  }) {
    final dayStart = DateTime(date.year, date.month, date.day);

    return _firestore
        .collection(AppConstants.bookingsCollection)
        .where('restaurantId', isEqualTo: restaurantId)
        .where('tableId', isEqualTo: tableId)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((d) => BookingModel.fromMap(d.data(), d.id))
          .where((b) {
        final bDay = DateTime(
            b.bookingDate.year, b.bookingDate.month, b.bookingDate.day);
        // Block slot for pending AND accepted AND paid
        return bDay == dayStart &&
            (b.status == AppConstants.bookingAccepted ||
                b.status == AppConstants.bookingPending);
      })
          .map((b) => b.timeSlot)
          .toList();
    });
  }

  // ─── CREATE BOOKING (status = pending until payment) ──────────
  // Slot is reserved immediately so nobody else can grab it,
  // but booking is only 'accepted' after payment succeeds.
  Future<BookingModel> createBooking(BookingModel booking) async {
    final ref = _firestore.collection(AppConstants.bookingsCollection).doc();

    final bookingDate = DateTime(
      booking.bookingDate.year,
      booking.bookingDate.month,
      booking.bookingDate.day,
    );

    await _firestore.runTransaction((txn) async {
      // Conflict check — same table + date + slot already booked?
      final existing = await _firestore
          .collection(AppConstants.bookingsCollection)
          .where('restaurantId', isEqualTo: booking.restaurantId)
          .where('tableId', isEqualTo: booking.tableId)
          .where('timeSlot', isEqualTo: booking.timeSlot)
          .get();

      final conflict = existing.docs.any((d) {
        final b = BookingModel.fromMap(d.data(), d.id);
        final bDay = DateTime(
            b.bookingDate.year, b.bookingDate.month, b.bookingDate.day);
        return bDay == bookingDate &&
            (b.status == AppConstants.bookingAccepted ||
                b.status == AppConstants.bookingPending);
      });

      if (conflict) {
        throw Exception(
            'This slot is already booked. Please choose another time.');
      }

      // Write with status = pending (reserved, awaiting payment)
      final newBooking = BookingModel(
        id: ref.id,
        restaurantId: booking.restaurantId,
        restaurantName: booking.restaurantName,
        tableId: booking.tableId,
        tableNumber: booking.tableNumber,
        customerId: booking.customerId,
        customerName: booking.customerName,
        customerEmail: booking.customerEmail,
        customerPhone: booking.customerPhone,
        bookingDate: bookingDate,
        timeSlot: booking.timeSlot,
        partySize: booking.partySize,
        status: AppConstants.bookingPending, // ← pending until paid
        specialRequests: booking.specialRequests,
        createdAt: DateTime.now(),
      );

      txn.set(ref, newBooking.toMap());
    });

    final saved = await ref.get();
    return BookingModel.fromMap(saved.data()!, ref.id);
  }

  // ─── CUSTOMER BOOKINGS STREAM ──────────────────────────────────
  Stream<List<BookingModel>> getCustomerBookings(String customerId) {
    return _firestore
        .collection(AppConstants.bookingsCollection)
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => BookingModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // ─── RESTAURANT BOOKINGS STREAM (admin) ───────────────────────
  Stream<List<BookingModel>> getRestaurantBookings(String restaurantId) {
    return _firestore
        .collection(AppConstants.bookingsCollection)
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => BookingModel.fromMap(d.data(), d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  // ─── UPDATE STATUS ─────────────────────────────────────────────
  Future<void> updateBookingStatus(String bookingId, String status) async {
    await _firestore
        .collection(AppConstants.bookingsCollection)
        .doc(bookingId)
        .update({
      'status': status,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> cancelBooking(String bookingId) async {
    await updateBookingStatus(bookingId, AppConstants.bookingCancelled);
  }

  Future<void> acceptBooking(String bookingId) async {
    await updateBookingStatus(bookingId, AppConstants.bookingAccepted);
  }

  Future<void> rejectBooking(String bookingId) async {
    await updateBookingStatus(bookingId, AppConstants.bookingRejected);
  }
}
