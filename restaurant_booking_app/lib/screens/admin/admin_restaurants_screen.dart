import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/restaurant_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/shimmer_loading.dart';
import 'add_edit_restaurant_screen.dart';
import 'admin_restaurant_detail_screen.dart';

class AdminRestaurantsScreen extends StatelessWidget {
  const AdminRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Restaurants'),
        automaticallyImplyLeading: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AddEditRestaurantScreen()),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                textStyle: GoogleFonts.dmSans(fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: Consumer<RestaurantProvider>(
        builder: (_, provider, __) {
          final restaurants = provider.restaurants;

          if (provider.isLoading && restaurants.isEmpty) {
            return ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: 3,
              itemBuilder: (_, __) => const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: ShimmerRestaurantCard(),
              ),
            );
          }

          if (restaurants.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.store_outlined,
                      color: AppTheme.textMuted, size: 60),
                  const SizedBox(height: 16),
                  Text('No restaurants yet',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textMuted, fontSize: 18)),
                  const SizedBox(height: 8),
                  Text('Add your first restaurant to start accepting bookings',
                      textAlign: TextAlign.center,
                      style:
                          GoogleFonts.dmSans(color: AppTheme.textMuted, fontSize: 13)),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AddEditRestaurantScreen()),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Restaurant'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: restaurants.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (_, i) {
              final r = restaurants[i];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AdminRestaurantDetailScreen(restaurantId: r.id),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.restaurant,
                            color: AppTheme.primary, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name,
                                style: GoogleFonts.dmSans(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15)),
                            const SizedBox(height: 4),
                            Text('${r.cuisine} • ${r.priceRange}',
                                style: GoogleFonts.dmSans(
                                    color: AppTheme.textMuted, fontSize: 12)),
                            const SizedBox(height: 4),
                            Text(r.address,
                                style: GoogleFonts.dmSans(
                                    color: AppTheme.textMuted, fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: r.isActive
                                  ? AppTheme.success.withOpacity(0.1)
                                  : AppTheme.error.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(r.isActive ? 'Active' : 'Inactive',
                                style: GoogleFonts.dmSans(
                                    color: r.isActive
                                        ? AppTheme.success
                                        : AppTheme.error,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(height: 8),
                          const Icon(Icons.chevron_right,
                              color: AppTheme.textMuted, size: 18),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
