class Ball {
  final int? id;
  final int matchId;
  final int overNumber;
  final int ballNumber;

  final int runs;
  final bool isWicket;
  final bool isWide;
  final bool isNoBall;
  final bool isBye;
  final bool isLegBye;

  final String? wicketType;
  final int? batsmanId;
  final int? bowlerId;

  Ball({
    this.id,
    required this.matchId,
    required this.overNumber,
    required this.ballNumber,
    this.runs = 0,
    this.isWicket = false,
    this.isWide = false,
    this.isNoBall = false,
    this.isBye = false,
    this.isLegBye = false,
    this.wicketType,
    this.batsmanId,
    this.bowlerId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'match_id': matchId,
      'over_number': overNumber,
      'ball_number': ballNumber,
      'runs': runs,
      'is_wicket': isWicket ? 1 : 0,
      'is_wide': isWide ? 1 : 0,
      'is_no_ball': isNoBall ? 1 : 0,
      'is_bye': isBye ? 1 : 0,
      'is_leg_bye': isLegBye ? 1 : 0,
      'wicket_type': wicketType,
      'batsman_id': batsmanId,
      'bowler_id': bowlerId,
    };
  }

  factory Ball.fromMap(Map<String, dynamic> map) {
    return Ball(
      id: map['id'],
      matchId: map['match_id'],
      overNumber: map['over_number'],
      ballNumber: map['ball_number'],
      runs: map['runs'],
      isWicket: map['is_wicket'] == 1,
      isWide: map['is_wide'] == 1,
      isNoBall: map['is_no_ball'] == 1,
      isBye: map['is_bye'] == 1,
      isLegBye: map['is_leg_bye'] == 1,
      wicketType: map['wicket_type'],
      batsmanId: map['batsman_id'],
      bowlerId: map['bowler_id'],
    );
  }
}
