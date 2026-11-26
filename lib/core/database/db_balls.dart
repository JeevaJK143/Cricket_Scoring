import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/match/data/models/ball_model.dart';
import '../../features/match/domain/models/ball_event.dart';
import '../../features/tournament/data/models/player_model.dart';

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
      version: 14,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  /// Full filesystem path of the live database file — used by Settings'
  /// backup/restore.
  Future<String> getDbFilePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, "cricket.db");
  }

  /// Closes the current connection and forgets it, so the next call to
  /// [database] reopens the file fresh. Needed before overwriting the
  /// database file on disk (backup/restore) so there's no open handle.
  Future<void> closeAndReset() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  Future<int> insertPlayer(Player player) async {
    final db = await database;
    return await db.insert('players', player.toMap());
  }

  Future<int> updatePlayer(Player player) async {
    final db = await database;
    return await db.update('players', player.toMap(), where: 'id = ?', whereArgs: [player.id]);
  }

  Future<int> deletePlayer(int id) async {
    final db = await database;
    return await db.delete('players', where: 'id = ?', whereArgs: [id]);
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
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE $tableName ADD COLUMN out_batsman_id INTEGER');
      await db.execute('ALTER TABLE $tableName ADD COLUMN new_batsman_id INTEGER');
      await db.execute('ALTER TABLE $tableName ADD COLUMN new_batsman_is_striker INTEGER');
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE $tableName ADD COLUMN fielder_name TEXT');
    }
    if (oldVersion < 7) {
      await db.execute('ALTER TABLE matches ADD COLUMN innings_break_pending INTEGER DEFAULT 0');
    }
    if (oldVersion < 8) {
      await db.execute('''
      CREATE TABLE IF NOT EXISTS teams(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
      ''');
      await db.execute('ALTER TABLE matches ADD COLUMN host_team_id INTEGER');
      await db.execute('ALTER TABLE matches ADD COLUMN visitor_team_id INTEGER');
    }
    if (oldVersion < 9) {
      await db.execute('''
      CREATE TABLE IF NOT EXISTS tournaments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        logo TEXT,
        season TEXT,
        organizer TEXT,
        location TEXT,
        description TEXT,
        match_type TEXT DEFAULT 'Overs',
        overs INTEGER DEFAULT 20,
        players_per_side INTEGER DEFAULT 11,
        wide_run INTEGER DEFAULT 1,
        no_ball_run INTEGER DEFAULT 1,
        last_man_stands INTEGER DEFAULT 0,
        super_over INTEGER DEFAULT 1,
        ball_type TEXT DEFAULT 'Tennis',
        pitch_type TEXT DEFAULT 'Turf',
        start_date TEXT,
        end_date TEXT,
        status TEXT DEFAULT 'Active',
        teams_count INTEGER DEFAULT 0,
        matches_count INTEGER DEFAULT 0,
        created_at TEXT,
        updated_at TEXT,
        is_deleted INTEGER DEFAULT 0,
        sync_status TEXT DEFAULT 'pending',
        future_sync_id TEXT
      )
      ''');
      await db.execute('ALTER TABLE matches ADD COLUMN tournament_id INTEGER');
    }
    // New migration for version 10
    if (oldVersion < 10) {
      // Add tournament relationship and UI fields to teams
      await db.execute('ALTER TABLE teams ADD COLUMN tournament_id INTEGER');
      await db.execute('ALTER TABLE teams ADD COLUMN logo TEXT');
      await db.execute('ALTER TABLE teams ADD COLUMN primary_color TEXT');
      await db.execute('ALTER TABLE teams ADD COLUMN secondary_color TEXT');
      // Sync metadata for teams
      await db.execute('ALTER TABLE teams ADD COLUMN created_at TEXT');
      await db.execute('ALTER TABLE teams ADD COLUMN updated_at TEXT');
      await db.execute('ALTER TABLE teams ADD COLUMN is_deleted INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE teams ADD COLUMN sync_status TEXT DEFAULT \'pending\'');
      await db.execute('ALTER TABLE teams ADD COLUMN future_sync_id TEXT');
      // Sync metadata for players
      await db.execute('ALTER TABLE players ADD COLUMN created_at TEXT');
      await db.execute('ALTER TABLE players ADD COLUMN updated_at TEXT');
      await db.execute('ALTER TABLE players ADD COLUMN is_deleted INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE players ADD COLUMN sync_status TEXT DEFAULT \'pending\'');
      await db.execute('ALTER TABLE players ADD COLUMN future_sync_id TEXT');
    }
    if (oldVersion < 12) {
      // Drop the global UNIQUE(name) constraint on teams — it prevented
      // different tournaments from having same-named teams.
      await db.execute('''
      CREATE TABLE teams_new(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        tournament_id INTEGER,
        logo TEXT,
        primary_color TEXT,
        secondary_color TEXT,
        created_at TEXT,
        updated_at TEXT,
        is_deleted INTEGER DEFAULT 0,
        sync_status TEXT DEFAULT 'pending',
        future_sync_id TEXT
      )
      ''');
      await db.execute('''
        INSERT INTO teams_new (id, name, tournament_id, logo, primary_color, secondary_color, created_at, updated_at, is_deleted, sync_status, future_sync_id)
        SELECT id, name, tournament_id, logo, primary_color, secondary_color, created_at, updated_at, is_deleted, sync_status, future_sync_id FROM teams
      ''');
      await db.execute('DROP TABLE teams');
      await db.execute('ALTER TABLE teams_new RENAME TO teams');
    }
    if (oldVersion < 13) {
      await db.execute('''
      CREATE TABLE IF NOT EXISTS fixtures(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tournament_id INTEGER NOT NULL,
        match_number INTEGER,
        round TEXT,
        stage TEXT,
        venue TEXT,
        fixture_date TEXT,
        fixture_time TEXT,
        team_a_id INTEGER,
        team_b_id INTEGER,
        team_a_placeholder TEXT,
        team_b_placeholder TEXT,
        status TEXT DEFAULT 'Upcoming',
        match_id INTEGER,
        created_at TEXT,
        updated_at TEXT,
        is_deleted INTEGER DEFAULT 0,
        sync_status TEXT DEFAULT 'pending',
        future_sync_id TEXT
      )
      ''');
      await db.execute('ALTER TABLE matches ADD COLUMN fixture_id INTEGER');
    }
    if (oldVersion < 14) {
      // Player model has always sent jersey_number/photo_path, but the
      // table never had these columns — inserts with either set would
      // throw. Add them.
      await db.execute('ALTER TABLE players ADD COLUMN jersey_number INTEGER');
      await db.execute('ALTER TABLE players ADD COLUMN photo_path TEXT');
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
      bowler_id INTEGER,
      out_batsman_id INTEGER,
      new_batsman_id INTEGER,
      new_batsman_is_striker INTEGER,
      fielder_name TEXT
    )
    ''');
    // Create ball_events table for match scoring feature
    await db.execute('''
    CREATE TABLE IF NOT EXISTS ball_events(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      match_id INTEGER NOT NULL,
      over INTEGER NOT NULL,
      ball_in_over INTEGER NOT NULL,
      runs INTEGER DEFAULT 0,
      is_wicket INTEGER DEFAULT 0,
      created_at TEXT,
      updated_at TEXT,
      is_deleted INTEGER DEFAULT 0,
      sync_status TEXT,
      future_sync_id TEXT
    );
    ''');

    await db.execute('''
    CREATE TABLE tournaments(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      logo TEXT,
      season TEXT,
      organizer TEXT,
      location TEXT,
      description TEXT,
      match_type TEXT DEFAULT 'Overs',
      overs INTEGER DEFAULT 20,
      players_per_side INTEGER DEFAULT 11,
      wide_run INTEGER DEFAULT 1,
      no_ball_run INTEGER DEFAULT 1,
      last_man_stands INTEGER DEFAULT 0,
      super_over INTEGER DEFAULT 1,
      ball_type TEXT DEFAULT 'Tennis',
      pitch_type TEXT DEFAULT 'Turf',
      start_date TEXT,
      end_date TEXT,
      status TEXT DEFAULT 'Active',
      teams_count INTEGER DEFAULT 0,
      matches_count INTEGER DEFAULT 0,
      created_at TEXT,
      updated_at TEXT,
      is_deleted INTEGER DEFAULT 0,
      sync_status TEXT DEFAULT 'pending',
      future_sync_id TEXT
    )
    ''');

    await db.execute('''
    CREATE TABLE teams(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      tournament_id INTEGER,
      logo TEXT,
      primary_color TEXT,
      secondary_color TEXT,
      created_at TEXT,
      updated_at TEXT,
      is_deleted INTEGER DEFAULT 0,
      sync_status TEXT DEFAULT \'pending\',
      future_sync_id TEXT
    )
    ''');

    await db.execute('''
    CREATE TABLE players(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      team_id INTEGER NOT NULL,
      jersey_number INTEGER,
      photo_path TEXT,
      created_at TEXT,
      updated_at TEXT,
      is_deleted INTEGER DEFAULT 0,
      sync_status TEXT DEFAULT \'pending\',
      future_sync_id TEXT
    )
    ''');

    await db.execute('''
    CREATE TABLE matches(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      tournament_id INTEGER,
      host_team TEXT NOT NULL,
      visitor_team TEXT NOT NULL,
      host_team_id INTEGER,
      visitor_team_id INTEGER,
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
      innings_break_pending INTEGER DEFAULT 0,
      fixture_id INTEGER,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    ''');

    await db.execute('''
    CREATE TABLE fixtures(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      tournament_id INTEGER NOT NULL,
      match_number INTEGER,
      round TEXT,
      stage TEXT,
      venue TEXT,
      fixture_date TEXT,
      fixture_time TEXT,
      team_a_id INTEGER,
      team_b_id INTEGER,
      team_a_placeholder TEXT,
      team_b_placeholder TEXT,
      status TEXT DEFAULT 'Upcoming',
      match_id INTEGER,
      created_at TEXT,
      updated_at TEXT,
      is_deleted INTEGER DEFAULT 0,
      sync_status TEXT DEFAULT 'pending',
      future_sync_id TEXT
    )
    ''');
  }

  /// ---------------- FIXTURE MANAGEMENT ----------------

  Future<int> insertFixture(Map<String, dynamic> fixtureData) async {
    final db = await instance.database;
    return await db.insert('fixtures', fixtureData);
  }

  Future<int> updateFixture(int id, Map<String, dynamic> fixtureData) async {
    final db = await instance.database;
    return await db.update('fixtures', fixtureData, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteFixture(int id) async {
    final db = await instance.database;
    return await db.delete('fixtures', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getFixturesByTournament(int tournamentId) async {
    final db = await instance.database;
    return await db.query(
      'fixtures',
      where: 'tournament_id = ? AND is_deleted = 0',
      whereArgs: [tournamentId],
      orderBy: 'match_number ASC, id ASC',
    );
  }

  Future<Map<String, dynamic>?> getFixture(int id) async {
    final db = await instance.database;
    final maps = await db.query('fixtures', where: 'id = ?', whereArgs: [id]);
    return maps.isNotEmpty ? maps.first : null;
  }

  Future<int> deleteFixturesByTournament(int tournamentId) async {
    final db = await instance.database;
    return await db.delete('fixtures', where: 'tournament_id = ?', whereArgs: [tournamentId]);
  }

  /// RESET TOURNAMENT — wipes teams, players, fixtures, matches & balls for
  /// this tournament, but keeps the tournament record itself (its settings
  /// stay intact, ready to start fresh). This is NOT the same as deleting
  /// the tournament.
  Future<void> resetTournament(int tournamentId) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      final teamRows = await txn.query('teams', columns: ['id'], where: 'tournament_id = ?', whereArgs: [tournamentId]);
      final teamIds = teamRows.map((r) => r['id'] as int).toList();

      final fixtureRows = await txn.query('fixtures', columns: ['match_id'], where: 'tournament_id = ?', whereArgs: [tournamentId]);
      final matchIds = fixtureRows.map((r) => r['match_id'] as int?).whereType<int>().toList();

      for (final matchId in matchIds) {
        await txn.delete(tableName, where: 'match_id = ?', whereArgs: [matchId]);
        await txn.delete('matches', where: 'id = ?', whereArgs: [matchId]);
      }
      await txn.delete('fixtures', where: 'tournament_id = ?', whereArgs: [tournamentId]);

      for (final teamId in teamIds) {
        await txn.delete('players', where: 'team_id = ?', whereArgs: [teamId]);
      }
      await txn.delete('teams', where: 'tournament_id = ?', whereArgs: [tournamentId]);
    });
  }

  /// INSERT BALL
  Future<int> insertBall(Ball ball) async {

    final db = await instance.database;

    return await db.insert(
      tableName,
      ball.toMap(),
    );
  }

  // New methods for BallEvent handling
  Future<int> insertBallEvent(BallEvent event) async {
    final db = await instance.database;
    return await db.insert('ball_events', event.toMap());
  }

  Future<List<BallEvent>> getBallEvents(int matchId) async {
    final db = await instance.database;
    final result = await db.query(
      'ball_events',
      where: 'match_id = ?',
      whereArgs: [matchId],
      orderBy: 'over ASC, ball_in_over ASC',
    );
    return result.map((e) => BallEvent.fromMap(e)).toList();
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
         't1_balls': t1Balls,
         't1_overs': '${t1Balls ~/ 6}.${t1Balls % 6}',
         't2_runs': t2Runs,
         't2_wickets': t2Wickets,
         't2_balls': t2Balls,
         't2_overs': '${t2Balls ~/ 6}.${t2Balls % 6}',
      });
    }
    return enrichedMatches;
  }

  /// ---------------- PLAYER MANAGEMENT ----------------

  /// INSERT PLAYER
  Future<int> insertPlayerByName(String name, int teamId) async {
    final db = await instance.database;
    return await db.insert('players', {
      'name': name,
      'team_id': teamId,
    });
  }

  /// INSERT TEAM WITH METADATA
  Future<int> insertTeam(team) async {
    final db = await instance.database;
    return await db.insert('teams', team.toMap());
  }

  /// GET PLAYERS BY TEAM (return Player objects)
  Future<List<Player>> getPlayersByTeam(int teamId) async {
    final db = await instance.database;
    final maps = await db.query(
      'players',
      where: "team_id = ?",
      whereArgs: [teamId],
      orderBy: "name ASC",
    );
    return maps.map((e) => Player.fromMap(e)).toList();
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

  /// ---------------- TEAM MANAGEMENT ----------------

  /// GET OR ADD TEAM AND RETURN UNIQUE ID
  Future<int> getOrAddTeam(String name) async {
    final db = await instance.database;
    final trimmedName = name.trim();
    final result = await db.query(
      'teams',
      where: "LOWER(name) = ?",
      whereArgs: [trimmedName.toLowerCase()],
    );

    if (result.isNotEmpty) {
      return result.first['id'] as int;
    } else {
      return await db.insert('teams', {
        'name': trimmedName,
      });
    }
  }

  /// GET TEAM BY ID
  Future<Map<String, dynamic>?> getTeam(int teamId) async {
    final db = await instance.database;
    final maps = await db.query(
      'teams',
      where: 'id = ?',
      whereArgs: [teamId],
    );
    if (maps.isNotEmpty) {
      return maps.first;
    } else {
      return null;
    }
  }

  /// GET ALL TEAMS
  Future<List<Map<String, dynamic>>> getAllTeams() async {
    final db = await instance.database;
    return await db.query('teams', orderBy: 'name ASC');
  }

  /// GET TEAMS FOR A SPECIFIC TOURNAMENT
  Future<List<Map<String, dynamic>>> getTeamsByTournament(int tournamentId) async {
    final db = await instance.database;
    return await db.query(
      'teams',
      where: 'tournament_id = ?',
      whereArgs: [tournamentId],
      orderBy: 'name ASC',
    );
  }
}