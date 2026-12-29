import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:web/web.dart' as web;
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  static StreamSubscription<QuerySnapshot>? _notifSub;
  static Timer? _wednesdayTimer;
  static String? _lastWednesdayPopupDate;
  static bool _initialSnapshotSkipped = false;

  static const String _facilitatorUid = 'xVV6gZtBx5ZsWUn9bJ1n';

  static Future<void> init() async {
    if (kIsWeb) {
      // Request browser popup permission on Web (Edge/Chrome)
      try {
        web.Notification.requestPermission();
      } catch (_) {}
      return;
    }

    const androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );
    await _plugin.initialize(settings);
  }

  /// Starts real-time cross-device popups for every app update + Wednesday class reminder
  static void startCrossDevicePopups(GlobalKey<NavigatorState> navigatorKey) {
    _notifSub?.cancel();
    _wednesdayTimer?.cancel();
    _initialSnapshotSkipped = false;

    final uid = FirebaseAuth.instance.currentUser?.uid ?? _facilitatorUid;

    // 1. Listen to real-time updates under users/{uid}/notifications across ALL devices
    _notifSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .listen((snapshot) {
      if (!_initialSnapshotSkipped) {
        _initialSnapshotSkipped = true;
        return;
      }

      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data() ?? {};
          final title = (data['title'] ?? 'QRJ App Update').toString();
          final message =
          (data['message'] ?? 'New data synced across your devices.')
              .toString();

          _showPopupOnDevice(
            navigatorKey: navigatorKey,
            title: title,
            body: message,
            isWednesdayAlert: false,
          );
        }
      }
    });

    // 2. Check immediately on login/startup if today is Wednesday
    _checkAndTriggerWednesdayPopup(navigatorKey);

    // 3. Keep checking every 15 minutes while app is open on any device
    _wednesdayTimer = Timer.periodic(
      const Duration(minutes: 15),
          (_) => _checkAndTriggerWednesdayPopup(navigatorKey),
    );
  }

  static void _checkAndTriggerWednesdayPopup(
      GlobalKey<NavigatorState> navigatorKey,
      ) {
    final now = DateTime.now();
    if (now.weekday != DateTime.wednesday) return;

    final todayKey = DateFormat('yyyy-MM-dd').format(now);
    if (_lastWednesdayPopupDate == todayKey) return;
    _lastWednesdayPopupDate = todayKey;

    final roomsText = AppConstants.defaultRooms.join(' & ');
    final body =
        'Today is Wednesday! Quran Reflection Journey class is scheduled in Rooms $roomsText (${AppConstants.defaultDuration}).';

    _showPopupOnDevice(
      navigatorKey: navigatorKey,
      title: 'Wednesday Class Reminder',
      body: body,
      isWednesdayAlert: true,
    );
  }

  static void _showPopupOnDevice({
    required GlobalKey<NavigatorState> navigatorKey,
    required String title,
    required String body,
    required bool isWednesdayAlert,
  }) {
    // A. Trigger OS / Browser native notification popup
    if (kIsWeb) {
      try {
        if (web.Notification.permission == 'granted') {
          web.Notification(
            title,
            web.NotificationOptions(body: body),
          );
        } else {
          web.Notification.requestPermission();
        }
      } catch (_) {}
    } else {
      const androidDetails = AndroidNotificationDetails(
        'qrj_live_updates',
        'QRJ Live Updates & Class Reminders',
        importance: Importance.max,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);
      _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        details,
      );
    }

    // B. Trigger visible In-App Popup Dialog / Banner on every active device
    final context = navigatorKey.currentContext;
    if (context == null) return;

    if (isWednesdayAlert) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.cardWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.bronzeGold, width: 1.5),
          ),
          title: Row(
            children: [
              const Icon(Icons.notifications_active,
                  color: AppColors.bronzeGold),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.richBrown,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            body,
            style: const TextStyle(fontSize: 14, height: 1.45),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Acknowledge'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.richBrown,
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              const Icon(Icons.sync, color: AppColors.bronzeGold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$title: $body',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  static void stop() {
    _notifSub?.cancel();
    _wednesdayTimer?.cancel();
  }
}