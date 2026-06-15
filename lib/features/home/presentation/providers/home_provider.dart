import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/home_model.dart';


final tournamentProvider =
StateNotifierProvider<TournamentNotifier, List<Tournament>>((ref) {
  return TournamentNotifier();
});

class TournamentNotifier extends StateNotifier<List<Tournament>> {
  TournamentNotifier() : super([]);

  void addTournament(String name) {
    state = [...state, Tournament(name: name)];
  }
}