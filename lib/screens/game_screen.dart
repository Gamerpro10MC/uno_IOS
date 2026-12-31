// RF-03 a RF-06: mesa, turnos, tomar carta y estadísticas.
import 'package:flutter/material.dart';
import '../logic/game.dart';
import '../logic/store.dart';
import '../models/uno_card.dart';
import '../theme/app_theme.dart';
import 'stats_screen.dart';

class GameScreen extends StatefulWidget {
  final Game game;
  final int bet;
  const GameScreen(this.game, this.bet, {super.key});
  @override
  State<GameScreen> createState() => _GameState();
}

class _GameState extends State<GameScreen> {
  Game get g => widget.game;
  final clock = Stopwatch();
  bool busy = true; // bloquea la mesa mientras hay animaciones
  int dealt = 0; // cartas visibles durante el reparto
  Widget? flight; // carta en movimiento
  int flights = 0;
  String? aviso; // anuncio de la jugada

  /// Muestra un mensaje y hace una pausa para poder leerlo.
  Future<void> announce(String text, [int ms = 1800]) async {
    if (!mounted) return;
    setState(() => aviso = text);
    await Future.delayed(Duration(milliseconds: ms));
    if (mounted) setState(() => aviso = null);
  }

  static const deckAt = Alignment(-.45, -.35), pileAt = Alignment(.45, -.35), handAt = Alignment(0, .95);

  /// Posición en la mesa del jugador [i].
  Alignment seat(int i) {
    if (i == viewer) return handAt;
    final others = [for (var k = 0; k < g.players.length; k++) if (k != viewer) k];
    final x = others.length == 1 ? 0.0 : -.9 + 1.8 * others.indexOf(i) / (others.length - 1);
    return Alignment(x, -.92);
  }

  /// Desliza y gira una carta de [from] a [to].
  Future<void> fly(UnoCard? card, Alignment from, Alignment to, [int ms = 850]) async {
    if (!mounted) return;
    setState(() => flight = TweenAnimationBuilder<double>(
          key: ValueKey(flights++),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: ms),
          curve: Curves.easeInOut,
          builder: (_, t, child) => Align(
              alignment: Alignment.lerp(from, to, t)!, child: Transform.rotate(angle: (1 - t) * .8, child: child)),
          child: CartaVista(card),
        ));
    await Future.delayed(Duration(milliseconds: ms));
    if (mounted) setState(() => flight = null);
  }

  /// Reparto animado, una carta por jugador en cada ronda.
  Future<void> deal() async {
    for (var r = 0; r < 7; r++) {
      for (var i = 0; i < g.players.length; i++) {
        await fly(null, deckAt, seat(i), 220);
      }
      if (!mounted) return;
      setState(() => dealt = r + 1);
    }
    setState(() {
      dealt = 999;
      busy = false;
    });
    clock.start();
  }

  @override
  void initState() {
    super.initState();
    deal();
  }

  Future<void> playCard(UnoCard c, CardColor? chosen) async {
    setState(() => busy = true);
    await fly(c, seat(g.turn), pileAt);
    if (!mounted) return;
    final before = [for (final p in g.players) p.hand.length];
    final actor = g.turn;
    final name = g.players[actor].name;
    g.play(c, chosen);
    final cambio = c.color == null ? '\nNuevo color: ${g.color.name}' : '';
    await announce('$name juega ${c.label}$cambio', c.color == null ? 2500 : 1600);
    // Anuncia y anima las cartas de castigo (+1, +2, +4).
    for (var i = 0; i < g.players.length; i++) {
      final n = g.players[i].hand.length - before[i];
      if (i != actor && n > 0) await announce('${g.players[i].name} toma $n');
    }
    for (var i = 0; i < g.players.length; i++) {
      for (var n = before[i]; i != actor && n < g.players[i].hand.length; n++) {
        await fly(null, deckAt, seat(i), 550);
      }
    }
    if (g.notice.isNotEmpty) await announce(g.notice);
    after();
  }

  Future<void> drawCard() async {
    setState(() => busy = true);
    await announce('${g.current.name} toma una carta', 1200);
    await fly(null, deckAt, seat(g.turn));
    if (!mounted) return;
    g.notice = '';
    g.draw();
    if (g.notice.isNotEmpty) await announce(g.notice);
    after();
  }
  int viewer = 0; // jugador humano que tiene el teléfono
  bool handoff = false; // oculta las cartas al pasar el teléfono

  /// Se llama tras cada jugada.
  Future<void> after() async {
    if (!mounted) return;
    if (g.winner != null) return finish();
    setState(() {
      busy = g.current.ai;
      if (!g.current.ai && g.turn != viewer) {
        viewer = g.turn;
        handoff = true;
      }
    });
    if (g.current.ai) {
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) await aiMove();
    }
  }

  /// IA: prioriza cartas de acción y elige su color más abundante.
  Future<void> aiMove() async {
    final hand = g.current.hand;
    final options = hand.where(g.canPlay).toList()..sort((a, b) => b.type.index.compareTo(a.type.index));
    if (options.isEmpty) {
      await drawCard(); // si la carta sirve, la juega en el siguiente ciclo
    } else {
      int count(CardColor c) => hand.where((x) => x.color == c).length;
      final best = CardColor.values.reduce((a, b) => count(a) >= count(b) ? a : b);
      await playCard(options.first, best);
    }
  }

  Future<void> tap(UnoCard c) async {
    CardColor? chosen;
    if (c.color == null) {
      chosen = await showDialog<CardColor>(
        context: context,
        builder: (ctx) => SimpleDialog(title: const Text('Elige un color'), children: [
          for (final col in CardColor.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, col),
              child: Container(height: 40, color: colores[col], alignment: Alignment.center, child: Text(col.name,
                  style: const TextStyle(color: Colors.white, fontSize: 18, shadows: [Shadow(blurRadius: 4)]))),
            ),
        ]),
      );
      if (chosen == null || !mounted) return;
    }
    await playCard(c, chosen);
  }

  void finish() {
    clock.stop();
    final me = g.players[0];
    final won = g.winner == me;
    // Ganar: se cobra la apuesta de cada rival más un premio de 2 GC.
    final prize = won ? widget.bet * g.players.length + 2 : 0;
    Store.coins += prize;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => StatsScreen(g.winner!.name, {
          'Cartas tomadas': '${me.drawn}',
          'Turnos perdidos': '${me.lost}',
          'Puntuación': '${won ? g.score(me) : 0}',
          'Tiempo de juego': '${clock.elapsed.inMinutes} min ${clock.elapsed.inSeconds % 60} s',
          'GamerCoins ganadas': '${won ? prize - widget.bet : 0}',
          'GamerCoins perdidas': '${won ? 0 : widget.bet}',
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = g.players[viewer];
    final myTurn = g.turn == viewer && !g.current.ai && !busy;
    final mustDraw = myTurn && !g.drew && !me.hand.any(g.canPlay);
    final dealing = dealt < 999;
    final message = dealing
        ? 'Repartiendo…'
        : aviso != null
            ? 'Espera…'
            : g.turn == viewer && !g.current.ai
            ? '¡Tu turno!'
            : '¡Turno del ${g.current.name}!';
    const white = TextStyle(color: Colors.white, fontSize: 16, shadows: [Shadow(offset: Offset(1, 2))]);
    int shown(Player p) => p.hand.length < dealt ? p.hand.length : dealt;

    return Scaffold(
      appBar: AppBar(title: Text(message)),
      body: SafeArea(
        child: Adaptable(child: Container(
          margin: const EdgeInsets.all(6),
          decoration: mesa,
          child: CustomPaint(
            painter: Vetas(),
            child: handoff
                ? Center(
                    child: FilledButton(
                        onPressed: () => setState(() => handoff = false),
                        child: Text('Turno del Jugador ${viewer + 1}: ${me.name}. Ver cartas')))
                : Stack(children: [
                    for (var i = 0; i < g.players.length; i++)
                      if (i != viewer)
                        Align(
                            alignment: seat(i),
                            child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: relieve,
                                child: Text('${g.players[i].name}\n${shown(g.players[i])} cartas',
                                    textAlign: TextAlign.center, style: white))),
                    // Mazo: cartas apiladas boca abajo.
                    Align(
                      alignment: deckAt,
                      child: SizedBox(
                        width: 86,
                        height: 120,
                        child: Stack(children: [
                          for (var i = 3; i >= 0; i--) Positioned(left: i * 3, top: i * 3, child: const CartaVista(null)),
                        ]),
                      ),
                    ),
                    Align(alignment: const Alignment(-.45, -.01), child: Text('Mazo: ${g.deck.length}', style: white)),
                    if (!dealing) ...[
                      Align(alignment: pileAt, child: CartaVista(g.top)),
                      Align(
                          alignment: const Alignment(.45, -.01),
                          child: Text('Color: ${g.color.name}',
                              style: white.copyWith(backgroundColor: colores[g.color]))),
                    ],
                    Align(alignment: const Alignment(0, .1), child: Text(aviso == null ? g.notice : '', style: white)),
                    if (mustDraw)
                      Align(
                          alignment: const Alignment(0, .24),
                          child: FilledButton(onPressed: drawCard, child: const Text('Tomar carta'))),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Mano([
                        for (final c in me.hand.take(shown(me)))
                          CartaVista(c,
                              activa: dealing || (myTurn && g.canPlay(c)),
                              onTap: myTurn && g.canPlay(c) ? () => tap(c) : null),
                      ]),
                    ),
                    if (aviso != null)
                      Align(
                          alignment: const Alignment(0, .14),
                          child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              decoration: relieve,
                              child: Text(aviso!, textAlign: TextAlign.center, style: white.copyWith(fontSize: 22)))),
                    if (flight != null) flight!,
                  ]),
          ),
        ),
      )),
    );
  }
}
