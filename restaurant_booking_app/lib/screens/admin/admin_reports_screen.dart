import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/booking_model.dart';
import '../../providers/booking_provider.dart';
import '../../utils/app_theme.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  DateTime _selectedMonth = DateTime.now();

  void _prevMonth() => setState(() =>
  _selectedMonth =
      DateTime(_selectedMonth.year, _selectedMonth.month - 1));

  void _nextMonth() {
    final next =
    DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    if (next.isBefore(DateTime.now().add(const Duration(days: 32)))) {
      setState(() => _selectedMonth = next);
    }
  }

  List<BookingModel> _monthBookings(List<BookingModel> all) {
    return all
        .where((b) =>
    b.bookingDate.year == _selectedMonth.year &&
        b.bookingDate.month == _selectedMonth.month)
        .toList();
  }

  // ── Revenue helpers ─────────────────────────────────────

  /// Total paid revenue from a list in rupees
  double _revenue(List<BookingModel> list) =>
      list.where((b) => b.isPaid).fold(0, (s, b) => s + b.amountPaise) /
          100.0;

  /// Bookings paid today
  List<BookingModel> _todayPaid(List<BookingModel> all) {
    final today = DateTime.now();
    return all.where((b) {
      final bd = DateTime(
          b.bookingDate.year, b.bookingDate.month, b.bookingDate.day);
      final td = DateTime(today.year, today.month, today.day);
      return bd == td && b.isPaid;
    }).toList();
  }

  /// Daily revenue map for bar chart (day → paise)
  Map<int, int> _dailyRevenue(List<BookingModel> monthBookings) {
    final Map<int, int> map = {};
    for (final b in monthBookings.where((b) => b.isPaid)) {
      map[b.bookingDate.day] =
          (map[b.bookingDate.day] ?? 0) + b.amountPaise;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Reports'),
        automaticallyImplyLeading: false,
      ),
      body: Consumer<BookingProvider>(
        builder: (_, bp, __) {
          final allBookings = bp.restaurantBookings;
          final monthBookings = _monthBookings(allBookings);
          final accepted =
          monthBookings.where((b) => b.isAccepted).toList();
          final cancelled =
          monthBookings.where((b) => b.isCancelled).toList();
          final totalGuests =
          accepted.fold(0, (s, b) => s + b.partySize);

          // Revenue figures
          final todayRev = _revenue(_todayPaid(allBookings));
          final monthRev = _revenue(monthBookings);
          final totalRev = _revenue(allBookings);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Revenue summary (always visible, not month-filtered) ──
              _buildRevenueHeader(
                todayRev: todayRev,
                monthRev: monthRev,
                totalRev: totalRev,
                selectedMonth: _selectedMonth,
              ),
              const SizedBox(height: 16),

              _buildMonthPicker(),
              const SizedBox(height: 16),

              _buildKPIRow(monthBookings.length, accepted.length,
                  cancelled.length, totalGuests, monthRev),
              const SizedBox(height: 20),

              _buildDailyBarChart(monthBookings),
              const SizedBox(height: 20),

              // ── Daily revenue bar chart ──────────────────
              _buildDailyRevenueChart(monthBookings),
              const SizedBox(height: 20),

              _buildPeakHoursCard(accepted),
              const SizedBox(height: 20),
              _buildTopTablesCard(accepted),
              const SizedBox(height: 20),
              _buildWeekdayBreakdown(accepted),
              const SizedBox(height: 20),
              _buildPartySizeBreakdown(accepted),
              const SizedBox(height: 20),
              _buildRecentActivity(allBookings),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  // ── Revenue Header ─────────────────────────────────────────
  Widget _buildRevenueHeader({
    required double todayRev,
    required double monthRev,
    required double totalRev,
    required DateTime selectedMonth,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withValues(alpha: 0.18),
            AppTheme.success.withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.currency_rupee,
                  color: AppTheme.success, size: 18),
              const SizedBox(width: 6),
              Text('Revenue Overview',
                  style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
            ],
          ),
          const SizedBox(height: 16),

          // Total till date (hero number)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${totalRev.toStringAsFixed(2)}',
                style: GoogleFonts.dmSans(
                  color: AppTheme.success,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('total till date',
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Today vs This Month side by side
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today',
                          style: GoogleFonts.dmSans(
                              color: AppTheme.textMuted,
                              fontSize: 11)),
                      const SizedBox(height: 4),
                      Text(
                        '₹${todayRev.toStringAsFixed(2)}',
                        style: GoogleFonts.dmSans(
                          color: todayRev > 0
                              ? AppTheme.success
                              : AppTheme.textSecondary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('MMM yyyy').format(selectedMonth),
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textMuted,
                            fontSize: 11),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹${monthRev.toStringAsFixed(2)}',
                        style: GoogleFonts.dmSans(
                          color: monthRev > 0
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Month Picker ────────────────────────────────────────────
  Widget _buildMonthPicker() {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: Colors.white),
            onPressed: _prevMonth,
          ),
          Column(
            children: [
              Text(
                DateFormat('MMMM yyyy').format(_selectedMonth),
                style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700),
              ),
              Text('Monthly Report',
                  style: GoogleFonts.dmSans(
                      color: AppTheme.textMuted, fontSize: 12)),
            ],
          ),
          IconButton(
            icon:
            const Icon(Icons.chevron_right, color: Colors.white),
            onPressed: _nextMonth,
          ),
        ],
      ),
    );
  }

  // ── KPI Cards (with revenue) ────────────────────────────────
  Widget _buildKPIRow(int total, int confirmed, int cancelled,
      int guests, double monthRev) {
    final cancellationRate =
    total > 0 ? (cancelled / total * 100).toStringAsFixed(1) : '0';
    return Column(
      children: [
        Row(
          children: [
            _kpi('Total Bookings', '$total',
                Icons.calendar_month, AppTheme.primary),
            const SizedBox(width: 12),
            _kpi('Confirmed', '$confirmed',
                Icons.check_circle_outline, AppTheme.success),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _kpi('Total Guests', '$guests', Icons.people_outline,
                AppTheme.warning),
            const SizedBox(width: 12),
            _kpi('Cancel Rate', '$cancellationRate%',
                Icons.cancel_outlined, AppTheme.error),
          ],
        ),
        const SizedBox(height: 12),
        // Full-width monthly revenue KPI
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.currency_rupee,
                    color: AppTheme.success, size: 22),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '₹${monthRev.toStringAsFixed(2)}',
                    style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Revenue — ${DateFormat('MMMM yyyy').format(_selectedMonth)}',
                    style: GoogleFonts.dmSans(
                        color: AppTheme.textMuted, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpi(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                  Text(label,
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textMuted,
                          fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Daily Bookings Bar Chart ────────────────────────────────
  Widget _buildDailyBarChart(List<BookingModel> monthBookings) {
    final daysInMonth = DateUtils.getDaysInMonth(
        _selectedMonth.year, _selectedMonth.month);
    final Map<int, int> dailyCount = {};
    for (final b in monthBookings.where((b) => b.isAccepted)) {
      dailyCount[b.bookingDate.day] =
          (dailyCount[b.bookingDate.day] ?? 0) + 1;
    }
    final maxCount = dailyCount.values.isEmpty
        ? 1
        : dailyCount.values.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Daily Bookings', Icons.bar_chart),
          const SizedBox(height: 16),
          SizedBox(
            height: 100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(daysInMonth, (i) {
                final day = i + 1;
                final count = dailyCount[day] ?? 0;
                final barH =
                maxCount > 0 ? (count / maxCount) * 80 : 0.0;
                final isToday = DateTime.now().day == day &&
                    DateTime.now().month == _selectedMonth.month &&
                    DateTime.now().year == _selectedMonth.year;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: barH + 2,
                          decoration: BoxDecoration(
                            color: isToday
                                ? AppTheme.warning
                                : count > 0
                                ? AppTheme.primary
                                : AppTheme.surfaceLight,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(daysInMonth, (i) {
              final day = i + 1;
              return Expanded(
                child: Text(
                  day % 5 == 0 || day == 1 ? '$day' : '',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                      color: AppTheme.textMuted, fontSize: 8),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── Daily Revenue Bar Chart ─────────────────────────────────
  Widget _buildDailyRevenueChart(List<BookingModel> monthBookings) {
    final daysInMonth = DateUtils.getDaysInMonth(
        _selectedMonth.year, _selectedMonth.month);
    final dailyRev = _dailyRevenue(monthBookings);
    final maxPaise = dailyRev.values.isEmpty
        ? 1
        : dailyRev.values.reduce((a, b) => a > b ? a : b);

    // Total revenue for the month from this chart
    final monthTotal =
        dailyRev.values.fold(0, (s, v) => s + v) / 100.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _cardTitle('Daily Revenue', Icons.show_chart),
              Text(
                '₹${monthTotal.toStringAsFixed(2)}',
                style: GoogleFonts.dmSans(
                    color: AppTheme.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(daysInMonth, (i) {
                final day = i + 1;
                final paise = dailyRev[day] ?? 0;
                final barH =
                maxPaise > 0 ? (paise / maxPaise) * 80 : 0.0;
                final isToday = DateTime.now().day == day &&
                    DateTime.now().month == _selectedMonth.month &&
                    DateTime.now().year == _selectedMonth.year;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Tooltip(
                      message: day == DateTime.now().day
                          ? 'Today: ₹${(paise / 100).toStringAsFixed(0)}'
                          : '$day: ₹${(paise / 100).toStringAsFixed(0)}',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            height: barH + 2,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? AppTheme.warning
                                  : paise > 0
                                  ? AppTheme.success
                                  : AppTheme.surfaceLight,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(daysInMonth, (i) {
              final day = i + 1;
              return Expanded(
                child: Text(
                  day % 5 == 0 || day == 1 ? '$day' : '',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                      color: AppTheme.textMuted, fontSize: 8),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _legend(AppTheme.success, 'Revenue day'),
              const SizedBox(width: 16),
              _legend(AppTheme.warning, 'Today'),
              const SizedBox(width: 16),
              _legend(AppTheme.surfaceLight, 'No revenue'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
    children: [
      Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 4),
      Text(label,
          style: GoogleFonts.dmSans(
              color: AppTheme.textMuted, fontSize: 10)),
    ],
  );

  // ── Peak Hours ──────────────────────────────────────────────
  Widget _buildPeakHoursCard(List<BookingModel> accepted) {
    final Map<String, int> slotCount = {};
    for (final b in accepted) {
      slotCount[b.timeSlot] = (slotCount[b.timeSlot] ?? 0) + 1;
    }
    if (slotCount.isEmpty) {
      return _emptyCard('Peak Hours', Icons.schedule, 'No data yet');
    }
    final sorted = slotCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sorted.first.value;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Peak Hours', Icons.schedule),
          const SizedBox(height: 14),
          ...sorted.take(6).map((e) {
            final pct = e.value / maxVal;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(e.key,
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textSecondary,
                            fontSize: 12)),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        Container(
                            height: 8,
                            decoration: BoxDecoration(
                                color: AppTheme.surfaceLight,
                                borderRadius:
                                BorderRadius.circular(4))),
                        FractionallySizedBox(
                          widthFactor: pct,
                          child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                  color: pct > 0.7
                                      ? AppTheme.primary
                                      : pct > 0.4
                                      ? AppTheme.warning
                                      : AppTheme.success,
                                  borderRadius:
                                  BorderRadius.circular(4))),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${e.value}',
                      style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Top Tables ──────────────────────────────────────────────
  Widget _buildTopTablesCard(List<BookingModel> accepted) {
    final Map<String, int> tableCount = {};
    for (final b in accepted) {
      tableCount[b.tableNumber] =
          (tableCount[b.tableNumber] ?? 0) + 1;
    }
    if (tableCount.isEmpty) {
      return _emptyCard(
          'Top Tables', Icons.table_restaurant, 'No data yet');
    }
    final sorted = tableCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Top Tables', Icons.table_restaurant),
          const SizedBox(height: 14),
          Row(
            children: sorted.take(5).map((e) {
              final rank = sorted.indexOf(e);
              final medalColors = [
                const Color(0xFFFFD700),
                const Color(0xFFC0C0C0),
                const Color(0xFFCD7F32),
              ];
              final color = rank < 3
                  ? medalColors[rank]
                  : AppTheme.textMuted;
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: color.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    children: [
                      if (rank < 3)
                        Text(['🥇', '🥈', '🥉'][rank],
                            style: const TextStyle(fontSize: 18)),
                      Text('T${e.key}',
                          style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14)),
                      Text('${e.value} bkgs',
                          style: GoogleFonts.dmSans(
                              color: color, fontSize: 10)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Weekday Breakdown ───────────────────────────────────────
  Widget _buildWeekdayBreakdown(List<BookingModel> accepted) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final Map<int, int> dayCount = {
      1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0
    };
    for (final b in accepted) {
      dayCount[b.bookingDate.weekday] =
          (dayCount[b.bookingDate.weekday] ?? 0) + 1;
    }
    final maxVal = dayCount.values.isEmpty
        ? 1
        : dayCount.values.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Busiest Days', Icons.calendar_view_week),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (i) {
              final count = dayCount[i + 1] ?? 0;
              final barH =
              maxVal > 0 ? (count / maxVal) * 60.0 : 4.0;
              final isWeekend = i >= 5;
              return Expanded(
                child: Column(
                  children: [
                    Text('$count',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textMuted, fontSize: 10)),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      height: barH.clamp(4, 60),
                      margin:
                      const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: isWeekend
                            ? AppTheme.warning
                            : AppTheme.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(days[i],
                        style: GoogleFonts.dmSans(
                            color: isWeekend
                                ? AppTheme.warning
                                : AppTheme.textMuted,
                            fontSize: 10,
                            fontWeight: isWeekend
                                ? FontWeight.w700
                                : FontWeight.w400)),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── Party Size ──────────────────────────────────────────────
  Widget _buildPartySizeBreakdown(List<BookingModel> accepted) {
    final Map<String, int> sizeGroups = {
      '1-2': 0, '3-4': 0, '5-6': 0, '7+': 0
    };
    for (final b in accepted) {
      if (b.partySize <= 2) {
        sizeGroups['1-2'] = (sizeGroups['1-2'] ?? 0) + 1;
      } else if (b.partySize <= 4) {
        sizeGroups['3-4'] = (sizeGroups['3-4'] ?? 0) + 1;
      } else if (b.partySize <= 6) {
        sizeGroups['5-6'] = (sizeGroups['5-6'] ?? 0) + 1;
      } else {
        sizeGroups['7+'] = (sizeGroups['7+'] ?? 0) + 1;
      }
    }
    final total = accepted.length;
    final colors = [
      AppTheme.primary,
      AppTheme.success,
      AppTheme.warning,
      AppTheme.error
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Party Size Distribution', Icons.groups),
          const SizedBox(height: 14),
          if (total == 0)
            Center(
              child: Text('No data yet',
                  style:
                  GoogleFonts.dmSans(color: AppTheme.textMuted)),
            )
          else
            Column(
              children: sizeGroups.entries
                  .toList()
                  .asMap()
                  .entries
                  .map((entry) {
                final i = entry.key;
                final e = entry.value;
                final pct = total > 0 ? e.value / total : 0.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(e.key,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(
                                color: colors[i],
                                fontWeight: FontWeight.w700,
                                fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                                height: 10,
                                decoration: BoxDecoration(
                                    color: AppTheme.surfaceLight,
                                    borderRadius:
                                    BorderRadius.circular(5))),
                            FractionallySizedBox(
                              widthFactor: pct,
                              child: Container(
                                  height: 10,
                                  decoration: BoxDecoration(
                                      color: colors[i],
                                      borderRadius:
                                      BorderRadius.circular(5))),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${(pct * 100).toStringAsFixed(0)}%',
                          style: GoogleFonts.dmSans(
                              color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  // ── Recent Activity ─────────────────────────────────────────
  Widget _buildRecentActivity(List<BookingModel> all) {
    final recent = all.take(5).toList();
    if (recent.isEmpty) {
      return _emptyCard(
          'Recent Activity', Icons.history, 'No bookings yet');
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Recent Bookings', Icons.history),
          const SizedBox(height: 14),
          ...recent.map((b) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color:
                    AppTheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      b.customerName.isNotEmpty
                          ? b.customerName[0].toUpperCase()
                          : '?',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.customerName,
                          style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                      Text(
                        'T${b.tableNumber} • ${b.timeSlot} • ${DateFormat('d MMM').format(b.bookingDate)}',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textMuted,
                            fontSize: 11),
                      ),
                    ],
                  ),
                ),
                // Show amount if paid
                if (b.isPaid)
                  Text(
                    b.amountFormatted,
                    style: GoogleFonts.dmSans(
                        color: AppTheme.success,
                        fontWeight: FontWeight.w700,
                        fontSize: 12),
                  )
                else
                  _statusDot(b.status),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _statusDot(String status) {
    Color c;
    switch (status) {
      case 'accepted':
        c = AppTheme.success;
        break;
      case 'cancelled':
        c = AppTheme.error;
        break;
      case 'pending':
        c = AppTheme.warning;
        break;
      default:
        c = AppTheme.textMuted;
    }
    return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle));
  }

  Widget _cardTitle(String title, IconData icon) => Row(
    children: [
      Icon(icon, color: AppTheme.primary, size: 18),
      const SizedBox(width: 8),
      Text(title,
          style: GoogleFonts.dmSans(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15)),
    ],
  );

  Widget _emptyCard(String title, IconData icon, String msg) =>
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Column(
          children: [
            _cardTitle(title, icon),
            const SizedBox(height: 20),
            Icon(icon, color: AppTheme.textMuted, size: 36),
            const SizedBox(height: 8),
            Text(msg,
                style:
                GoogleFonts.dmSans(color: AppTheme.textMuted)),
          ],
        ),
      );
}