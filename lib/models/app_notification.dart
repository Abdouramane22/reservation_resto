import '../core/utils/date_keys.dart';

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime createdAt;
  final bool read;
  final String? destinationType;
  final String? destinationId;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    required this.read,
    this.destinationType,
    this.destinationId,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) =>
      AppNotification(
        id: id,
        title: map['title'] as String? ?? '',
        body: map['body'] as String? ?? '',
        category: map['category'] as String? ?? 'info',
        createdAt:
            readDate(map['createdAt']) ??
            DateTime.fromMillisecondsSinceEpoch(0),
        read: map['lu'] as bool? ?? false,
        destinationType: map['destinationType'] as String?,
        destinationId: map['destinationId'] as String?,
      );
}
