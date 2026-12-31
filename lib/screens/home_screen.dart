// RF-02, RF-07, RF-08 y reglas.
import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/game.dart';
import '../logic/store.dart';
import '../models/uno_card.dart';
import '../theme/app_theme.dart';
import 'game_screen.dart';
import 'login_screen.dart';

const precios = {CardType.mas4: 6, CardType.pierdeTurno: 5, CardType.sentido: 3, CardType.bloqueo: 3};
const nombres = {
  CardType.mas4: 'Comodín +4',
  CardType.pierdeTurno: 'Pérdida de turno (+1 carta)',
  CardType.sentido: 'Cambio de sentido',
  CardType.bloqueo: 'Bloqueo',
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  /// Pide la apuesta antes de cada partida y la inicia.
  Future<void> start(List<Player> rivals) async {
    const minimo = 5, tope = 50;
    final maximo = Store.coins < tope ? Store.coins : tope; // saldo, con tope de 50
    final puede = maximo >= minimo;
    final campo = TextEditingController();
    String? error;
    final bet = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Elige tu apuesta'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Saldo: ${Store.coins} GamerCoins', style: const TextStyle(color: oro, fontSize: 20)),
              const SizedBox(height: 12),
              if (!puede) const Text('Necesitas al menos $minimo GamerCoins para apostar.'),
              if (puede) ...[
                FilledButton(onPressed: () => Navigator.pop(ctx, minimo), child: const Text('Mínima: $minimo GC')),
                const SizedBox(height: 10),
                FilledButton(onPressed: () => Navigator.pop(ctx, maximo), child: Text('Máxima: $maximo GC')),
                const SizedBox(height: 10),
                TextField(
                  controller: campo,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: 'Otro monto ($minimo a $maximo)', errorText: error, border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () {
                    final v = int.tryParse(campo.text.trim());
                    if (v == null || v < minimo || v > maximo) {
                      set(() => error = 'Entre $minimo y $maximo');
                    } else {
                      Navigator.pop(ctx, v);
                    }
                  },
                  child: const Text('Apostar este monto'),
                ),
              ],
              TextButton(onPressed: () => Navigator.pop(ctx, 0), child: const Text('Jugar sin apostar')),
            ]),
          ),
        ),
      ),
    );
    if (bet == null || !mounted) return;
    // Las cartas compradas se consumen en esta partida (máximo 7).
    final inv = Store.bought;
    final cards = inv.take(7).map((id) {
      final t = CardType.values.byName(id);
      return UnoCard(t == CardType.mas4 ? null : CardColor.values[Random().nextInt(4)], t);
    }).toList();
    Store.bought = inv.skip(7).toList();
    Store.coins -= bet; // la apuesta queda retenida
    final game = Game([Player(Store.user), ...rivals], cards);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => GameScreen(game, bet)));
    if (mounted) setState(() {});
  }

  Future<void> friends() async {
    final text = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Usuarios de tus amigos'),
        content: TextField(controller: text, decoration: const InputDecoration(hintText: 'ana, luis, sara (máx. 3)')),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx, text.text), child: const Text('Continuar'))],
      ),
    );
    final list = (value ?? '').split(',').map((s) => s.trim()).where((s) => s.isNotEmpty && s != Store.user).toSet();
    if (list.isNotEmpty) await start(list.take(3).map((n) => Player(n)).toList());
  }

  Future<void> vsAi() async {
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(title: const Text('Rivales IA'), children: [
        for (var i = 1; i <= 3; i++)
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, i), child: Text('$i')),
      ]),
    );
    if (n != null) await start([for (var i = 2; i <= n + 1; i++) Player('Jugador $i', ai: true)]);
  }

  void shop() => showModalBottomSheet(
        context: context,
        builder: (_) => StatefulBuilder(
          builder: (ctx, set) => ListView(shrinkWrap: true, children: [
            ListTile(title: Text('Tienda. Saldo: ${Store.coins} GC', style: const TextStyle(color: oro))),
            for (final e in precios.entries)
              ListTile(
                title: Text(nombres[e.key]!),
                subtitle: Text.rich(TextSpan(text: '${e.value} GC', style: const TextStyle(color: oro), children: [
                  TextSpan(
                      text: '  Tienes ${Store.bought.where((b) => b == e.key.name).length}',
                      style: const TextStyle(color: texto)),
                ])),
                trailing: FilledButton.tonal(
                  style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(96, 40))),
                  onPressed: Store.coins < e.value
                      ? null
                      : () {
                          Store.coins -= e.value;
                          Store.bought = [...Store.bought, e.key.name];
                          set(() {});
                          setState(() {});
                        },
                  child: const Text('Comprar'),
                ),
              ),
          ]),
        ),
      );

  void rules() => showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('Reglas del UNO'),
          content: SingleChildScrollView(
              child: Text('• Cada jugador recibe 7 cartas. Gana quien se quede sin cartas.\n'
                  '• Juega una carta del mismo color, número o símbolo, o un comodín.\n'
                  '• ⊘ Bloqueo: el siguiente pierde el turno.\n'
                  '• ⇄ Sentido: invierte el orden (con 2 jugadores, bloquea).\n'
                  '• +2 / +4: el siguiente toma cartas y pierde el turno.\n'
                  '• ⏭+1: el siguiente toma 1 carta y pierde el turno.\n'
                  '• ★ y +4: eliges el color.\n'
                  '• Sin carta jugable, toma una; si no sirve, pierdes el turno.\n'
                  '• Puntos del ganador: números su valor, especiales 20, comodines 50.')),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text.rich(TextSpan(text: '${Store.user}  ', children: [
          TextSpan(text: '${Store.coins} GC', style: const TextStyle(color: oro)),
        ])), actions: [
          IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: () {
                Store.logout();
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
              }),
        ]),
        body: Center(
          child: SingleChildScrollView(child: Column(children: [
            for (final (label, action) in [
              ('Jugar contra la IA', vsAi),
              ('Multijugador con amigos', friends),
              ('Tienda', shop),
              ('Reglas', rules),
            ])
              Padding(padding: const EdgeInsets.all(8), child: FilledButton(onPressed: action, child: Text(label))),
          ])),
        ),
      );
}
