import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/restaurant_provider.dart';
import 'providers/booking_provider.dart';
import 'screens/splash_screen.dart';
import 'utils/app_theme.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Firebase init
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } else {
      Firebase.app();
    }
  } catch (e) {
    Firebase.app();
  }

  final restaurantProvider = RestaurantProvider();
  final bookingProvider = BookingProvider();
  final authProvider = AuthProvider(
    restaurantProvider: restaurantProvider,
    bookingProvider: bookingProvider,
  );

  // 🔥 OneSignal Init
  OneSignal.initialize("fae0dc80-cfbd-44fa-9c58-da87660d64a2");

  OneSignal.Debug.setLogLevel(OSLogLevel.verbose);

  await OneSignal.Notifications.requestPermission(true);

  // 🔥 Foreground notification
  OneSignal.Notifications.addForegroundWillDisplayListener((event) {
    event.notification.display();
  });

  // 🔥 PLAYER ID OBSERVER (FINAL WORKING)
  OneSignal.User.pushSubscription.addObserver((state) async {
    final playerId = state.current.id;

    debugPrint("🆔 OneSignal Player ID: $playerId");

    final user = fb_auth.FirebaseAuth.instance.currentUser;

    if (playerId != null && user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'playerId': playerId,
      }, SetOptions(merge: true));

      debugPrint("✅ Player ID saved to Firestore");
    } else {
      debugPrint("⚠️ Waiting for login to save playerId");
    }
  });

  runApp(MyApp(
    authProvider: authProvider,
    restaurantProvider: restaurantProvider,
    bookingProvider: bookingProvider,
  ));
}

class MyApp extends StatelessWidget {
  final AuthProvider authProvider;
  final RestaurantProvider restaurantProvider;
  final BookingProvider bookingProvider;

  const MyApp({
    super.key,
    required this.authProvider,
    required this.restaurantProvider,
    required this.bookingProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: restaurantProvider),
        ChangeNotifierProvider.value(value: bookingProvider),
        ChangeNotifierProvider.value(value: authProvider),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'TableBook Rajkot',
        theme: AppTheme.darkTheme,
        home: const SplashScreen(),
      ),
    );
  }
}