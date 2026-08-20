import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/restaurant_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_constants.dart';
import '../../widgets/restaurant_card.dart';
import '../../widgets/shimmer_loading.dart';
import 'restaurant_detail_screen.dart';
import 'package:geolocator/geolocator.dart';



class RestaurantListScreen extends StatelessWidget {
  const RestaurantListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context)),
            SliverToBoxAdapter(child: _buildSearchBar(context)),
            SliverToBoxAdapter(child: _buildCuisineFilter(context)),
            SliverToBoxAdapter(
              child: Consumer<RestaurantProvider>(
                builder: (_, provider, __) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Book for dinner tonight',
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.restaurant, size: 18),
                                label: const Text("All Restaurants"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: !provider.nearbyOnly
                                      ? AppTheme.primary
                                      : AppTheme.surfaceLight,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(46),
                                ),
                                onPressed: () {
                                  provider.toggleNearby(false);
                                },
                              ),
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.near_me, size: 18),
                                label: const Text("Nearby"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: provider.nearbyOnly
                                      ? AppTheme.primary
                                      : AppTheme.surfaceLight,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(46),
                                ),
                                onPressed: () async {
                                  final ok =
                                  await provider.getCurrentLocation();

                                  if (ok) {
                                    provider.toggleNearby(true);
                                  } else {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            "Please enable location permission.",
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            _buildRestaurantList(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      color: AppTheme.primary, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    AppConstants.cityState,
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Center(
              child: Text(
                user?.name.isNotEmpty == true
                    ? user!.name[0].toUpperCase()
                    : 'U',
                style: GoogleFonts.dmSans(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: TextField(
        onChanged: context.read<RestaurantProvider>().setSearchQuery,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search restaurants, cuisines...',
          prefixIcon:
              const Icon(Icons.search, color: AppTheme.textMuted, size: 20),
          filled: true,
          fillColor: AppTheme.surfaceLight,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildCuisineFilter(BuildContext context) {
    final cuisines = ['All', ...AppConstants.cuisineTypes];
    return SizedBox(
      height: 50,
      child: Consumer<RestaurantProvider>(
        builder: (_, provider, __) => ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          itemCount: cuisines.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final cuisine = cuisines[i];
            final selected = cuisine == 'All'
                ? provider.selectedCuisine.isEmpty
                : provider.selectedCuisine == cuisine;
            return GestureDetector(
              onTap: () => provider
                  .setSelectedCuisine(cuisine == 'All' ? '' : cuisine),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.primary
                      : AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected ? AppTheme.primary : AppTheme.cardBorder,
                  ),
                ),
                child: Text(
                  cuisine,
                  style: GoogleFonts.dmSans(
                    color: selected ? Colors.white : AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRestaurantList(BuildContext context) {
    return Consumer<RestaurantProvider>(
      builder: (_, provider, __) {
        final restaurants = provider.restaurants;

        if (provider.isLoading && restaurants.isEmpty) {
          return SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) => const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: ShimmerRestaurantCard(),
              ),
              childCount: 4,
            ),
          );
        }

        if (restaurants.isEmpty) {
          return SliverToBoxAdapter(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: Column(
                  children: [
                    Icon(Icons.restaurant_outlined,
                        color: AppTheme.textMuted, size: 56),
                    const SizedBox(height: 16),
                    Text(
                      'No restaurants found',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textMuted, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
                  (_, i) {
                final restaurant = restaurants[i];

                double? distanceKm;

                if (provider.currentPosition != null &&
                    restaurant.latitude != null &&
                    restaurant.longitude != null) {
                  distanceKm = Geolocator.distanceBetween(
                    provider.currentPosition!.latitude,
                    provider.currentPosition!.longitude,
                    restaurant.latitude!,
                    restaurant.longitude!,
                  ) /
                      1000;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: RestaurantCard(
                    restaurant: restaurant,
                    distanceKm: distanceKm,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RestaurantDetailScreen(
                          restaurantId: restaurant.id,
                        ),
                      ),
                    ),
                  ),
                );
              },
              childCount: restaurants.length,
            ),
          ),
        );
      },
    );
  }
}
