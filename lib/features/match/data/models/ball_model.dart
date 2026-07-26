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
  final int? outBatsmanId;
  final int? newBatsmanId;
  final bool? newBatsmanIsStriker;
  final String? fielderName;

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
    this.outBatsmanId,
    this.newBatsmanId,
    this.newBatsmanIsStriker,
    this.fielderName,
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
      'out_batsman_id': outBatsmanId,
      'new_batsman_id': newBatsmanId,
      'new_batsman_is_striker': newBatsmanIsStriker == null ? null : (newBatsmanIsStriker! ? 1 : 0),
      'fielder_name': fielderName,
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
      outBatsmanId: map['out_batsman_id'],
      newBatsmanId: map['new_batsman_id'],
      newBatsmanIsStriker: map['new_batsman_is_striker'] == null ? null : map['new_batsman_is_striker'] == 1,
      fielderName: map['fielder_name'] as String?,
    );
  }
}
