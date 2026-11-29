import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The device side of the one kind of notification the app still sends.
///
/// **Since 2026-11-29 only a chat message reaches the phone's tray.** It is
/// pushed by the server (`onChatMessageCreated`) and drawn by the system
/// itself; nothing is scheduled or shown from here any more — no idea or friend
/// reminders, no "come back" invitation, no mazel-tov or support alerts. All
/// of that lives where it belongs inside the app: the ideas tab's dot and the
/// promoted ideas at the head of הרעיונות שלי, and "מה חדש אצלי" on בית.
///
/// What is left here: the Android channel the server's pushes land in, asking
/// for permission, routing a tapped push, and — once per device — clearing
/// whatever older versions of the app had scheduled, so a reminder set months
/// ago does not keep arriving.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  /// The channel the server's chat pushes are drawn in on Android. Its id is
  /// the one `onChatMessageCreated` names, kept from when it carried the
  /// personal card's notices too — renaming it would leave every installed
  /// phone with a channel the server no longer uses.
  static const String personalCardChannelId = 'personal_card';

  static const String _routePayloadPrefix = 'route:';

  /// What a tapped notification does: open [route]. [launch] is true when the
  /// tap is what started the app — Back from there should lead home, not out.
  static void Function(String route, bool launch)? onOpenRoute;

  /// A chat push that arrived while the app is open: a short banner inside the
  /// app rather than a system notification. Set by the app.
  static void Function(String title, String body, String? route)?
  onForegroundNotice;

  /// Hands a route from a tapped notification to the app.
  static void openRoute(String route, {bool launch = false}) {
    if (route.startsWith('/')) {
      onOpenRoute?.call(route, launch);
    }
  }

  /// Brings the plugin up. **Asks for nothing** — see [requestPermissions]:
  /// an iOS permission alert raised before the first frame is a launch the
  /// watchdog ends.
  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@drawable/ic_notification');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );
    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) =>
            _handleTap(response.payload),
      );
      _isInitialized = true;
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              personalCardChannelId,
              'הודעות בצ׳אט',
              description: 'הודעות חדשות משדכנים ומחברים',
              importance: Importance.high,
            ),
          );
      // Everything an older version scheduled (idea and friend reminders, the
      // weekly invitation, birthdays) is cleared once a launch: nothing here
      // schedules any more, so whatever is still pending is left over.
      final List<PendingNotificationRequest> pending = await _plugin
          .pendingNotificationRequests();
      for (final PendingNotificationRequest request in pending) {
        await _plugin.cancel(request.id);
      }
      await _handleLaunchTap();
    } catch (error, stackTrace) {
      _isInitialized = false;
      debugPrint('NotificationService.initialize failed: $error\n$stackTrace');
    }
  }

  /// Asks for permission to post notifications. Called once the app is on
  /// screen, never during startup. Never throws.
  static Future<void> requestPermissions() async {
    if (!_isInitialized) {
      return;
    }
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (error) {
      debugPrint('NotificationService.requestPermissions: $error');
    }
  }

  /// A local notification tapped from an older version's tray still leads
  /// somewhere sensible: its route when it carried one, else nowhere.
  static Future<void> _handleLaunchTap() async {
    try {
      final NotificationAppLaunchDetails? details = await _plugin
          .getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp ?? false) {
        _handleTap(details?.notificationResponse?.payload, launch: true);
      }
    } catch (_) {
      // Nothing to open. Never worth an error on startup.
    }
  }

  static void _handleTap(String? payload, {bool launch = false}) {
    if (payload == null) {
      return;
    }
    if (payload.startsWith(_routePayloadPrefix)) {
      openRoute(payload.substring(_routePayloadPrefix.length), launch: launch);
      return;
    }
    const String matchPrefix = 'match:';
    if (payload.startsWith(matchPrefix)) {
      final String id = payload.substring(matchPrefix.length);
      if (id.isNotEmpty) openRoute('/matches/$id', launch: launch);
    }
  }

  /// Clears the tray and anything pending — on sign-out, so the next person
  /// on the phone does not see the last one's chat lines.
  static Future<void> cancelAll() async {
    if (!_isInitialized) {
      return;
    }
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('NotificationService.cancelAll failed: $error');
    }
  }
}
