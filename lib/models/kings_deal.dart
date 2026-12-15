import 'dart:math';

class KingsDeal {
  KingsDeal(this.players, {Random? random})
      : assert(players == 4 || players == 6),
        cards = List.filled(players, null) {
    _deck.shuffle(random);
  }

  final int players;
  final List<String?> cards;
  final _deck = [
    for (final suit in ['espada', 'oro', 'basto', 'copa'])
      for (final rank in [1, 2, 3, 4, 5, 6, 7, 10, 11, 12]) '${suit}_$rank',
  ];
  int next = 0;
  int dealt = 0;
  bool hasKing(int seat) => cards[seat]?.endsWith('_12') ?? false;
  List<int> seats(bool kings) => [
        for (var i = 0; i < players; i++)
          if (hasKing(i) == kings) i + 1
      ];
  bool get finished => seats(true).length == players ~/ 2;
  String get topCard => _deck[dealt];

  void deal() {
    if (finished) return;
    cards[next] = _deck[dealt++];
    if (finished) return;
    do {
      next = (next + 1) % players;
    } while (hasKing(next));
  }
}
