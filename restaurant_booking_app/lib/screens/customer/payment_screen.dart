import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/app_theme.dart';

class PaymentScreen extends StatelessWidget {
  final VoidCallback onPaymentDone;

  const PaymentScreen({super.key, required this.onPaymentDone});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text("Complete Payment"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),

            Text(
              "Scan & Pay",
              style: GoogleFonts.dmSans(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            // 🔥 YOUR QR IMAGE
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Image.asset(
                "assets/images/upi_qr.jpeg", // 🔥 ADD YOUR QR HERE
                height: 220,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              "Pay using any UPI app\n(GPay, PhonePe, Paytm)",
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(color: AppTheme.textMuted),
            ),

            const Spacer(),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                onPaymentDone(); // 🔥 CONTINUE BOOKING
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text("I Have Paid"),
            ),
          ],
        ),
      ),
    );
  }
}