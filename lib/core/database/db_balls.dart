import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/match/data/models/ball_model.dart';

class DBBalls {

  static final DBBalls instance = DBBalls._init();
  static Database? _database;

  static const String tableName = "balls";

  DBBalls._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB("cricket.db");
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
      CREATE TABLE players(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        team_id INTEGER NOT NULL
      )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
      CREATE TABLE matches(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        host_team TEXT NOT NULL,
        visitor_team TEXT NOT NULL,
        match_type TEXT,
        overs INTEGER,
        players_per_side INTEGER,
        wide_run INTEGER,
        no_ball_run INTEGER,
        last_man_stands INTEGER,
        toss_winner TEXT,
        elected_to TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE matches ADD COLUMN inn1_striker_id INTEGER');
      await db.execute('ALTER TABLE matches ADD COLUMN inn1_non_striker_id INTEGER');
      await db.execute('ALTER TABLE matches ADD COLUMN inn1_bowler_id INTEGER');
      await db.execute('ALTER TABLE matches ADD COLUMN inn2_striker_id INTEGER');
      await db.execute('ALTER TABLE matches ADD COLUMN inn2_non_striker_id INTEGER');
      await db.execute('ALTER TABLE matches ADD COLUMN inn2_bowler_id INTEGER');
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE $tableName(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      match_id INTEGER NOT NULL,
      over_number INTEGER NOT NULL,
      ball_number INTEGER NOT NULL,
      runs INTEGER DEFAULT 0,
      is_wicket INTEGER DEFAULT 0,
      is_wide INTEGER DEFAULT 0,
      is_no_ball INTEGER DEFAULT 0,
      is_bye INTEGER DEFAULT 0,
      is_leg_bye INTEGER DEFAULT 0,
      wicket_type TEXT,
      batsman_id INTEGER,
      bowler_id INTEGER
    )
    ''');

    await db.execute('''
    CREATE TABLE players(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      team_id INTEGER NOT NULL
    )
    ''');

    await db.execute('''
    CREATE TABLE matches(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      host_team TEXT NOT NULL,
      visitor_team TEXT NOT NULL,
      match_type TEXT,
      overs INTEGER,
      players_per_side INTEGER,
      wide_run INTEGER,
      no_ball_run INTEGER,
      last_man_stands INTEGER,
      toss_winner TEXT,
      elected_to TEXT,
      inn1_striker_id INTEGER,
      inn1_non_striker_id INTEGER,
      inn1_bowler_id INTEGER,
      inn2_striker_id INTEGER,
      inn2_non_striker_id INTEGER,
      inn2_bowler_id INTEGER,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    ''');
  }

  /// INSERT BALL
  Future<int> insertBall(Ball ball) async {

    final db = await instance.database;

    return await db.insert(
      tableName,
      ball.toMap(),
    );
  }

  /// GET BALLS BY MATCH
  Future<List<Ball>> getBallsByMatch(int matchId) async {

    final db = await instance.database;

    final result = await db.query(
      tableName,
      where: "match_id = ?",
      whereArgs: [matchId],
      orderBy: "over_number ASC, ball_number ASC",
    );

    return result.map((e) => Ball.fromMap(e)).toList();
  }

  /// GET BALLS BY OVER
  Future<List<Ball>> getBallsByOver(int matchId, int overNumber) async {

    final db = await instance.database;

    final result = await db.query(
      tableName,
      where: "match_id = ? AND over_number = ?",
      whereArgs: [matchId, overNumber],
      orderBy: "ball_number ASC",
    );

    return result.map((e) => Ball.fromMap(e)).toList();
  }

  /// DELETE LAST BALL (UNDO)
  Future<int> deleteLastBall(int matchId) async {

    final db = await instance.database;

    return await db.delete(
      tableName,
      where: "id = (SELECT MAX(id) FROM $tableName WHERE match_id = ?)",
      whereArgs: [matchId],
    );
  }

  /// ---------------- MATCH MANAGEMENT ----------------

  /// INSERT MATCH
  Future<int> insertMatch(Map<String, dynamic> matchData) async {
    final db = await instance.database;
    return await db.insert('matches', matchData);
  }

  /// GET MATCH BY ID
  Future<Map<String, dynamic>?> getMatch(int matchId) async {
    final db = await instance.database;
    final maps = await db.query(
      'matches',
      where: 'id = ?',
      whereArgs: [matchId],
    );

    if (maps.isNotEmpty) {
      return maps.first;
    } else {
      return null;
    }
  }

  /// GET ALL MATCHES
  Future<List<Map<String, dynamic>>> getAllMatches() async {
    final db = await instance.database;
    final matches = await db.query(
      'matches',
      orderBy: "id DESC",
    );
    
    final players = await db.query('players');
    final Map<int, int> playerTeamMap = {};
    for (var p in players) {
      playerTeamMap[p['id'] as int] = p['team_id'] as int;
    }

    List<Map<String, dynamic>> enrichedMatches = [];

    for (var match in matches) {
      final config = match;
      final matchId = match['id'] as int;
      final resultBalls = await db.query(tableName, where: 'match_id = ?', whereArgs: [matchId], orderBy: 'id ASC');
      
      int t1Runs = 0, t1Wickets = 0, t1Balls = 0;
      int t2Runs = 0, t2Wickets = 0, t2Balls = 0;
      
      int? firstTeamId;
      
      for (var row in resultBalls) {
         int batId = row['batsman_id'] as int? ?? 0;
         int teamId = playerTeamMap[batId] ?? 1;
         
         if (firstTeamId == null) firstTeamId = teamId;
         
         int runs = row['runs'] as int? ?? 0;
         bool isWide = (row['is_wide'] as int? ?? 0) == 1;
         bool isNoBall = (row['is_no_ball'] as int? ?? 0) == 1;
         bool isWicket = (row['is_wicket'] as int? ?? 0) == 1;
         
         if (isWide) runs += config['wide_run'] as int? ?? 1;
         if (isNoBall) runs += config['no_ball_run'] as int? ?? 1;
         
         if (teamId == firstTeamId) {
            t1Runs += runs;
            if (isWicket) t1Wickets++;
            if (!isWide && !isNoBall) t1Balls++;
         } else {
            t2Runs += runs;
            if (isWicket) t2Wickets++;
            if (!isWide && !isNoBall) t2Balls++;
         }
      }
      
      enrichedMatches.add({
         ...match,
         't1_runs': t1Runs,
         't1_wickets': t1Wickets,
         't1_overs': '${t1Balls ~/ 6}.${t1Balls % 6}',
         't2_runs': t2Runs,
         't2_wickets': t2Wickets,
         't2_overs': '${t2Balls ~/ 6}.${t2Balls % 6}',
      });
    }
    return enrichedMatches;
  }

  /// ---------------- PLAYER MANAGEMENT ----------------

  /// INSERT PLAYER
  Future<int> insertPlayer(String name, int teamId) async {
    final db = await instance.database;
    return await db.insert('players', {
      'name': name,
      'team_id': teamId,
    });
  }

  /// GET PLAYERS BY TEAM
  Future<List<Map<String, dynamic>>> getPlayersByTeam(int teamId) async {
    final db = await instance.database;
    return await db.query(
      'players',
      where: "team_id = ?",
      whereArgs: [teamId],
      orderBy: "name ASC",
    );
  }

  /// CHECK IF PLAYER EXISTS IN TEAM
  Future<bool> isPlayerInTeam(String name, int teamId) async {
    final db = await instance.database;
    final result = await db.query(
      'players',
      where: "LOWER(name) = ? AND team_id = ?",
      whereArgs: [name.toLowerCase(), teamId],
    );
    return result.isNotEmpty;
  }
}