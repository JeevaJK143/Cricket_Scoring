class Player {
  final int? id;
  final String name;
  final int? teamId;

  const Player({
    this.id,
    required this.name,
    this.teamId,
  });

  factory Player.fromMap(Map<String, dynamic> map) {
    return Player(
      id: map['id'],
      name: map['name'],
      teamId: map['team_id'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      if (teamId != null) 'team_id': teamId,
    };
  }
}
