// Estilos y elementos visuales, separados de la lógica (RNF-02, 04 y 05).
import 'package:flutter/material.dart';
import '../models/uno_card.dart';

const rojo = Color(0xFFD32F2F);
const colores = {
  CardColor.rojo: rojo,
  CardColor.amarillo: Color(0xFFF9B800),
  CardColor.verde: Color(0xFF2E9E44),
  CardColor.azul: Color(0xFF1565C0),
};

// Paleta de la Tabla 1.
const marino = Color(0xFF101B2D), panel = Color(0xFF172A45), celeste = Color(0xFF35C6F4);
const bordeBoton = Color(0xFF159CC8), oro = Color(0xFFFFC857), texto = Color(0xFFF4F7FB);

/// Mesa café con marco de madera oscura y sombra.
final mesa = BoxDecoration(
  gradient: const RadialGradient(radius: .9, colors: [Color(0xFFB5763F), Color(0xFF6B3A1C)]),
  borderRadius: BorderRadius.circular(28),
  border: Border.all(color: const Color(0xFF2B1407), width: 10),
  boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 16, offset: Offset(0, 8))],
);

/// Panel elevado con esquinas redondeadas y sombra suave.
final relieve = BoxDecoration(
  color: panel,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: bordeBoton.withOpacity(.6), width: 2),
  boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 6))],
);

/// Vetas de la madera.
class Vetas extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..color = const Color(0x33200D00)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (double y = 12; y < size.height; y += 18) {
      canvas.drawPath(
          Path()
            ..moveTo(0, y)
            ..quadraticBezierTo(size.width / 3, y - 9, size.width, y + 5),
          pincel);
    }
  }

  @override
  bool shouldRepaint(Vetas old) => false;
}

final tema = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: celeste, brightness: Brightness.dark).copyWith(
      primary: celeste, onPrimary: marino, surface: panel, onSurface: texto,
      surfaceContainerLow: panel, surfaceContainerHigh: panel),
  scaffoldBackgroundColor: marino,
  appBarTheme: const AppBarTheme(
      backgroundColor: panel, foregroundColor: texto, elevation: 6, shadowColor: Colors.black54),
  filledButtonTheme: FilledButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled)
          ? Colors.white12
          : s.contains(WidgetState.hovered) || s.contains(WidgetState.pressed)
              ? bordeBoton
              : celeste),
      foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? Colors.white38 : marino),
      minimumSize: const WidgetStatePropertyAll(Size(220, 50)),
      side: const WidgetStatePropertyAll(BorderSide(color: bordeBoton, width: 2)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      // Resplandor azul.
      elevation: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? 0 : 8),
      shadowColor: const WidgetStatePropertyAll(celeste),
    ),
  ),
);

/// Carta dibujada con widgets (sin imágenes externas).
class CartaVista extends StatelessWidget {
  final UnoCard? carta; // null = reverso
  final bool activa;
  final VoidCallback? onTap;
  const CartaVista(this.carta, {super.key, this.activa = true, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = carta;
    final fondo = c == null ? rojo : colores[c.color] ?? Colors.black;
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: activa ? 1 : .45,
        child: Container(
          width: 68,
          height: 102,
          margin: const EdgeInsets.all(3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color.lerp(fondo, Colors.white, .3)!, fondo, Color.lerp(fondo, Colors.black, .35)!]),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: const [BoxShadow(blurRadius: 7, offset: Offset(3, 5), color: Colors.black87)],
          ),
          child: Text(c?.label ?? 'UNO',
              style: const TextStyle(
                  color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, shadows: [Shadow(offset: Offset(2, 2))])),
        ),
      ),
    );
  }
}

/// Reduce toda la mesa en pantallas pequeñas u horizontales (mínimo de diseño 360×600).
class Adaptable extends StatelessWidget {
  final Widget child;
  const Adaptable({super.key, required this.child});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        final w = c.maxWidth / 360, h = c.maxHeight / 600;
        final s = [1.0, w, h].reduce((a, b) => a < b ? a : b);
        return FittedBox(child: SizedBox(width: c.maxWidth / s, height: c.maxHeight / s, child: child));
      });
}

/// Mano en varias filas: las cartas se encogen según su número y, en último caso, hay desplazamiento.
class Mano extends StatelessWidget {
  final List<Widget> cartas;
  const Mano(this.cartas, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        final alto = c.maxHeight * .29, ancho = c.maxWidth - 28;
        var s = 1.0;
        while (s > .5 && (cartas.length / (ancho ~/ (74 * s))).ceil() * 108 * s > alto) {
          s -= .05;
        }
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.all(6),
          constraints: BoxConstraints(maxHeight: alto + 16),
          decoration: relieve,
          child: SingleChildScrollView(
            child: Wrap(alignment: WrapAlignment.center, children: [
              for (final carta in cartas) SizedBox(width: 74 * s, height: 108 * s, child: FittedBox(child: carta)),
            ]),
          ),
        );
      });
}
