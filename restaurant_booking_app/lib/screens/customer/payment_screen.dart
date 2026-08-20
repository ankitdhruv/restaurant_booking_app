import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:provider/provider.dart';
import '../../models/booking_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/payment_service.dart';
import '../../utils/app_theme.dart';

/// Handles real-time UPI payment via Razorpay.
///
/// Flow:
///   1. Create order on Razorpay API  →  get order_id
///   2. Open Razorpay checkout sheet (supports GPay, PhonePe, Paytm, UPI ID)
///   3. Customer pays ₹1 booking fee
///   4. On success: record payment in Firestore, booking → accepted
///   5. Navigate to confirmation screen
class PaymentScreen extends StatefulWidget {
  final BookingModel booking;
  final VoidCallback onPaymentSuccess;

  const PaymentScreen({
    super.key,
    required this.booking,
    required this.onPaymentSuccess,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final PaymentService _paymentService = PaymentService();
  late Razorpay _razorpay;

  bool _isCreatingOrder = false;
  bool _isVerifying = false;
  String? _errorMessage;
  String? _orderId;

  @override
  void initState() {
    super.initState();
    _initRazorpay();
    // Auto-start payment order creation when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) => _createOrder());
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR,   _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  // ── Step 1: Create order ─────────────────────────────────────
  Future<void> _createOrder() async {
    setState(() {
      _isCreatingOrder = true;
      _errorMessage = null;
    });

    try {
      final user = context.read<AuthProvider>().user!;
      final orderId = await _paymentService.createOrder(
        bookingId:      widget.booking.id,
        customerName:   user.name,
        customerEmail:  user.email,
        customerPhone:  user.phone ?? '',
        partySize: widget.booking.partySize,
      );
      setState(() {
        _orderId = orderId;
        _isCreatingOrder = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Could not initiate payment. Check internet & try again.';
        _isCreatingOrder = false;
      });
    }
  }

  // ── Step 2: Open Razorpay checkout ───────────────────────────
  void _openRazorpay() {
    if (_orderId == null) {
      _createOrder();
      return;
    }

    final user = context.read<AuthProvider>().user!;

    final options = {
      'key':           PaymentService.keyId,
      'order_id':      _orderId,
      'amount':        PaymentService.bookingFeeInPaise(widget.booking.partySize,),
      'currency':      'INR',
      'name':          'TableBook Rajkot',
      'description':   'Table booking fee — ${widget.booking.restaurantName}',
      'prefill': {
        'name':    user.name,
        'email':   user.email,
        'contact': user.phone ?? '',
      },
      'theme': {
        'color': '#E8412A',   // AppTheme.primary
      },
      // Show UPI, GPay, PhonePe, Paytm — all methods
      'method': {
        'upi':     true,
        'wallet':  true,
        'card':    false,
        'netbanking': false,
      },
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      setState(() => _errorMessage = 'Could not open payment. Try again.');
    }
  }

  // ── Step 3a: Payment SUCCESS ──────────────────────────────────
  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      // Record in Firestore and flip booking status → accepted
      await _paymentService.recordPayment(
        bookingId:         widget.booking.id,
        razorpayOrderId:   response.orderId ?? _orderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        status:            'paid',
        partySize: widget.booking.partySize,
      );

      if (!mounted) return;
      setState(() => _isVerifying = false);

      // Show success snackbar then fire callback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment successful! Booking confirmed.',
            style: GoogleFonts.dmSans(),
          ),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
        ),
      );

      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      widget.onPaymentSuccess();
    } catch (e) {
      setState(() {
        _isVerifying = false;
        _errorMessage = 'Payment done but confirmation failed. Contact support.';
      });
    }
  }

  // ── Step 3b: Payment FAILED ───────────────────────────────────
  void _onPaymentError(PaymentFailureResponse response) {
    setState(() {
      _errorMessage =
          response.message ?? 'Payment failed. Please try again.';
    });

    // Record failure in Firestore (booking stays pending)
    _paymentService.recordPayment(
      bookingId:         widget.booking.id,
      razorpayOrderId:   _orderId ?? '',
      razorpayPaymentId: '',
      status:            'failed',
      partySize: widget.booking.partySize,
    );
  }

  // ── Step 3c: External wallet selected ────────────────────────
  void _onExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Redirecting to ${response.walletName}...',
          style: GoogleFonts.dmSans(),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingAmount = PaymentService.bookingFeePerPerson * widget.booking.partySize;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Complete Payment'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ── Booking summary card ─────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Booking Summary',
                      style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
                  const SizedBox(height: 12),
                  _summaryRow(Icons.restaurant_outlined,
                      widget.booking.restaurantName),
                  const SizedBox(height: 8),
                  _summaryRow(Icons.table_restaurant_outlined,
                      'Table ${widget.booking.tableNumber}'),
                  const SizedBox(height: 8),
                  _summaryRow(Icons.access_time_outlined,
                      widget.booking.timeSlot),
                  const SizedBox(height: 8),
                  _summaryRow(Icons.people_outline,
                      '${widget.booking.partySize} guests'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Payment amount ───────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.currency_rupee,
                        color: AppTheme.primary, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Booking Fee',
                            style: GoogleFonts.dmSans(
                                color: AppTheme.textMuted, fontSize: 12)),
                        Text('₹$bookingAmount',
                            style: GoogleFonts.dmSans(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppTheme.success.withValues(alpha: 0.3)),
                    ),
                    child: Text('Non-Refundable',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.success,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── UPI apps supported ───────────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pay via',
                      style: GoogleFonts.dmSans(
                          color: AppTheme.textSecondary, fontSize: 12)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _upiLogo('G', const Color(0xFF4285F4), 'GPay'),
                      _upiLogo('P', const Color(0xFF5F259F), 'PhonePe'),
                      _upiLogo('P', const Color(0xFF00BAF2), 'Paytm'),
                      _upiLogo('U', const Color(0xFF097939), 'UPI ID'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Error message ────────────────────────────────
            if (_errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppTheme.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        color: AppTheme.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_errorMessage!,
                          style: const TextStyle(
                              color: AppTheme.error, fontSize: 13)),
                    ),
                  ],
                ),
              ),

            const Spacer(),

            // ── Order status indicator ───────────────────────
            if (_isCreatingOrder)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: AppTheme.primary, strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text('Preparing payment...',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.textMuted, fontSize: 13)),
                  ],
                ),
              ),

            if (_isVerifying)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: AppTheme.success, strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                    Text('Verifying payment...',
                        style: GoogleFonts.dmSans(
                            color: AppTheme.success, fontSize: 13)),
                  ],
                ),
              ),

            // ── Pay button ───────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: (_isCreatingOrder || _isVerifying)
                    ? null
                    : _openRazorpay,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  disabledBackgroundColor: AppTheme.surfaceLight,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline,
                        size: 18, color: Colors.white),
                    const SizedBox(width: 8),
                    Text(
                      _orderId == null
                          ? 'Preparing...'
                          : 'Pay ₹$bookingAmount & Confirm Booking',
                      style: GoogleFonts.dmSans(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Secured by Razorpay  •  256-bit SSL',
              style: GoogleFonts.dmSans(
                  color: AppTheme.textMuted, fontSize: 11),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(IconData icon, String text) => Row(
    children: [
      Icon(icon, color: AppTheme.textMuted, size: 16),
      const SizedBox(width: 10),
      Expanded(
        child: Text(text,
            style: GoogleFonts.dmSans(
                color: AppTheme.textSecondary, fontSize: 13)),
      ),
    ],
  );

  Widget _upiLogo(String letter, Color color, String label) => Column(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border:
          Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Center(
          child: Text(
            letter,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 18),
          ),
        ),
      ),
      const SizedBox(height: 5),
      Text(label,
          style: GoogleFonts.dmSans(
              color: AppTheme.textMuted, fontSize: 10)),
    ],
  );
}
