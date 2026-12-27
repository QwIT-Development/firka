import 'package:firka/app/app_state.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Thin wrapper around flutter_local_notifications for showing the
/// notifications posted by [NotificationDiffService] after a background FCM
/// wakeup. Usable from both the main isolate and the headless background
/// isolate (each needs its own [init] call — plugin state isn't shared
/// across isolates).
class LocalNotificationService {
  static const _channelId = 'firka_updates';
  static const _channelName = 'Firka frissítések';
  static const _channelDescription =
      'Új jegyek, házi feladatok, hiányzások és üzenetek értesítései.';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static final List<({int id, String title, String body})> postedNotifications =
      [];

  static Future<void> init() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('ic_notification');
    // shows the permission prompt on the first launch; badges are never used
    const iosInit = DarwinInitializationSettings(requestBadgePermission: false);
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (r) => _open(r.payload),
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.defaultImportance,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    _initialized = true;
  }

  /// iOS only shows the prompt the first time, later calls return the answer.
  /// Android asks in FcmService.
  static Future<bool> _requestIosPermission() async {
    final granted = await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
    return granted ?? true;
  }

  /// Only in-app routes; a plugin must not open arbitrary urls
  static void _open(String? link) {
    if (link == null || !link.startsWith('/')) return;
    appRouter?.go(link);
  }

  /// Opens the deep link of the notification that launched the app
  static Future<void> openLaunchLink() async {
    await init();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _open(launch!.notificationResponse?.payload);
    }
  }

  /// Plugin notification ids are strings; Android needs an int that stays the
  /// same across runs, which String.hashCode does not promise
  static int _pluginNotificationId(String plugin, String id) {
    var hash = 0x811c9dc5;
    for (final unit in '$plugin/$id'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  /// Each plugin channel is its own Android channel, so the user can mute it
  /// in the system settings
  static Future<void> showForPlugin({
    required String plugin,
    required String pluginName,
    required String channel,
    required String id,
    required String title,
    required String body,
    String? deepLink,
  }) async {
    await init();
    if (!await _requestIosPermission()) return;
    await _plugin.show(
      _pluginNotificationId(plugin, id),
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'plugin:$plugin:$channel',
          '$pluginName: $channel',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      payload: deepLink,
    );
  }

  static Future<void> cancelForPlugin(String plugin, String id) async {
    await init();
    await _plugin.cancel(_pluginNotificationId(plugin, id));
  }

  /// Returns active notifications currently shown in the system status bar (Android 6.0+).
  static Future<List<ActiveNotification>> getActiveNotifications() async {
    await init();
    return await _plugin.getActiveNotifications();
  }

  /// Shows a single notification. [id] should be stable per logical
  /// notification (e.g. derived from account key + category) so a repeat
  /// wakeup that finds the same new items updates rather than duplicates it.
  static Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    postedNotifications.add((id: id, title: title, body: body));

    await init();
    if (!await _requestIosPermission()) return;
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }
}
