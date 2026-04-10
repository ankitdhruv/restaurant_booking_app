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
  final String status; // pending, accepted, rejected, cancelled, completed
  final String? specialRequests;
  final DateTime createdAt;
  final DateTime? updatedAt;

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
      bookingDate: DateTime.fromMillisecondsSinceEpoch(map['bookingDate'] ?? 0),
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
    };
  }

  BookingModel copyWith({String? status, DateTime? updatedAt}) {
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
    );
  }

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';

  // Slot key used for uniqueness check
  String get slotKey => '${restaurantId}_${tableId}_${bookingDate.year}${bookingDate.month.toString().padLeft(2, '0')}${bookingDate.day.toString().padLeft(2, '0')}_$timeSlot';
}
