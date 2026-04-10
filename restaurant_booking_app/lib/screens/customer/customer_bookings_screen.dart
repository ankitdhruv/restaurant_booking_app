import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/booking_model.dart';
import '../../providers/booking_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/booking_status_badge.dart';

class CustomerBookingsScreen extends StatelessWidget {
  const CustomerBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('My Bookings'),
        automaticallyImplyLeading: false,
      ),
      body: Consumer<BookingProvider>(
        builder: (_, bp, __) {
          final bookings = bp.customerBookings;
          if (bookings.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      color: AppTheme.textMuted, size: 60),
                  const SizedBox(height: 16),
                  Text('No bookings yet',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textMuted, fontSize: 18)),
                  const SizedBox(height: 8),
                  Text('Book a table to get started',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textMuted, fontSize: 13)),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: bookings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (_, i) => _BookingCard(booking: bookings[i]),
          );
        },
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;
  const _BookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  booking.restaurantName,
                  style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              BookingStatusBadge(status: booking.status),
            ],
          ),
          const SizedBox(height: 12),
          _row(Icons.table_restaurant_outlined, 'Table ${booking.tableNumber}'),
          const SizedBox(height: 6),
          _row(Icons.calendar_today_outlined,
              DateFormat('EEE, MMM d, yyyy').format(booking.bookingDate)),
          const SizedBox(height: 6),
          _row(Icons.access_time_outlined, booking.timeSlot),
          const SizedBox(height: 6),
          _row(Icons.people_outline, '${booking.partySize} people'),
          if (booking.specialRequests != null) ...[
            const SizedBox(height: 6),
            _row(Icons.note_outlined, booking.specialRequests!),
          ],
          if (booking.isPending || booking.isAccepted) ...[
            const SizedBox(height: 16),
            const Divider(color: AppTheme.cardBorder, height: 1),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _showCancelDialog(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.error,
                  side: const BorderSide(color: AppTheme.error),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text('Cancel Booking',
                    style:
                        GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) => Row(
        children: [
          Icon(icon, color: AppTheme.textMuted, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style:
                    GoogleFonts.dmSans(color: AppTheme.textSecondary, fontSize: 13)),
          ),
        ],
      );

  void _showCancelDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Cancel Booking?',
            style: GoogleFonts.dmSans(
                color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text(
          'Are you sure you want to cancel this booking?',
          style: GoogleFonts.dmSans(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Keep',
                style: GoogleFonts.dmSans(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<BookingProvider>().cancelBooking(booking.id);
            },
            child: Text('Cancel Booking',
                style: GoogleFonts.dmSans(
                    color: AppTheme.error, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
