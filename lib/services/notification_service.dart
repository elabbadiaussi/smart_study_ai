import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:flutter_timezone/flutter_timezone.dart';

/// Service de notifications LOCALES (pas de serveur).
///
/// Sert à programmer un rappel à la date d'échéance d'une tâche.
/// Fonctionne hors-ligne, sur Android et iOS.
///
/// ⚠️ Ne fonctionne PAS sur le web → teste sur émulateur Android.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// À appeler UNE fois au démarrage (dans main.dart).
  static Future<void> init() async {
    if (_initialized) return;

    // 1️⃣ Initialiser les fuseaux horaires (nécessaire pour programmer une date)
    tzdata.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      // Si on n'arrive pas à détecter le fuseau, on garde UTC par défaut
    }

    // 2️⃣ Réglages d'init Android + iOS
    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings =
        InitializationSettings(android: androidInit, iOS: iosInit);

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  /// Demande la permission d'envoyer des notifications (Android 13+ et iOS).
  /// À appeler au démarrage, après init().
  static Future<void> requestPermissions() async {
    // Android 13+
    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();

    // iOS
    final iosImpl =
        _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);
  }

  // Détails de la notification (canal Android + iOS)
  static NotificationDetails _details() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'tasks_channel', // id du canal
        'Rappels de tâches', // nom visible dans les réglages
        channelDescription: 'Rappels pour les tâches à échéance',
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
  }

  // Génère un id de notification stable à partir de l'id (String) de la tâche
  static int _notifId(String taskId) => taskId.hashCode & 0x7fffffff;

  /// Programme un rappel à la date d'échéance d'une tâche.
  ///
  /// [important] = true (priorité haute) → ajoute aussi un rappel
  /// 1 heure avant l'échéance.
  static Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime dueDate,
    bool important = false,
  }) async {
    await init();

    final scheduled = tz.TZDateTime.from(dueDate, tz.local);

    // On ne programme jamais dans le passé
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;

    // 🔔 Rappel principal : au moment de l'échéance
    await _plugin.zonedSchedule(
      _notifId(taskId),
      important ? '🔴 Tâche importante !' : '📌 Tâche à faire',
      title,
      scheduled,
      _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    // 🔔 Bonus : si la tâche est importante, rappel 1h avant
    if (important) {
      final oneHourBefore =
          scheduled.subtract(const Duration(hours: 1));
      if (oneHourBefore.isAfter(tz.TZDateTime.now(tz.local))) {
        await _plugin.zonedSchedule(
          _notifId('${taskId}_before'),
          '⏰ Bientôt l\'échéance',
          'Dans 1h : $title',
          oneHourBefore,
          _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }

    debugPrint('🔔 Rappel programmé pour "$title" le $scheduled');
  }

  /// Affiche une notification immédiatement (pour tester).
  static Future<void> showNow({
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      _details(),
    );
  }

  /// Annule le(s) rappel(s) d'une tâche (quand on la supprime ou la termine).
  static Future<void> cancelTaskReminder(String taskId) async {
    await _plugin.cancel(_notifId(taskId));
    await _plugin.cancel(_notifId('${taskId}_before'));
  }

  /// Annule TOUS les rappels.
  static Future<void> cancelAll() => _plugin.cancelAll();
}