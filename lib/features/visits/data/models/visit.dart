/// A captured field visit and its local synchronization metadata.
class Visit {
  /// Creates a visit from persisted values.
  const Visit({
    required this.id,
    required this.shop,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.photo,
    this.synced = false,
    this.attempts = 0,
    this.error,
  });
  final String id, shop, outcome, note;
  final DateTime createdAt;
  final String? photo, error;
  final bool synced;
  final int attempts;

  /// Converts a visit into a SQLite row.
  Map<String, Object?> toMap() => {
    'id': id,
    'shop_name': shop,
    'outcome': outcome,
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
    'photo_path': photo,
    'is_synced': synced ? 1 : 0,
    'attempt_count': attempts,
    'last_error': error,
  };

  /// Creates a visit from a SQLite row.
  factory Visit.fromMap(Map<String, Object?> map) => Visit(
    id: map['id']! as String,
    shop: map['shop_name']! as String,
    outcome: map['outcome']! as String,
    note: map['note'] as String? ?? '',
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
    photo: map['photo_path'] as String?,
    synced: (map['is_synced']! as int) == 1,
    attempts: map['attempt_count']! as int,
    error: map['last_error'] as String?,
  );
}
