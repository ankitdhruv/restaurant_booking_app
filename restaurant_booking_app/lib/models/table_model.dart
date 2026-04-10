class TableModel {
  final String id;
  final String restaurantId;
  final String tableNumber;
  final int capacity;
  final String tableType; // indoor, outdoor, private
  final bool isActive;
  final String? description;
  final DateTime createdAt;

  TableModel({
    required this.id,
    required this.restaurantId,
    required this.tableNumber,
    required this.capacity,
    required this.tableType,
    this.isActive = true,
    this.description,
    required this.createdAt,
  });

  factory TableModel.fromMap(Map<String, dynamic> map, String docId) {
    return TableModel(
      id: docId,
      restaurantId: map['restaurantId'] ?? '',
      tableNumber: map['tableNumber'] ?? '',
      capacity: map['capacity'] ?? 2,
      tableType: map['tableType'] ?? 'indoor',
      isActive: map['isActive'] ?? true,
      description: map['description'],
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'restaurantId': restaurantId,
      'tableNumber': tableNumber,
      'capacity': capacity,
      'tableType': tableType,
      'isActive': isActive,
      'description': description,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  TableModel copyWith({
    String? tableNumber,
    int? capacity,
    String? tableType,
    bool? isActive,
    String? description,
  }) {
    return TableModel(
      id: id,
      restaurantId: restaurantId,
      tableNumber: tableNumber ?? this.tableNumber,
      capacity: capacity ?? this.capacity,
      tableType: tableType ?? this.tableType,
      isActive: isActive ?? this.isActive,
      description: description ?? this.description,
      createdAt: createdAt,
    );
  }

  static const List<String> tableTypes = ['Indoor', 'Outdoor', 'Private', 'Rooftop', 'Bar'];
}
