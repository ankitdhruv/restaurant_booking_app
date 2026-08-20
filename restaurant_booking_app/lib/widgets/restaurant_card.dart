import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/restaurant_model.dart';
import '../services/maps_service.dart';
import '../utils/app_theme.dart';

class RestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  final double? distanceKm;
  final VoidCallback? onTap;

  const RestaurantCard({
    super.key,
    required this.restaurant,
    this.distanceKm,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            ClipRRect(
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(18)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: r.images.isNotEmpty
                    ? CachedNetworkImage(
                  imageUrl: r.images.first,
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: AppTheme.surfaceLight),
                  errorWidget: (_, __, ___) => Container(
                    color: AppTheme.surfaceLight,
                    child: const Icon(Icons.restaurant,
                        color: AppTheme.textMuted, size: 40),
                  ),
                )
                    : Container(
                  color: AppTheme.surfaceLight,
                  child: const Icon(Icons.restaurant,
                      color: AppTheme.textMuted, size: 40),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + Rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          r.name,
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (r.reviewCount > 0)
                        Row(
                          children: [
                            const Icon(Icons.star,
                                color: Color(0xFFFBBF24), size: 14),
                            const SizedBox(width: 3),
                            Text(
                              r.rating.toStringAsFixed(1),
                              style: GoogleFonts.dmSans(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Cuisine + Price
                  Row(
                    children: [
                      Text(r.priceRange,
                          style: GoogleFonts.dmSans(
                              color: AppTheme.textMuted, fontSize: 13)),
                      const Text(' • ',
                          style:
                          TextStyle(color: AppTheme.textMuted)),
                      Expanded(
                        child: Text(
                          r.cuisine,
                          style: GoogleFonts.dmSans(
                              color: AppTheme.textMuted, fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (distanceKm != null) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.near_me,
                          size: 14,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${distanceKm!.toStringAsFixed(1)} km away',
                          style: GoogleFonts.dmSans(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Address row + Maps button
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          color: AppTheme.textMuted, size: 13),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          r.address,
                          style: GoogleFonts.dmSans(
                              color: AppTheme.textMuted, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Compact maps button
                      GestureDetector(
                        onTap: () async {
                          await MapsService.openLocation(
                            latitude: r.latitude,
                            longitude: r.longitude,
                            googleMapsUrl: r.googleMapsUrl,
                            address: r.address,
                            label: r.name,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A73E8)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: const Color(0xFF1A73E8)
                                    .withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.map_outlined,
                                  color: Color(0xFF1A73E8), size: 12),
                              const SizedBox(width: 3),
                              Text('Maps',
                                  style: GoogleFonts.dmSans(
                                      color: const Color(0xFF1A73E8),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Time slots preview
                  if (r.timeSlots.isNotEmpty)
                    SizedBox(
                      height: 30,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: r.timeSlots.length > 4
                            ? 4
                            : r.timeSlots.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(width: 6),
                        itemBuilder: (_, i) {
                          if (i == 3 && r.timeSlots.length > 4) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '+${r.timeSlots.length - 3}',
                                style: GoogleFonts.dmSans(
                                    color: AppTheme.textMuted,
                                    fontSize: 11),
                              ),
                            );
                          }
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.primary
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: AppTheme.primary
                                      .withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              r.timeSlots[i],
                              style: GoogleFonts.dmSans(
                                  color: AppTheme.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
