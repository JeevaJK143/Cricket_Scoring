class Team {
  final int? id;
  final String name;
  final int? tournamentId;
  final String? logoPath; // file path to logo image
  final String? primaryColor; // HEX string, e.g., '#FF5733'
  final String? secondaryColor;
  // Sync metadata
  final String? createdAt;
  final String? updatedAt;
  final int isDeleted;
  final String syncStatus;
  final String? futureSyncId;

  const Team({
    this.id,
    required this.name,
    this.tournamentId,
    this.logoPath,
    this.primaryColor,
    this.secondaryColor,
    this.createdAt,
    this.updatedAt,
    this.isDeleted = 0,
    this.syncStatus = 'pending',
    this.futureSyncId,
  });

  factory Team.fromMap(Map<String, dynamic> map) {
    return Team(
      id: map['id'] as int?,
      name: map['name'] as String,
      tournamentId: map['tournament_id'] as int?,
      logoPath: map['logo'] as String?,
      primaryColor: map['primary_color'] as String?,
      secondaryColor: map['secondary_color'] as String?,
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
      'name': name,
      if (tournamentId != null) 'tournament_id': tournamentId,
      if (logoPath != null) 'logo': logoPath,
      if (primaryColor != null) 'primary_color': primaryColor,
      if (secondaryColor != null) 'secondary_color': secondaryColor,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      'is_deleted': isDeleted,
      'sync_status': syncStatus,
      if (futureSyncId != null) 'future_sync_id': futureSyncId,
    };
  }
}
