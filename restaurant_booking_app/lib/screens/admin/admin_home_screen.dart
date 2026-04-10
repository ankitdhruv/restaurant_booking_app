import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/booking_provider.dart';
import '../../utils/app_theme.dart';
import 'admin_restaurants_screen.dart';
import 'admin_bookings_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_profile_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;

  // Keep a reference so we can remove the listener in dispose()
  late RestaurantProvider _restaurantProvider;
  late BookingProvider _bookingProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user == null) return;

      _restaurantProvider = context.read<RestaurantProvider>();
      _bookingProvider = context.read<BookingProvider>();

      // Start listening to this admin's restaurants
      _restaurantProvider.listenToAdminRestaurants(auth.user!.uid);

      // Whenever the restaurant list changes, subscribe to each restaurant's bookings
      _restaurantProvider.addListener(_onRestaurantsChanged);
    });
  }

  void _onRestaurantsChanged() {
    final restaurants = _restaurantProvider.restaurants;
    for (final r in restaurants) {
      _bookingProvider.listenToRestaurantBookings(r.id);
    }
  }

  @override
  void dispose() {
    // Safely remove listener — avoids memory leak
    _restaurantProvider.removeListener(_onRestaurantsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      const AdminRestaurantsScreen(),
      const AdminBookingsScreen(),
      const AdminReportsScreen(),
      const AdminProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.cardBorder)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          backgroundColor: AppTheme.surface,
          selectedItemColor: AppTheme.primary,
          unselectedItemColor: AppTheme.textMuted,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.store_outlined),
              activeIcon: Icon(Icons.store),
              label: 'Restaurants',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined),
              activeIcon: Icon(Icons.calendar_today),
              label: 'Bookings',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart),
              label: 'Reports',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}