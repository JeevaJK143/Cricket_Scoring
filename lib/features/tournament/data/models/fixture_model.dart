class Fixture {
  final int? id;
  final int tournamentId;
  final int? matchNumber;
  final String? round; // e.g. "Round 1", "Semi Final", "Final"
  final String stage; // "League", "RoundRobin", "Knockout", "LeagueKnockout", "Custom"
  final String? venue;
  final String? fixtureDate;
  final String? fixtureTime;
  final int? teamAId;
  final int? teamBId;
  final String? teamAPlaceholder; // e.g. "Winner of Match 3" when team not yet decided
  final String? teamBPlaceholder;
  final String status; // "Upcoming", "Live", "Completed", "Cancelled"
  final int? matchId;
  final String? createdAt;
  final String? updatedAt;
  final bool isDeleted;
  final String syncStatus;
  final String? futureSyncId;

  const Fixture({
    this.id,
    required this.tournamentId,
    this.matchNumber,
    this.round,
    this.stage = 'Custom',
    this.venue,
    this.fixtureDate,
    this.fixtureTime,
    this.teamAId,
    this.teamBId,
    this.teamAPlaceholder,
    this.teamBPlaceholder,
    this.status = 'Upcoming',
    this.matchId,
    this.createdAt,
    this.updatedAt,
    this.isDeleted = false,
    this.syncStatus = 'pending',
    this.futureSyncId,
  });

  bool get teamsResolved => teamAId != null && teamBId != null;

  Fixture copyWith({
    int? id,
    int? matchNumber,
    String? round,
    String? stage,
    String? venue,
    String? fixtureDate,
    String? fixtureTime,
    int? teamAId,
    int? teamBId,
    String? teamAPlaceholder,
    String? teamBPlaceholder,
    String? status,
    int? matchId,
  }) {
    return Fixture(
      id: id ?? this.id,
      tournamentId: tournamentId,
      matchNumber: matchNumber ?? this.matchNumber,
      round: round ?? this.round,
      stage: stage ?? this.stage,
      venue: venue ?? this.venue,
      fixtureDate: fixtureDate ?? this.fixtureDate,
      fixtureTime: fixtureTime ?? this.fixtureTime,
      teamAId: teamAId ?? this.teamAId,
      teamBId: teamBId ?? this.teamBId,
      teamAPlaceholder: teamAPlaceholder ?? this.teamAPlaceholder,
      teamBPlaceholder: teamBPlaceholder ?? this.teamBPlaceholder,
      status: status ?? this.status,
      matchId: matchId ?? this.matchId,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isDeleted: isDeleted,
      syncStatus: syncStatus,
      futureSyncId: futureSyncId,
    );
  }

  factory Fixture.fromMap(Map<String, dynamic> map) {
    return Fixture(
      id: map['id'] as int?,
      tournamentId: map['tournament_id'] as int,
      matchNumber: map['match_number'] as int?,
      round: map['round'] as String?,
      stage: map['stage'] as String? ?? 'Custom',
      venue: map['venue'] as String?,
      fixtureDate: map['fixture_date'] as String?,
      fixtureTime: map['fixture_time'] as String?,
      teamAId: map['team_a_id'] as int?,
      teamBId: map['team_b_id'] as int?,
      teamAPlaceholder: map['team_a_placeholder'] as String?,
      teamBPlaceholder: map['team_b_placeholder'] as String?,
      status: map['status'] as String? ?? 'Upcoming',
      matchId: map['match_id'] as int?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      syncStatus: map['sync_status'] as String? ?? 'pending',
      futureSyncId: map['future_sync_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'tournament_id': tournamentId,
      if (matchNumber != null) 'match_number': matchNumber,
      if (round != null) 'round': round,
      'stage': stage,
      if (venue != null) 'venue': venue,
      if (fixtureDate != null) 'fixture_date': fixtureDate,
      if (fixtureTime != null) 'fixture_time': fixtureTime,
      if (teamAId != null) 'team_a_id': teamAId,
      if (teamBId != null) 'team_b_id': teamBId,
      if (teamAPlaceholder != null) 'team_a_placeholder': teamAPlaceholder,
      if (teamBPlaceholder != null) 'team_b_placeholder': teamBPlaceholder,
      'status': status,
      if (matchId != null) 'match_id': matchId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
      'sync_status': syncStatus,
      if (futureSyncId != null) 'future_sync_id': futureSyncId,
    };
  }
}
