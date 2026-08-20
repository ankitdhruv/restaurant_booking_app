class BookingPayment {
  final String status;       // 'paid' | 'failed' | 'refunded'
  final String orderId;
  final String paymentId;
  final int amountPaise;     // e.g. 4000 = ₹40
  final int? paidAt;
  final int? refundedAt;
  final String? refundId;

  const BookingPayment({
    required this.status,
    required this.orderId,
    required this.paymentId,
    required this.amountPaise,
    this.paidAt,
    this.refundedAt,
    this.refundId,
  });

  /// ₹ amount as double
  double get amountRupees => amountPaise / 100.0;

  /// Formatted ₹ string e.g. "₹40.00"
  String get amountFormatted =>
      '₹${amountRupees.toStringAsFixed(2)}';

  bool get isPaid => status == 'paid';
  bool get isRefunded => status == 'refunded';
  bool get isFailed => status == 'failed';

  factory BookingPayment.fromMap(Map<String, dynamic> map) {
    return BookingPayment(
      status: map['status'] ?? 'unknown',
      orderId: map['orderId'] ?? '',
      paymentId: map['paymentId'] ?? '',
      amountPaise: (map['amountPaise'] ?? 0) as int,
      paidAt: map['paidAt'] as int?,
      refundedAt: map['refundedAt'] as int?,
      refundId: map['refundId'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'status': status,
    'orderId': orderId,
    'paymentId': paymentId,
    'amountPaise': amountPaise,
    'paidAt': paidAt,
    'refundedAt': refundedAt,
    'refundId': refundId,
  };
}

class BookingModel {
  final String id;
  final String restaurantId;
  final String restaurantName;
  final String tableId;
  final String tableNumber;
  final String customerId;
  final String customerName;
  final String customerEmail;
  final String? customerPhone;
  final DateTime bookingDate;
  final String timeSlot;
  final int partySize;
  final String status;
  final String? specialRequests;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final BookingPayment? payment;   // ← new — parsed from Firestore map

  BookingModel({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.tableId,
    required this.tableNumber,
    required this.customerId,
    required this.customerName,
    required this.customerEmail,
    this.customerPhone,
    required this.bookingDate,
    required this.timeSlot,
    required this.partySize,
    required this.status,
    this.specialRequests,
    required this.createdAt,
    this.updatedAt,
    this.payment,
  });

  factory BookingModel.fromMap(Map<String, dynamic> map, String docId) {
    return BookingModel(
      id: docId,
      restaurantId: map['restaurantId'] ?? '',
      restaurantName: map['restaurantName'] ?? '',
      tableId: map['tableId'] ?? '',
      tableNumber: map['tableNumber'] ?? '',
      customerId: map['customerId'] ?? '',
      customerName: map['customerName'] ?? '',
      customerEmail: map['customerEmail'] ?? '',
      customerPhone: map['customerPhone'],
      bookingDate: DateTime.fromMillisecondsSinceEpoch(
          map['bookingDate'] ?? 0),
      timeSlot: map['timeSlot'] ?? '',
      partySize: map['partySize'] ?? 1,
      status: map['status'] ?? 'pending',
      specialRequests: map['specialRequests'],
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'])
          : null,
      // Parse nested payment map from Firestore
      payment: map['payment'] != null
          ? BookingPayment.fromMap(
          Map<String, dynamic>.from(map['payment']))
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'tableId': tableId,
      'tableNumber': tableNumber,
      'customerId': customerId,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'customerPhone': customerPhone,
      'bookingDate': bookingDate.millisecondsSinceEpoch,
      'timeSlot': timeSlot,
      'partySize': partySize,
      'status': status,
      'specialRequests': specialRequests,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      if (payment != null) 'payment': payment!.toMap(),
    };
  }

  BookingModel copyWith({
    String? status,
    DateTime? updatedAt,
    BookingPayment? payment,
  }) {
    return BookingModel(
      id: id,
      restaurantId: restaurantId,
      restaurantName: restaurantName,
      tableId: tableId,
      tableNumber: tableNumber,
      customerId: customerId,
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: customerPhone,
      bookingDate: bookingDate,
      timeSlot: timeSlot,
      partySize: partySize,
      status: status ?? this.status,
      specialRequests: specialRequests,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      payment: payment ?? this.payment,
    );
  }

  bool get isPending  => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';

  /// Whether this booking has a confirmed paid payment
  bool get isPaid => payment?.isPaid == true;

  /// Amount in paise (0 if no payment)
  int get amountPaise => payment?.amountPaise ?? 0;

  /// Formatted rupee string e.g. "₹40.00" or "—" if unpaid
  String get amountFormatted =>
      payment != null ? payment!.amountFormatted : '—';

  String get slotKey =>
      '${restaurantId}_${tableId}_${bookingDate.year}${bookingDate.month.toString().padLeft(2, '0')}${bookingDate.day.toString().padLeft(2, '0')}_$timeSlot';
}