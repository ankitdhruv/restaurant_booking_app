import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  static const String appId = "fae0dc80-cfbd-44fa-9c58-da87660d64a2";
  static const String restApiKey = "os_v2_app_7lqnzagpxvcpvhcy3kdwmdleuid55c7jlu3uguvh7gn45pjhyzjz352ggqklvpqka7fojli3z35gzwdh2air5zj6g5dt2ogwrfcvggy";

  // ── INIT ONESIGNAL ─────────────────────────────
  static Future<void> initOneSignal() async {
    OneSignal.initialize(appId);
    await OneSignal.Notifications.requestPermission(true);

    debugPrint('✅ OneSignal initialized');

    // 🔥 OBSERVER (MOST IMPORTANT)
    OneSignal.User.pushSubscription.addObserver((state) {
      final id = state.current.id;
      debugPrint('🔄 Player ID: $id');

      if (id != null && id.isNotEmpty) {
        _savePlayerId(id);
      }
    });

    // 🔥 Try immediately
    final existingId = OneSignal.User.pushSubscription.id;
    if (existingId != null && existingId.isNotEmpty) {
      _savePlayerId(existingId);
    }
  }

  // ── SAVE PLAYER ID ─────────────────────────────
  static Future<void> _savePlayerId(String playerId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({
      'playerId': playerId,
    }, SetOptions(merge: true));

    debugPrint("✅ Player ID saved: $playerId");
  }

  // ── CALL AFTER LOGIN ───────────────────────────
  static Future<void> savePlayerIdAfterLogin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    for (int i = 1; i <= 6; i++) {
      await Future.delayed(const Duration(seconds: 2));

      final id = OneSignal.User.pushSubscription.id;
      debugPrint("🔄 Attempt $i → $id");

      if (id != null && id.isNotEmpty) {
        await _savePlayerId(id);
        return;
      }
    }

    debugPrint("❌ Failed to get Player ID");
  }

  // ── SEND NOTIFICATION TO OWNER ─────────────────
  static Future<void> sendToOwner({
    required String playerId,
    required String customerName,
    required String timeSlot,
  }) async {
    final response = await http.post(
      Uri.parse("https://onesignal.com/api/v1/notifications"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Basic $restApiKey",
      },
      body: jsonEncode({
        "app_id": appId,
        "include_player_ids": [playerId],
        "headings": {"en": "🍽️ New Booking"},
        "contents": {
          "en": "$customerName booked at $timeSlot"
        },
      }),
    );

    debugPrint("📤 Notification response: ${response.body}");
  }
}