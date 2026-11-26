class Player {
  final int? id;
  final int teamId;
  final String name;
  final int? jerseyNumber;
  final String? role;
  final String? photoPath;
  // Sync metadata
  final String? createdAt;
  final String? updatedAt;
  final int isDeleted;
  final String syncStatus;
  final String? futureSyncId;

  const Player({
    this.id,
    required this.teamId,
    required this.name,
    this.jerseyNumber,
    this.role,
    this.photoPath,
    this.createdAt,
    this.updatedAt,
    this.isDeleted = 0,
    this.syncStatus = 'pending',
    this.futureSyncId,
  });

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      id: map['id'] as int?,
      teamId: map['team_id'] as int,
      name: map['name'] as String,
      jerseyNumber: map['jersey_number'] as int?,
      role: map['role'] as String?,
      photoPath: map['photo_path'] as String?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      isDeleted: map['is_deleted'] as int? ?? 0,
      syncStatus: map['sync_status'] as String? ?? 'pending',
      futureSyncId: map['future_sync_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'team_id': teamId,
      'name': name,
      if (jerseyNumber != null) 'jersey_number': jerseyNumber,
      if (role != null) 'role': role,
      if (photoPath != null) 'photo_path': photoPath,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      'is_deleted': isDeleted,
      'sync_status': syncStatus,
      if (futureSyncId != null) 'future_sync_id': futureSyncId,
    };
  }
}
