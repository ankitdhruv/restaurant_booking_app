import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/restaurant_model.dart';
import '../../models/table_model.dart';
import '../../models/booking_model.dart';
import '../../providers/booking_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/app_button.dart';
import 'booking_confirmation_screen.dart';
import 'payment_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class BookingScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  final List<TableModel> tables;

  const BookingScreen({
    super.key,
    required this.restaurant,
    required this.tables,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  // ── Booking window: today + next 2 days only ──────────
  final DateTime _firstDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  late final DateTime _lastDay = _firstDay.add(const Duration(days: 2));

  DateTime _selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  String? _selectedTimeSlot;
  TableModel? _selectedTable;
  int _partySize = 2;
  final _specialRequestsCtrl = TextEditingController();

  List<TableModel> get _filteredTables {
    int requiredCapacity;
    if (_partySize <= 2) {
      requiredCapacity = 2;
    } else if (_partySize <= 4) {
      requiredCapacity = 4;
    } else {
      requiredCapacity = 6;
    }
    return widget.tables
        .where((t) => t.capacity == requiredCapacity)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BookingProvider>().resetSlots();
    });
  }

  @override
  void dispose() {
    _specialRequestsCtrl.dispose();
    super.dispose();
  }

  Future<void> _callRestaurant(String phone) async {
    try {
      final cleanPhone = phone.replaceAll(RegExp(r'\s+'), '');
      final formattedPhone =
      cleanPhone.startsWith('+') ? cleanPhone : '+91$cleanPhone';
      final Uri uri = Uri(scheme: 'tel', path: formattedPhone);
      if (!await canLaunchUrl(uri)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Calling not supported on this device')),
          );
        }
        return;
      }
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Call failed')),
        );
      }
    }
  }

  void _onDateChanged(DateTime day) {
    // Guard: never allow a date outside the 3-day window
    final normalized =
    DateTime(day.year, day.month, day.day);
    if (normalized.isBefore(_firstDay) || normalized.isAfter(_lastDay)) {
      return;
    }
    setState(() {
      _selectedDate = normalized;
      _selectedTimeSlot = null;
    });
    if (_selectedTable != null) {
      context.read<BookingProvider>().listenToBookedSlots(
        restaurantId: widget.restaurant.id,
        tableId: _selectedTable!.id,
        date: normalized,
      );
    }
  }

  void _onTableSelected(TableModel table) {
    setState(() {
      _selectedTable = table;
      _selectedTimeSlot = null;
    });
    context.read<BookingProvider>().listenToBookedSlots(
      restaurantId: widget.restaurant.id,
      tableId: table.id,
      date: _selectedDate,
    );
  }

  Future<void> _confirmBooking() async {
    if (_selectedTable == null) {
      _showSnack('Please select a table');
      return;
    }
    if (_selectedTimeSlot == null) {
      _showSnack('Please select a time slot');
      return;
    }

    final user = context.read<AuthProvider>().user!;

    final booking = BookingModel(
      id: '',
      restaurantId: widget.restaurant.id,
      restaurantName: widget.restaurant.name,
      tableId: _selectedTable!.id,
      tableNumber: _selectedTable!.tableNumber,
      customerId: user.uid,
      customerName: user.name,
      customerEmail: user.email,
      customerPhone: user.phone,
      bookingDate: _selectedDate,
      timeSlot: _selectedTimeSlot!,
      partySize: _partySize,
      status: 'pending',
      specialRequests: _specialRequestsCtrl.text.trim().isEmpty
          ? null
          : _specialRequestsCtrl.text.trim(),
      createdAt: DateTime.now(),
    );

    final created =
    await context.read<BookingProvider>().createBooking(booking);
    if (!mounted) return;

    if (created == null) {
      final err = context.read<BookingProvider>().error;
      _showSnack(err ?? 'Booking failed. Please try again.');
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          booking: created,
          onPaymentSuccess: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => BookingConfirmationScreen(
                  booking: created.copyWith(status: 'accepted'),
                ),
              ),
                  (route) => route.isFirst,
            );
          },
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.dmSans()),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Reserve a Table'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRestaurantHeader(),
            const SizedBox(height: 24),
            _buildPartySizeSection(),
            const SizedBox(height: 24),
            _buildTableSection(),
            const SizedBox(height: 24),
            _buildDateSection(),
            const SizedBox(height: 24),
            _buildTimeSlotsSection(),
            const SizedBox(height: 24),
            _buildSpecialRequestsSection(),
            const SizedBox(height: 32),
            _buildConfirmButton(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ── Restaurant Header ────────────────────────────────────
  Widget _buildRestaurantHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.restaurant, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.restaurant.name,
                  style: GoogleFonts.dmSans(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
                Text(
                  widget.restaurant.address,
                  style: GoogleFonts.dmSans(
                      color: AppTheme.textMuted, fontSize: 12),
                ),
                if (widget.restaurant.phone != null)
                  GestureDetector(
                    onTap: () =>
                        _callRestaurant(widget.restaurant.phone!),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.phone,
                              color: AppTheme.primary, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            widget.restaurant.phone!,
                            style: GoogleFonts.dmSans(
                              color: AppTheme.primary,
                              fontSize: 12,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Party Size ───────────────────────────────────────────
  Widget _buildPartySizeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Party Size'),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 10,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final size = i + 1;
              final selected = _partySize == size;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _partySize = size;
                    if (_selectedTable != null) {
                      final validTables = _filteredTables;
                      if (!validTables
                          .any((t) => t.id == _selectedTable!.id)) {
                        _selectedTable = null;
                        _selectedTimeSlot = null;
                      }
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppTheme.primary
                        : AppTheme.surfaceLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.cardBorder),
                  ),
                  child: Center(
                    child: Text(
                      '$size',
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Table Selection ──────────────────────────────────────
  Widget _buildTableSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Select Table'),
        const SizedBox(height: 12),
        ...widget.tables.map((t) {
          int requiredCapacity;
          if (_partySize <= 2) {
            requiredCapacity = 2;
          } else if (_partySize <= 4) {
            requiredCapacity = 4;
          } else {
            requiredCapacity = 6;
          }
          final isValid = t.capacity == requiredCapacity;
          final selected = _selectedTable?.id == t.id;

          return IgnorePointer(
            ignoring: !isValid,
            child: GestureDetector(
              onTap: () {
                if (!isValid) return;
                _onTableSelected(t);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected
                      ? AppTheme.primary.withValues(alpha: 0.1)
                      : AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? AppTheme.primary
                        : AppTheme.cardBorder,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Opacity(
                  opacity: isValid ? 1 : 0.35,
                  child: Row(
                    children: [
                      Icon(Icons.table_restaurant,
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.textMuted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Table ${t.tableNumber}',
                              style: GoogleFonts.dmSans(
                                color: isValid
                                    ? Colors.white
                                    : AppTheme.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${t.tableType} • ${t.capacity} seats',
                              style: GoogleFonts.dmSans(
                                  color: AppTheme.textMuted,
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (selected)
                        const Icon(Icons.check_circle,
                            color: AppTheme.primary),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ── Date Section (TODAY + 2 DAYS ONLY) ──────────────────
  Widget _buildDateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title + availability badge
        Row(
          children: [
            _sectionTitle('Select Date'),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.event_available,
                      color: AppTheme.primary, size: 13),
                  const SizedBox(width: 5),
                  Text(
                    'Today & next 2 days',
                    style: GoogleFonts.dmSans(
                        color: AppTheme.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 3-day picker strip (simpler and clearer than a full calendar)
        Row(
          children: List.generate(3, (i) {
            final date = _firstDay.add(Duration(days: i));
            final isSelected = isSameDay(date, _selectedDate);
            final dayLabels = ['Today', 'Tomorrow', 'Day After'];
            return Expanded(
              child: GestureDetector(
                onTap: () => _onDateChanged(date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.only(right: i < 2 ? 10 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primary
                        : AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.cardBorder,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        dayLabels[i],
                        style: GoogleFonts.dmSans(
                          color: isSelected
                              ? Colors.white
                              : AppTheme.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${date.day}',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _monthAbbr(date.month),
                        style: GoogleFonts.dmSans(
                          color: isSelected
                              ? Colors.white70
                              : AppTheme.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  String _monthAbbr(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  // ── Time Slots ───────────────────────────────────────────
  Widget _buildTimeSlotsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionTitle('Select Time Slot'),
            const SizedBox(width: 8),
            if (_selectedTable != null)
              Consumer<BookingProvider>(
                builder: (_, bp, __) => bp.slotsLoading
                    ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      color: AppTheme.primary, strokeWidth: 2),
                )
                    : Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppTheme.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('Live',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.success,
                            fontSize: 11)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_selectedTable == null)
          Text(
            'Select a table above to see available slots',
            style: GoogleFonts.dmSans(
                color: AppTheme.textMuted, fontSize: 13),
          )
        else
          Consumer<BookingProvider>(
            builder: (_, bp, __) {
              final slots = widget.restaurant.timeSlots;
              if (slots.isEmpty) {
                return Text(
                  'No time slots defined for this restaurant',
                  style: GoogleFonts.dmSans(color: AppTheme.textMuted),
                );
              }
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: slots.map((slot) {
                  final booked = bp.isSlotBooked(slot);
                  final selected = _selectedTimeSlot == slot;
                  return GestureDetector(
                    onTap: booked
                        ? null
                        : () =>
                        setState(() => _selectedTimeSlot = slot),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: booked
                            ? AppTheme.surfaceLight.withValues(alpha: 0.3)
                            : selected
                            ? AppTheme.primary
                            : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: booked
                              ? AppTheme.cardBorder
                              .withValues(alpha: 0.3)
                              : selected
                              ? AppTheme.primary
                              : AppTheme.cardBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (booked)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: Icon(Icons.block,
                                  size: 12,
                                  color: AppTheme.textMuted
                                      .withValues(alpha: 0.4)),
                            ),
                          Text(
                            slot,
                            style: GoogleFonts.dmSans(
                              color: booked
                                  ? AppTheme.textMuted
                                  .withValues(alpha: 0.4)
                                  : Colors.white,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              fontSize: 13,
                              decoration: booked
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }

  // ── Special Requests ────────────────────────────────────
  Widget _buildSpecialRequestsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Special Requests (optional)'),
        const SizedBox(height: 12),
        TextField(
          controller: _specialRequestsCtrl,
          maxLines: 3,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'E.g. Window seat, birthday celebration...',
            hintStyle: GoogleFonts.dmSans(color: AppTheme.textMuted),
            filled: true,
            fillColor: AppTheme.surfaceLight,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                  color: AppTheme.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  // ── Confirm Button ──────────────────────────────────────
  Widget _buildConfirmButton() {
    return Consumer<BookingProvider>(
      builder: (_, bp, __) => AppButton(
        label: 'Confirm Booking',
        isLoading: bp.isLoading,
        onPressed: _confirmBooking,
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: GoogleFonts.dmSans(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    ),
  );
}
