import '../models/app_notification.dart';

abstract class NotificationService {
  Stream<List<AppNotification>> notifications({int limite = 50});
  Future<void> marquerLue(String notificationId);
  Future<void> toutMarquerLu();
}
