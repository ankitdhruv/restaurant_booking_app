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
import 'package:url_launcher/url_launcher.dart'; // 🔥 make sure this is added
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
  DateTime _selectedDate = DateTime.now();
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
  Future<void> _callRestaurant(String phone) async {
    try {
      final cleanPhone = phone.replaceAll(RegExp(r'\s+'), '');
      final formattedPhone =
      cleanPhone.startsWith('+') ? cleanPhone : '+91$cleanPhone';

      final Uri uri = Uri(scheme: 'tel', path: formattedPhone);

      if (!await canLaunchUrl(uri)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Calling not supported on this device")),
        );
        return;
      }

      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Call failed")),
      );
    }
  }

  @override
  void dispose() {
    _specialRequestsCtrl.dispose();
    super.dispose();
  }

  void _onDateChanged(DateTime day) {
    setState(() {
      _selectedDate = day;
      _selectedTimeSlot = null;
    });
    if (_selectedTable != null) {
      context.read<BookingProvider>().listenToBookedSlots(
        restaurantId: widget.restaurant.id,
        tableId: _selectedTable!.id,
        date: day,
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

    // 🔥 STEP 1: OPEN PAYMENT SCREEN FIRST
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          onPaymentDone: () {},
        ),
      ),
    );

    // 🔥 STEP 2: AFTER PAYMENT → CREATE BOOKING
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
      status: 'accepted',
      specialRequests: _specialRequestsCtrl.text.trim().isEmpty
          ? null
          : _specialRequestsCtrl.text.trim(),
      createdAt: DateTime.now(),
    );

    final created =
    await context.read<BookingProvider>().createBooking(booking);

    if (!mounted) return;

    if (created != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => BookingConfirmationScreen(booking: created),
        ),
      );
    } else {
      final err = context.read<BookingProvider>().error;
      _showSnack(err ?? 'Booking failed. Please try again.');
    }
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

  // ── Restaurant Header ──────────────────────────────────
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
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                Text(
                  widget.restaurant.address,
                  style: GoogleFonts.dmSans(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),

                // 🔥 ADD THIS (CALL FEATURE)
                if (widget.restaurant.phone != null)
                  GestureDetector(
                    onTap: () => _callRestaurant(widget.restaurant.phone!),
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


  // ── Party Size ─────────────────────────────────────────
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

                    // 🔥 RESET TABLE IF INVALID
                    if (_selectedTable != null) {
                      final validTables = _filteredTables;
                      if (!validTables.any((t) => t.id == _selectedTable!.id)) {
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
                    color: selected ? AppTheme.primary : AppTheme.surfaceLight,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                      selected ? AppTheme.primary : AppTheme.cardBorder,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$size',
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w400,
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

  // ── Table Selection ────────────────────────────────────
  Widget _buildTableSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Select Table'),
        const SizedBox(height: 12),

        ...widget.tables.map((t) {
          // 🔥 REQUIRED CAPACITY LOGIC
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
            ignoring: !isValid, // ❌ COMPLETELY BLOCK TOUCH
            child: GestureDetector(
              onTap: () {
                if (!isValid) return; // 🔥 DOUBLE SAFETY

                setState(() {
                  _selectedTable = t;
                  _selectedTimeSlot = null;
                });

                context.read<BookingProvider>().listenToBookedSlots(
                  restaurantId: widget.restaurant.id,
                  tableId: t.id,
                  date: _selectedDate,
                );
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
                  opacity: isValid ? 1 : 0.35, // 🔥 CLEARLY DISABLED LOOK
                  child: Row(
                    children: [
                      Icon(
                        Icons.table_restaurant,
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                                fontSize: 12,
                              ),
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




  // ── Date Picker ────────────────────────────────────────
  Widget _buildDateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Select Date'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.cardBorder),
          ),
          child: TableCalendar(
            firstDay: DateTime.now(),
            lastDay: DateTime.now().add(const Duration(days: 90)),
            focusedDay: _selectedDate,
            selectedDayPredicate: (d) => isSameDay(d, _selectedDate),
            onDaySelected: (selected, _) => _onDateChanged(selected),
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: AppTheme.primary,
                shape: BoxShape.circle,
              ),
              defaultTextStyle: GoogleFonts.dmSans(color: Colors.white),
              weekendTextStyle:
              GoogleFonts.dmSans(color: AppTheme.textSecondary),
              outsideTextStyle: GoogleFonts.dmSans(color: AppTheme.textMuted),
              disabledTextStyle: GoogleFonts.dmSans(
                  color: AppTheme.textMuted.withValues(alpha: 0.3)),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: GoogleFonts.dmSans(
                  color: Colors.white, fontWeight: FontWeight.w700),
              leftChevronIcon:
              const Icon(Icons.chevron_left, color: Colors.white),
              rightChevronIcon:
              const Icon(Icons.chevron_right, color: Colors.white),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle:
              GoogleFonts.dmSans(color: AppTheme.textMuted, fontSize: 12),
              weekendStyle:
              GoogleFonts.dmSans(color: AppTheme.textMuted, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  // ── Time Slots (real-time stream) ──────────────────────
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
                    Text(
                      'Live',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.success, fontSize: 11),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_selectedTable == null)
          Text(
            'Select a table above to see available slots',
            style: GoogleFonts.dmSans(color: AppTheme.textMuted, fontSize: 13),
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
                        : () => setState(() => _selectedTimeSlot = slot),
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
                              ? AppTheme.cardBorder.withValues(alpha: 0.3)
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
                              child: Icon(
                                Icons.block,
                                size: 12,
                                color:
                                AppTheme.textMuted.withValues(alpha: 0.4),
                              ),
                            ),
                          Text(
                            slot,
                            style: GoogleFonts.dmSans(
                              color: booked
                                  ? AppTheme.textMuted.withValues(alpha: 0.4)
                                  : Colors.white,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              fontSize: 13,
                              decoration:
                              booked ? TextDecoration.lineThrough : null,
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

  // ── Special Requests ───────────────────────────────────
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
              borderSide: const BorderSide(color: AppTheme.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  // ── Confirm Button ─────────────────────────────────────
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