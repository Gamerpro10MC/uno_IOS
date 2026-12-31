// Reglas de la partida, sin dependencias visuales.
import 'dart:math';
import '../models/uno_card.dart';

class Player {
  final String name;
  final bool ai;
  final List<UnoCard> hand = [];
  int drawn = 0, lost = 0; // estadísticas
  Player(this.name, {this.ai = false});
}

class Game {
  final List<Player> players;
  final List<UnoCard> deck = [], discard = [];
  final rnd = Random();
  late CardColor color; // color en juego
  int turn = 0, dir = 1;
  bool drew = false; // ya tomó carta en este turno
  String notice = '';
  Player? winner;

  /// [bought]: cartas de la tienda del jugador principal (índice 0).
  Game(this.players, List<UnoCard> bought) {
    for (final c in CardColor.values) {
      deck.add(UnoCard(c, CardType.numero, 0));
      for (var i = 0; i < 2; i++) {
        for (var n = 1; n <= 9; n++) {
          deck.add(UnoCard(c, CardType.numero, n));
        }
        for (final t in [CardType.bloqueo, CardType.sentido, CardType.mas2]) {
          deck.add(UnoCard(c, t));
        }
      }
    }
    for (var i = 0; i < 4; i++) {
      deck.add(const UnoCard(null, CardType.comodin));
      deck.add(const UnoCard(null, CardType.mas4));
    }
    deck.shuffle(rnd);
    // Reparto automático de 7; las compradas sustituyen a cartas al azar.
    players[0].hand.addAll(bought.take(7));
    for (final p in players) {
      while (p.hand.length < 7) {
        p.hand.add(deck.removeLast());
      }
    }
    // La primera carta de la mesa siempre es numérica.
    final first = deck.removeAt(deck.indexWhere((c) => c.type == CardType.numero));
    discard.add(first);
    color = first.color!;
  }

  UnoCard get top => discard.last;
  Player get current => players[turn];

  bool canPlay(UnoCard c) =>
      c.color == null ||
      c.color == color ||
      (c.type == top.type && (c.type != CardType.numero || c.number == top.number));

  int _next([int steps = 1]) => (turn + dir * steps) % players.length;

  void _advance([int steps = 1]) {
    turn = _next(steps);
    drew = false;
  }

  /// Entrega [n] cartas; rebaraja el descarte si el mazo se agota.
  void _take(Player p, int n) {
    for (var i = 0; i < n; i++) {
      if (deck.isEmpty) {
        deck.addAll(discard.sublist(0, discard.length - 1));
        discard.removeRange(0, discard.length - 1);
        deck.shuffle(rnd);
      }
      if (deck.isEmpty) return;
      p.hand.add(deck.removeLast());
      p.drawn++;
    }
  }

  void play(UnoCard card, [CardColor? chosen]) {
    final p = current;
    p.hand.remove(card);
    discard.add(card);
    color = card.color ?? chosen!;
    notice = '';
    var skip = false;
    var penalty = 0;
    switch (card.type) {
      case CardType.bloqueo:
        skip = true;
      case CardType.sentido:
        dir = -dir;
        skip = players.length == 2;
      case CardType.mas2:
        penalty = 2;
      case CardType.mas4:
        penalty = 4;
      case CardType.pierdeTurno:
        penalty = 1;
      default:
    }
    if (penalty > 0) {
      _take(players[_next()], penalty);
      skip = true;
    }
    if (skip) {
      final victim = players[_next()];
      victim.lost++;
      notice = '${victim.name} pierde el turno';
    }
    if (p.hand.isEmpty) winner = p;
    _advance(skip ? 2 : 1);
  }

  /// Toma una carta; si no es jugable, se pierde el turno.
  void draw() {
    final p = current;
    final before = p.hand.length;
    _take(p, 1);
    drew = true;
    if (p.hand.length == before || !canPlay(p.hand.last)) {
      p.lost++;
      notice = '${p.name} tomó carta y pierde el turno';
      _advance();
    }
  }

  /// Puntos: valor de las cartas que conservan los rivales.
  int score(Player p) => players.where((o) => o != p).expand((o) => o.hand).fold(
      0, (s, c) => s + (c.type == CardType.numero ? c.number : c.color == null ? 50 : 20));
}
