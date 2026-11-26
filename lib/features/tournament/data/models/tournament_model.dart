class Tournament {
  final int? id;
  final String name;
  final String? logo;
  final String? season;
  final String? organizer;
  final String? location;
  final String? description;
  final String matchType; // "Overs", "Test"
  final int overs;
  final int playersPerSide;
  final int wideRun;
  final int noBallRun;
  final bool lastManStands;
  final bool superOver;
  final String ballType; // "Tennis", "Leather", "Other"
  final String pitchType; // "Turf", "Matting", "Cement", "Custom"
  final String? startDate;
  final String? endDate;
  final String status; // "Upcoming", "Active", "Completed", "Archived"
  final int teamsCount;
  final int matchesCount;
  final String? createdAt;
  final String? updatedAt;
  final bool isDeleted;
  final String syncStatus; // "pending", "synced"
  final String? futureSyncId;

  const Tournament({
    this.id,
    required this.name,
    this.logo,
    this.season,
    this.organizer,
    this.location,
    this.description,
    this.matchType = 'Overs',
    this.overs = 20,
    this.playersPerSide = 11,
    this.wideRun = 1,
    this.noBallRun = 1,
    this.lastManStands = false,
    this.superOver = true,
    this.ballType = 'Tennis',
    this.pitchType = 'Turf',
    this.startDate,
    this.endDate,
    this.status = 'Active',
    this.teamsCount = 0,
    this.matchesCount = 0,
    this.createdAt,
    this.updatedAt,
    this.isDeleted = false,
    this.syncStatus = 'pending',
    this.futureSyncId,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'logo': logo,
      'season': season,
      'organizer': organizer,
      'location': location,
      'description': description,
      'match_type': matchType,
      'overs': overs,
      'players_per_side': playersPerSide,
      'wide_run': wideRun,
      'no_ball_run': noBallRun,
      'last_man_stands': lastManStands ? 1 : 0,
      'super_over': superOver ? 1 : 0,
      'ball_type': ballType,
      'pitch_type': pitchType,
      'start_date': startDate,
      'end_date': endDate,
      'status': status,
      'teams_count': teamsCount,
      'matches_count': matchesCount,
      'created_at': createdAt ?? DateTime.now().toIso8601String(),
      'updated_at': updatedAt ?? DateTime.now().toIso8601String(),
      'is_deleted': isDeleted ? 1 : 0,
      'sync_status': syncStatus,
      'future_sync_id': futureSyncId,
    };
  }

  factory Tournament.fromMap(Map<String, dynamic> map) {
    return Tournament(
      id: map['id'] as int?,
      name: map['name'] as String? ?? 'Untitled Tournament',
      logo: map['logo'] as String?,
      season: map['season'] as String?,
      organizer: map['organizer'] as String?,
      location: map['location'] as String?,
      description: map['description'] as String?,
      matchType: map['match_type'] as String? ?? 'Overs',
      overs: map['overs'] as int? ?? 20,
      playersPerSide: map['players_per_side'] as int? ?? 11,
      wideRun: map['wide_run'] as int? ?? 1,
      noBallRun: map['no_ball_run'] as int? ?? 1,
      lastManStands: (map['last_man_stands'] as int? ?? 0) == 1,
      superOver: (map['super_over'] as int? ?? 1) == 1,
      ballType: map['ball_type'] as String? ?? 'Tennis',
      pitchType: map['pitch_type'] as String? ?? 'Turf',
      startDate: map['start_date'] as String?,
      endDate: map['end_date'] as String?,
      status: map['status'] as String? ?? 'Active',
      teamsCount: map['teams_count'] as int? ?? 0,
      matchesCount: map['matches_count'] as int? ?? 0,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      syncStatus: map['sync_status'] as String? ?? 'pending',
      futureSyncId: map['future_sync_id'] as String?,
    );
  }

  Tournament copyWith({
    int? id,
    String? name,
    String? logo,
    String? season,
    String? organizer,
    String? location,
    String? description,
    String? matchType,
    int? overs,
    int? playersPerSide,
    int? wideRun,
    int? noBallRun,
    bool? lastManStands,
    bool? superOver,
    String? ballType,
    String? pitchType,
    String? startDate,
    String? endDate,
    String? status,
    int? teamsCount,
    int? matchesCount,
    String? createdAt,
    String? updatedAt,
    bool? isDeleted,
    String? syncStatus,
    String? futureSyncId,
  }) {
    return Tournament(
      id: id ?? this.id,
      name: name ?? this.name,
      logo: logo ?? this.logo,
      season: season ?? this.season,
      organizer: organizer ?? this.organizer,
      location: location ?? this.location,
      description: description ?? this.description,
      matchType: matchType ?? this.matchType,
      overs: overs ?? this.overs,
      playersPerSide: playersPerSide ?? this.playersPerSide,
      wideRun: wideRun ?? this.wideRun,
      noBallRun: noBallRun ?? this.noBallRun,
      lastManStands: lastManStands ?? this.lastManStands,
      superOver: superOver ?? this.superOver,
      ballType: ballType ?? this.ballType,
      pitchType: pitchType ?? this.pitchType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      teamsCount: teamsCount ?? this.teamsCount,
      matchesCount: matchesCount ?? this.matchesCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      syncStatus: syncStatus ?? this.syncStatus,
      futureSyncId: futureSyncId ?? this.futureSyncId,
    );
  }
}
