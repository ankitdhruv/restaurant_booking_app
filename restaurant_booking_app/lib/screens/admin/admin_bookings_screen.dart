import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/booking_model.dart';
import '../../providers/booking_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_constants.dart';
import '../../widgets/booking_status_badge.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  String? _selectedRestaurantId;

  DateTime? _fromDate;
  DateTime? _toDate;
  bool _filterActive = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  List<BookingModel> _applyFilters(List<BookingModel> all, String status) {
    var list = status == 'all'
        ? all
        : all.where((b) => b.status == status).toList();

    if (_selectedRestaurantId != null) {
      list = list
          .where((b) => b.restaurantId == _selectedRestaurantId)
          .toList();
    }

    if (_filterActive) {
      if (_fromDate != null) {
        list = list.where((b) {
          final bd = DateTime(
              b.bookingDate.year, b.bookingDate.month, b.bookingDate.day);
          final fd =
          DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
          return !bd.isBefore(fd);
        }).toList();
      }
      if (_toDate != null) {
        list = list.where((b) {
          final bd = DateTime(
              b.bookingDate.year, b.bookingDate.month, b.bookingDate.day);
          final td =
          DateTime(_toDate!.year, _toDate!.month, _toDate!.day);
          return !bd.isAfter(td);
        }).toList();
      }
    }
    return list;
  }

  Future<void> _pickFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
      _fromDate ?? DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => _datePickerTheme(ctx, child),
    );
    if (picked != null) {
      setState(() {
        _fromDate = picked;
        _filterActive = true;
      });
    }
  }

  Future<void> _pickToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => _datePickerTheme(ctx, child),
    );
    if (picked != null) {
      setState(() {
        _toDate = picked;
        _filterActive = true;
      });
    }
  }

  Widget _datePickerTheme(BuildContext ctx, Widget? child) {
    return Theme(
      data: ThemeData.dark().copyWith(
        colorScheme: const ColorScheme.dark(
          primary: AppTheme.primary,
          surface: AppTheme.surface,
        ),
      ),
      child: child!,
    );
  }

  void _clearFilters() {
    setState(() {
      _fromDate = null;
      _toDate = null;
      _filterActive = false;
    });
  }

  void _setQuickFilter(String range) {
    final now = DateTime.now();
    switch (range) {
      case 'today':
        final from = DateTime(now.year, now.month, now.day);
        setState(() {
          _fromDate = from;
          _toDate = now;
          _filterActive = true;
        });
        break;
      case 'week':
        setState(() {
          _fromDate = now.subtract(const Duration(days: 7));
          _toDate = now;
          _filterActive = true;
        });
        break;
      case 'month':
        setState(() {
          _fromDate = DateTime(now.year, now.month, 1);
          _toDate = now;
          _filterActive = true;
        });
        break;
      case 'lastmonth':
        setState(() {
          _fromDate = DateTime(now.year, now.month - 1, 1);
          _toDate = DateTime(now.year, now.month, 0);
          _filterActive = true;
        });
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final restaurants = context.watch<RestaurantProvider>().restaurants;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Bookings'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(
              Icons.filter_list,
              color: _filterActive ? AppTheme.primary : AppTheme.textMuted,
            ),
            onPressed: () => _showFilterSheet(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textMuted,
          indicatorColor: AppTheme.primary,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Accepted'),
            Tab(text: 'All'),
            Tab(text: 'Cancelled'),
            Tab(text: 'Pending'),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_filterActive) _buildFilterBanner(),
          if (restaurants.length > 1) _buildRestaurantFilter(restaurants),
          _buildQuickFilters(),
          Expanded(
            child: Consumer<BookingProvider>(
              builder: (_, bp, __) {
                final all = bp.restaurantBookings;
                return TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _BookingList(
                      bookings: _applyFilters(
                          all, AppConstants.bookingAccepted),
                    ),
                    _BookingList(
                      bookings: _applyFilters(all, 'all'),
                      showStats: true,
                    ),
                    _BookingList(
                      bookings: _applyFilters(
                          all, AppConstants.bookingCancelled),
                    ),
                    _BookingList(
                      bookings: _applyFilters(
                          all, AppConstants.bookingPending),
                      showActions: true,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBanner() {
    String dateText = '';
    if (_fromDate != null && _toDate != null) {
      dateText =
      '${DateFormat('d MMM').format(_fromDate!)} – ${DateFormat('d MMM yyyy').format(_toDate!)}';
    } else if (_fromDate != null) {
      dateText = 'From ${DateFormat('d MMM yyyy').format(_fromDate!)}';
    } else if (_toDate != null) {
      dateText = 'Until ${DateFormat('d MMM yyyy').format(_toDate!)}';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTheme.primary.withValues(alpha: 0.1),
      child: Row(
        children: [
          const Icon(Icons.filter_alt, color: AppTheme.primary, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(dateText,
                style: GoogleFonts.dmSans(
                    color: AppTheme.primary, fontSize: 13)),
          ),
          GestureDetector(
            onTap: _clearFilters,
            child: const Icon(Icons.close,
                color: AppTheme.primary, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildRestaurantFilter(dynamic restaurants) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _chip('All', null),
          ...restaurants.map<Widget>((r) => _chip(r.name, r.id)),
        ],
      ),
    );
  }

  Widget _buildQuickFilters() {
    final filters = [
      ('Today', 'today'),
      ('This Week', 'week'),
      ('This Month', 'month'),
      ('Last Month', 'lastmonth'),
    ];
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: filters
            .map((f) => GestureDetector(
          onTap: () => _setQuickFilter(f.$2),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorder),
            ),
            child: Text(f.$1,
                style: GoogleFonts.dmSans(
                    color: AppTheme.textSecondary,
                    fontSize: 12)),
          ),
        ))
            .toList(),
      ),
    );
  }

  Widget _chip(String label, String? id) {
    final selected = _selectedRestaurantId == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedRestaurantId = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : AppTheme.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: selected ? AppTheme.primary : AppTheme.cardBorder),
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.dmSans(
                  color: selected
                      ? Colors.white
                      : AppTheme.textSecondary,
                  fontSize: 12)),
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Filter Bookings',
                    style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                if (_filterActive)
                  TextButton(
                    onPressed: () {
                      _clearFilters();
                      Navigator.pop(context);
                    },
                    child: Text('Clear All',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.error)),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Date Range',
                style: GoogleFonts.dmSans(
                    color: AppTheme.textSecondary, fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Navigator.pop(context);
                      await _pickFromDate();
                    },
                    child: _dateBox(
                        'From',
                        _fromDate != null
                            ? DateFormat('d MMM yyyy')
                            .format(_fromDate!)
                            : 'Select'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Navigator.pop(context);
                      await _pickToDate();
                    },
                    child: _dateBox(
                        'To',
                        _toDate != null
                            ? DateFormat('d MMM yyyy').format(_toDate!)
                            : 'Select'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Quick Select',
                style: GoogleFonts.dmSans(
                    color: AppTheme.textSecondary, fontSize: 13)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ('Today', 'today'),
                ('This Week', 'week'),
                ('This Month', 'month'),
                ('Last Month', 'lastmonth'),
              ]
                  .map((f) => GestureDetector(
                onTap: () {
                  _setQuickFilter(f.$2);
                  Navigator.pop(context);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.cardBorder),
                  ),
                  child: Text(f.$1,
                      style: GoogleFonts.dmSans(
                          color: Colors.white)),
                ),
              ))
                  .toList(),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _dateBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.dmSans(
                  color: AppTheme.textMuted, fontSize: 11)),
          const SizedBox(height: 4),
          Text(value,
              style: GoogleFonts.dmSans(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ─── Booking List ──────────────────────────────────────────

class _BookingList extends StatelessWidget {
  final List<BookingModel> bookings;
  final bool showActions;
  final bool showStats;

  const _BookingList({
    required this.bookings,
    this.showActions = false,
    this.showStats = false,
  });

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_outlined,
                color: AppTheme.textMuted, size: 56),
            const SizedBox(height: 12),
            Text('No bookings here',
                style: GoogleFonts.dmSans(
                    color: AppTheme.textMuted, fontSize: 16)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        if (showStats) _BookingStatsSummary(bookings: bookings),
        ...bookings.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _AdminBookingCard(
              booking: b, showActions: showActions),
        )),
      ],
    );
  }
}

// ─── Stats Summary (with revenue) ─────────────────────────

class _BookingStatsSummary extends StatelessWidget {
  final List<BookingModel> bookings;
  const _BookingStatsSummary({required this.bookings});

  @override
  Widget build(BuildContext context) {
    final accepted = bookings.where((b) => b.isAccepted).length;
    final cancelled = bookings.where((b) => b.isCancelled).length;
    final totalPeople = bookings
        .where((b) => b.isAccepted)
        .fold(0, (sum, b) => sum + b.partySize);

    // Revenue = sum of amountPaise for all paid bookings
    final totalRevenuePaise = bookings
        .where((b) => b.isPaid)
        .fold(0, (sum, b) => sum + b.amountPaise);
    final totalRevenue = totalRevenuePaise / 100.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Summary',
              style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15)),
          const SizedBox(height: 12),
          Row(
            children: [
              _statBox('Total', '${bookings.length}', AppTheme.primary),
              const SizedBox(width: 8),
              _statBox('Confirmed', '$accepted', AppTheme.success),
              const SizedBox(width: 8),
              _statBox('Cancelled', '$cancelled', AppTheme.error),
              const SizedBox(width: 8),
              _statBox('Guests', '$totalPeople', AppTheme.warning),
            ],
          ),
          const SizedBox(height: 12),
          // Revenue row spanning full width
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFF22C55E)
                      .withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.currency_rupee,
                      color: Color(0xFF22C55E), size: 18),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '₹${totalRevenue.toStringAsFixed(2)}',
                      style: GoogleFonts.dmSans(
                          color: const Color(0xFF22C55E),
                          fontSize: 20,
                          fontWeight: FontWeight.w800),
                    ),
                    Text('Total Revenue (paid bookings)',
                        style: GoogleFonts.dmSans(
                            color: const Color(0xFF22C55E)
                                .withValues(alpha: 0.7),
                            fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(value,
                style: GoogleFonts.dmSans(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            Text(label,
                style: GoogleFonts.dmSans(
                    color: color.withValues(alpha: 0.8),
                    fontSize: 9)),
          ],
        ),
      ),
    );
  }
}

// ─── Booking Card ──────────────────────────────────────────

class _AdminBookingCard extends StatelessWidget {
  final BookingModel booking;
  final bool showActions;
  const _AdminBookingCard(
      {required this.booking, this.showActions = false});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: b.isAccepted
              ? AppTheme.success.withValues(alpha: 0.25)
              : b.isCancelled
              ? AppTheme.error.withValues(alpha: 0.2)
              : AppTheme.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: customer name + status badge
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.customerName,
                        style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
                    Text(b.customerEmail,
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textMuted,
                            fontSize: 11)),
                  ],
                ),
              ),
              BookingStatusBadge(status: b.status),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: AppTheme.cardBorder, height: 1),
          const SizedBox(height: 10),

          // Details grid
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row(Icons.table_restaurant_outlined,
                        'Table ${b.tableNumber}'),
                    const SizedBox(height: 5),
                    _row(
                        Icons.calendar_today_outlined,
                        DateFormat('d MMM yyyy')
                            .format(b.bookingDate)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row(Icons.access_time_outlined, b.timeSlot),
                    const SizedBox(height: 5),
                    _row(Icons.people_outline,
                        '${b.partySize} guests'),
                  ],
                ),
              ),
            ],
          ),

          // ── Payment amount row ──────────────────────────
          if (b.payment != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: b.payment!.isPaid
                    ? AppTheme.success.withValues(alpha: 0.07)
                    : b.payment!.isRefunded
                    ? AppTheme.warning.withValues(alpha: 0.07)
                    : AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: b.payment!.isPaid
                      ? AppTheme.success.withValues(alpha: 0.25)
                      : b.payment!.isRefunded
                      ? AppTheme.warning.withValues(alpha: 0.25)
                      : AppTheme.cardBorder,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    b.payment!.isRefunded
                        ? Icons.undo
                        : Icons.currency_rupee,
                    size: 14,
                    color: b.payment!.isPaid
                        ? AppTheme.success
                        : b.payment!.isRefunded
                        ? AppTheme.warning
                        : AppTheme.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    b.payment!.amountFormatted,
                    style: GoogleFonts.dmSans(
                      color: b.payment!.isPaid
                          ? AppTheme.success
                          : b.payment!.isRefunded
                          ? AppTheme.warning
                          : AppTheme.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    b.payment!.isPaid
                        ? '• Paid'
                        : b.payment!.isRefunded
                        ? '• Refunded'
                        : '• ${b.payment!.status}',
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 11),
                  ),
                  const Spacer(),
                  // Payment ID (shortened)
                  if (b.payment!.paymentId.isNotEmpty)
                    Text(
                      b.payment!.paymentId.length > 12
                          ? '${b.payment!.paymentId.substring(0, 12)}…'
                          : b.payment!.paymentId,
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                          ),
                    ),
                ],
              ),
            ),
          ],

          if (b.specialRequests != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.note_outlined,
                      color: AppTheme.textMuted, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(b.specialRequests!,
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textSecondary,
                            fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],

          // Actions for pending bookings
          if (showActions && b.isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _reject(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.error,
                      side: const BorderSide(color: AppTheme.error),
                      padding:
                      const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text('Reject',
                        style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _accept(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                      padding:
                      const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text('Accept',
                        style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) => Row(
    children: [
      Icon(icon, color: AppTheme.textMuted, size: 14),
      const SizedBox(width: 6),
      Expanded(
        child: Text(text,
            style: GoogleFonts.dmSans(
                color: AppTheme.textSecondary, fontSize: 12)),
      ),
    ],
  );

  void _accept(BuildContext context) async {
    await context.read<BookingProvider>().acceptBooking(booking.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Booking accepted!'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  void _reject(BuildContext context) async {
    await context.read<BookingProvider>().rejectBooking(booking.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Booking rejected'),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }
}