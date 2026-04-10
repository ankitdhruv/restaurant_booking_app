class AppConstants {
  static const String appName = 'TableBook Rajkot';
  static const String city = 'Rajkot';
  static const String cityState = 'Rajkot, Gujarat';

  // Firestore Collections
  static const String usersCollection = 'users';
  static const String restaurantsCollection = 'restaurants';
  static const String tablesCollection = 'tables';
  static const String bookingsCollection = 'bookings';

  // User Roles
  static const String roleAdmin = 'admin';
  static const String roleCustomer = 'customer';

  // Booking Status
  static const String bookingPending = 'pending';
  static const String bookingAccepted = 'accepted';
  static const String bookingRejected = 'rejected';
  static const String bookingCancelled = 'cancelled';
  static const String bookingCompleted = 'completed';

  // Default Time Slots
  static const List<String> defaultTimeSlots = [
    '11:00 AM', '11:30 AM',
    '12:00 PM', '12:30 PM',
    '1:00 PM', '1:30 PM',
    '2:00 PM', '2:30 PM',
    '6:00 PM', '6:30 PM',
    '7:00 PM', '7:30 PM',
    '8:00 PM', '8:30 PM',
    '9:00 PM', '9:30 PM',
  ];

  // Cuisine Types
  static const List<String> cuisineTypes = [
    'Indian', 'Chinese', 'Italian', 'Mexican',
    'Continental', 'Fast Food', 'Gujarati', 'Punjabi',
    'South Indian', 'Multi-Cuisine', 'Seafood', 'Desserts',
  ];

  // Price Range
  static const List<String> priceRanges = [
    '\$', '\$\$', '\$\$\$', '\$\$\$\$',
  ];

  static const Map<String, String> priceRangeLabels = {
    '\$': 'Under ₹500',
    '\$\$': '₹500 - ₹1000',
    '\$\$\$': '₹1000 - ₹2000',
    '\$\$\$\$': 'Above ₹2000',
  };
}
