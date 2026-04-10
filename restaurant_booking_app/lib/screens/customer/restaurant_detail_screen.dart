import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/restaurant_model.dart';
import '../../models/table_model.dart';
import '../../providers/restaurant_provider.dart';
import '../../services/maps_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/rating_stars.dart';
import 'booking_screen.dart';
import 'package:url_launcher/url_launcher.dart';


class RestaurantDetailScreen extends StatefulWidget {
  final String restaurantId;
  const RestaurantDetailScreen({super.key, required this.restaurantId});

  @override
  State<RestaurantDetailScreen> createState() =>
      _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  int _imageIndex = 0;

  Future<void> _callRestaurant(String phone) async {
    try {
      final cleanPhone = phone.replaceAll(RegExp(r'\s+'), '');
      final formattedPhone =
      cleanPhone.startsWith('+') ? cleanPhone : '+91$cleanPhone';

      final Uri uri = Uri(scheme: 'tel', path: formattedPhone);

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not open dialer")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Call failed")),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<RestaurantProvider>();
      provider.resetTableState();
      provider.selectRestaurant(widget.restaurantId);
      provider.listenToTables(widget.restaurantId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RestaurantProvider>(
      builder: (_, provider, __) {
        final restaurant = provider.selectedRestaurant;
        if (restaurant == null || provider.isLoading) {
          return const Scaffold(
            backgroundColor: AppTheme.background,
            body: Center(
                child:
                CircularProgressIndicator(color: AppTheme.primary)),
          );
        }
        return _buildContent(
            context, restaurant, provider.tables, provider.tablesLoading);
      },
    );
  }

  Widget _buildContent(BuildContext context, RestaurantModel r,
      List<TableModel> tables, bool tablesLoading) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context, r),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfo(r),
                  const SizedBox(height: 16),
                  _buildMapsButton(r),
                  const SizedBox(height: 24),
                  _buildTimeSlotsSection(r),
                  const SizedBox(height: 24),
                  _buildTablesSection(tables, tablesLoading),
                  const SizedBox(height: 24),
                  _buildDescriptionSection(r),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
      _buildBookButton(context, r, tables, tablesLoading),
    );
  }

  // ── Sliver App Bar (image gallery) ──────────────────────
  Widget _buildSliverAppBar(BuildContext context, RestaurantModel r) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: AppTheme.background,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.arrow_back_ios_new,
              color: Colors.white, size: 18),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: r.images.isEmpty
            ? Container(
          color: AppTheme.surface,
          child: const Icon(Icons.restaurant,
              color: AppTheme.textMuted, size: 60),
        )
            : Stack(
          children: [
            PageView.builder(
              itemCount: r.images.length,
              onPageChanged: (i) =>
                  setState(() => _imageIndex = i),
              itemBuilder: (_, i) => CachedNetworkImage(
                imageUrl: r.images[i],
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    Container(color: AppTheme.surface),
                errorWidget: (_, __, ___) =>
                    Container(color: AppTheme.surface),
              ),
            ),
            if (r.images.length > 1)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    r.images.length,
                        (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin:
                      const EdgeInsets.symmetric(horizontal: 3),
                      width: _imageIndex == i ? 20 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _imageIndex == i
                            ? AppTheme.primary
                            : Colors.white54,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'See all ${r.images.length} photos',
                  style: GoogleFonts.dmSans(
                      color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Info chips ───────────────────────────────────────────
  Widget _buildInfo(RestaurantModel r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          r.name,
          style: GoogleFonts.dmSans(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            RatingStars(rating: r.rating),
            const SizedBox(width: 8),
            Text(
              '${r.rating.toStringAsFixed(1)} (${r.reviewCount} reviews)',
              style: GoogleFonts.dmSans(
                  color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _infoChip(Icons.restaurant_outlined, r.cuisine),
            _infoChip(Icons.attach_money, r.priceRange),
            _infoChip(Icons.location_on_outlined, r.address),
            if (r.phone != null)
              GestureDetector(
                onTap: () => _callRestaurant(r.phone!),
                child: _infoChip(Icons.phone_outlined, r.phone!),
              ),
          ],
        ),
      ],
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.textMuted, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                style: GoogleFonts.dmSans(
                    color: AppTheme.textSecondary, fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  // ── Google Maps Button ────────────────────────────────────
  Widget _buildMapsButton(RestaurantModel r) {
    return GestureDetector(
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
        width: double.infinity,
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A73E8).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: const Color(0xFF1A73E8).withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF1A73E8).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.map_outlined,
                  color: Color(0xFF1A73E8), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Open in Google Maps',
                    style: GoogleFonts.dmSans(
                      color: const Color(0xFF1A73E8),
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    r.hasLocation
                        ? 'Tap to get directions'
                        : 'Search by address',
                    style: GoogleFonts.dmSans(
                        color: const Color(0xFF1A73E8).withValues(alpha: 0.7),
                        fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.open_in_new,
                color: Color(0xFF1A73E8), size: 16),
          ],
        ),
      ),
    );
  }

  // ── Time Slots ───────────────────────────────────────────
  Widget _buildTimeSlotsSection(RestaurantModel r) {
    if (r.timeSlots.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Available Time Slots',
            style: GoogleFonts.dmSans(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: r.timeSlots
              .map((slot) => Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color:
                  AppTheme.primary.withValues(alpha: 0.4)),
            ),
            child: Text(slot,
                style: GoogleFonts.dmSans(
                    color: AppTheme.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ))
              .toList(),
        ),
      ],
    );
  }

  // ── Tables ───────────────────────────────────────────────
  Widget _buildTablesSection(
      List<TableModel> tables, bool loading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Available Tables',
            style: GoogleFonts.dmSans(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (loading)
          Column(
            children: List.generate(
              2,
                  (_) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  children: [
                    Container(
                        width: 44,
                        height: 44,
                        color: AppTheme.surfaceLight),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                            width: 100,
                            height: 12,
                            color: AppTheme.surfaceLight),
                        const SizedBox(height: 6),
                        Container(
                            width: 70,
                            height: 10,
                            color: AppTheme.surfaceLight),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (tables.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Column(
              children: [
                const Icon(Icons.table_restaurant,
                    color: AppTheme.textMuted, size: 36),
                const SizedBox(height: 8),
                Text('No tables added yet',
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 14)),
                const SizedBox(height: 4),
                Text("The restaurant owner hasn't added tables yet",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 12)),
              ],
            ),
          )
        else
          ...tables.map((t) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.table_restaurant,
                      color: AppTheme.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Table ${t.tableNumber}',
                          style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                      Text(
                          '${t.tableType} • Up to ${t.capacity} people',
                          style: GoogleFonts.dmSans(
                              color: AppTheme.textMuted,
                              fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color:
                    AppTheme.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('Available',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.success,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          )),
      ],
    );
  }

  // ── About ─────────────────────────────────────────────────
  Widget _buildDescriptionSection(RestaurantModel r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About',
            style: GoogleFonts.dmSans(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(r.description,
            style: GoogleFonts.dmSans(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.6)),
      ],
    );
  }

  // ── Reserve Button ────────────────────────────────────────
  Widget _buildBookButton(BuildContext context, RestaurantModel r,
      List<TableModel> tables, bool tablesLoading) {
    final canBook = !tablesLoading && tables.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: const BoxDecoration(
        color: AppTheme.background,
        border: Border(top: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: ElevatedButton(
        onPressed: canBook
            ? () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                BookingScreen(restaurant: r, tables: tables),
          ),
        )
            : null,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: AppTheme.primary,
          disabledBackgroundColor: AppTheme.surfaceLight,
        ),
        child: tablesLoading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
              color: Colors.white, strokeWidth: 2),
        )
            : Text(
          tables.isEmpty
              ? 'No Tables Available'
              : 'Reserve a Table',
          style: GoogleFonts.dmSans(
              fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
