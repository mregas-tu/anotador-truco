import 'dart:math';
import 'match_record.dart';

class MatchStatistics {
  final lead = [0, 0];
  final streak = [0, 0];
  final List<Duration?> malas = [null, null];
  final Duration duration;
  final winning = [Duration.zero, Duration.zero];
  final drought = [Duration.zero, Duration.zero];
  int ties = 0, changes = 0;
  int? firstPoint, firstBuenas;
  Duration? buenas(int team) =>
      malas[team] == null ? null : duration - malas[team]!;
  // Cumulative rounding keeps the three percentages at exactly 100.
  List<int> get percentages {
    if (duration.inMicroseconds <= 0) return [];
    final us =
        (100 * winning[0].inMicroseconds / duration.inMicroseconds).round();
    final rest =
        (100 * (duration - winning[1]).inMicroseconds / duration.inMicroseconds)
            .round();
    return [us, rest - us, 100 - rest];
  }

  factory MatchStatistics(MatchRecord record) {
    // A subtraction undoes the latest points awarded to that team.
    final points = <(int, DateTime)>[];
    for (final event in record.events) {
      final team = event.team == 'nosotros' ? 0 : 1;
      for (var i = 0; i < event.delta; i++) {
        points.add((team, event.timestamp));
      }
      for (var i = 0; i > event.delta; i--) {
        final index = points.lastIndexWhere((p) => p.$1 == team);
        if (index < 0) break;
        points.removeAt(index);
      }
    }
    return MatchStatistics._(record, points);
  }

  MatchStatistics._(MatchRecord record, List<(int, DateTime)> points)
      : duration = record.finishedAt.difference(record.startedAt) {
    final scores = [0, 0];
    var run = 0;
    var previous = -1;
    var last = Duration.zero;
    final scoredAt = [Duration.zero, Duration.zero];
    int? leader;
    void advance(Duration elapsed) {
      for (var i = 0; i < 2; i++) {
        if (scores[i] > scores[1 - i]) winning[i] += elapsed - last;
        final gap = elapsed - scoredAt[i];
        if (gap > drought[i]) drought[i] = gap;
      }
      last = elapsed;
    }

    for (final (team, time) in points) {
      final elapsed = time.difference(record.startedAt);
      advance(elapsed < last
          ? last
          : elapsed > duration
              ? duration
              : elapsed);
      firstPoint ??= team;
      scoredAt[team] = last;
      scores[team]++;
      if (scores[team] == scores[1 - team]) {
        ties++;
      } else if (scores[team] > scores[1 - team]) {
        if (leader != null && leader != team) changes++;
        leader = team;
      }
      run = previous == team ? run + 1 : 1;
      previous = team;
      streak[team] = max(streak[team], run);
      lead[team] = max(lead[team], scores[team] - scores[1 - team]);
      if (record.hasBuenas && scores[team] == record.milestone) {
        firstBuenas ??= team;
        malas[team] = last;
      }
    }
    if (duration > last) advance(duration);
  }
}
