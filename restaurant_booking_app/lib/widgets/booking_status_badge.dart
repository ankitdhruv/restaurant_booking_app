// ════════════════════════════════════════════════
// FILE: lib/widgets/booking_status_badge.dart
// ════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';

class BookingStatusBadge extends StatelessWidget {
  final String status;
  const BookingStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;

    switch (status) {
      case 'pending':
        color = AppTheme.warning;
        label = 'Pending';
        break;
      case 'accepted':
        color = AppTheme.success;
        label = 'Accepted';
        break;
      case 'rejected':
        color = AppTheme.error;
        label = 'Rejected';
        break;
      case 'cancelled':
        color = AppTheme.textMuted;
        label = 'Cancelled';
        break;
      case 'completed':
        color = const Color(0xFF60A5FA);
        label = 'Completed';
        break;
      default:
        color = AppTheme.textMuted;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmSans(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
