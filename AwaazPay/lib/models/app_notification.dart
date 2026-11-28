class AppNotification {
  final String id, title, body;
  final DateTime time;
  const AppNotification({required this.id, required this.title, required this.body, required this.time});

  Map<String, dynamic> toMap(String userId) => {
        'userId': userId,
        'title': title,
        'body': body,
        'createdAt': time.millisecondsSinceEpoch,
      };

  factory AppNotification.fromMap(String id, Map<String, dynamic> m) => AppNotification(
        id: id,
        title: (m['title'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        time: DateTime.fromMillisecondsSinceEpoch((m['createdAt'] as num?)?.toInt() ?? 0),
      );
}
