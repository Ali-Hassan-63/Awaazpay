class AppUser {
  final String uid, name, email, phone, language;
  final DateTime createdAt;
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.language = 'en',
    required this.createdAt,
  });

  AppUser copyWith({String? name, String? phone, String? language}) => AppUser(
        uid: uid,
        name: name ?? this.name,
        email: email,
        phone: phone ?? this.phone,
        language: language ?? this.language,
        createdAt: createdAt,
      );

  String get firstName => name.trim().isEmpty ? '' : name.trim().split(' ').first;

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'email': email,
        'phone': phone,
        'language': language,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        uid: (m['uid'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        phone: (m['phone'] ?? '') as String,
        language: (m['language'] ?? 'en') as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch((m['createdAt'] as num?)?.toInt() ?? 0),
      );
}
