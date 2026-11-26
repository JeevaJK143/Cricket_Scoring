class BallEvent {
  final int? id;
  final int matchId;
  final int over;
  final int ballInOver;
  final int runs;
  final bool isWicket;
  final String? createdAt;
  final String? updatedAt;
  final int isDeleted;
  final String? syncStatus;
  final String? futureSyncId;

  BallEvent({
    this.id,
    required this.matchId,
    required this.over,
    required this.ballInOver,
    required this.runs,
    required this.isWicket,
    this.createdAt,
    this.updatedAt,
    this.isDeleted = 0,
    this.syncStatus,
    this.futureSyncId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'match_id': matchId,
      'over': over,
      'ball_in_over': ballInOver,
      'runs': runs,
      'is_wicket': isWicket ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'is_deleted': isDeleted,
      'sync_status': syncStatus,
      'future_sync_id': futureSyncId,
    };
  }

  factory BallEvent.fromMap(Map<String, dynamic> map) {
    return BallEvent(
      id: map['id'] as int?,
      matchId: map['match_id'] as int,
      over: map['over'] as int,
      ballInOver: map['ball_in_over'] as int,
      runs: map['runs'] as int,
      isWicket: (map['is_wicket'] as int) == 1,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      isDeleted: map['is_deleted'] as int? ?? 0,
      syncStatus: map['sync_status'] as String?,
      futureSyncId: map['future_sync_id'] as String?,
    );
  }
}
