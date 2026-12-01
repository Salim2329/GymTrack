import 'package:flutter_riverpod/flutter_riverpod.dart';

class StatsView {
  const StatsView({this.weeks = 12, this.exerciseId});

  final int weeks;
  final String? exerciseId;
}

class StatsViewNotifier extends Notifier<StatsView> {
  @override
  StatsView build() => const StatsView();

  void setWeeks(int weeks) =>
      state = StatsView(weeks: weeks, exerciseId: state.exerciseId);

  void setExercise(String? exerciseId) =>
      state = StatsView(weeks: state.weeks, exerciseId: exerciseId);
}

final statsViewProvider = NotifierProvider<StatsViewNotifier, StatsView>(
  StatsViewNotifier.new,
);
