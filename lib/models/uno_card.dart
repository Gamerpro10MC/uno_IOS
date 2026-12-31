// Modelo de carta.
enum CardColor { rojo, amarillo, verde, azul }

enum CardType { numero, bloqueo, sentido, mas2, comodin, mas4, pierdeTurno }

class UnoCard {
  final CardColor? color; // null en los comodines
  final CardType type;
  final int number;
  const UnoCard(this.color, this.type, [this.number = 0]);

  String get label => switch (type) {
        CardType.numero => '$number',
        CardType.bloqueo => '⊘',
        CardType.sentido => '⇄',
        CardType.mas2 => '+2',
        CardType.comodin => '★',
        CardType.mas4 => '+4',
        CardType.pierdeTurno => '⏭+1',
      };
}
