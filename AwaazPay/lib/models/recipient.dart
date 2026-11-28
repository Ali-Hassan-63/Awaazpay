class Recipient {
  final String id, name, phone;
  final DateTime lastUsed;
  const Recipient({required this.id, required this.name, required this.phone, required this.lastUsed});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'lastUsed': lastUsed.millisecondsSinceEpoch,
      };

  factory Recipient.fromMap(Map<String, dynamic> m) => Recipient(
        id: (m['id'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        lastUsed: DateTime.fromMillisecondsSinceEpoch((m['lastUsed'] as num?)?.toInt() ?? 0),
      );
}
