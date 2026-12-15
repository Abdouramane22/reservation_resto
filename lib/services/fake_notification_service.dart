import '../models/app_notification.dart';
import 'notification_service.dart';

/// Aucun faux événement n'est injecté en mode démo.
class FakeNotificationService implements NotificationService {
  @override
  Stream<List<AppNotification>> notifications({int limite = 50}) =>
      Stream.value(const <AppNotification>[]);

  @override
  Future<void> marquerLue(String notificationId) async {}

  @override
  Future<void> toutMarquerLu() async {}
}
