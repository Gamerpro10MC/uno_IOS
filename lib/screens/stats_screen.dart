// RF-06: resumen final.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatsScreen extends StatelessWidget {
  final String winner;
  final Map<String, String> data;
  const StatsScreen(this.winner, this.data, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('¡Ganó $winner!')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final e in data.entries) ListTile(title: Text(e.key), trailing: Text(e.value,
                  style: TextStyle(fontSize: 18, color: e.key.startsWith('GamerCoins') ? oro : texto))),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Volver al menú')),
        ]),
      );
}
