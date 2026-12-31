// Inicio de sesión y registro obligatorio de cuenta.
import 'package:flutter/material.dart';
import '../logic/store.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final full = TextEditingController(), mail = TextEditingController(), user = TextEditingController();
  final pass = TextEditingController(), again = TextEditingController();
  bool registering = false, hidden = true;

  Widget field(String label, TextEditingController c, String? Function(String) check, {bool secret = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: c,
          obscureText: secret && hidden,
          validator: (v) => check(v ?? ''),
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            border: const OutlineInputBorder(),
            suffixIcon: secret
                ? IconButton(
                    tooltip: hidden ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => hidden = !hidden))
                : null,
          ),
        ),
      );

  void say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final name = user.text.trim();
    if (registering && await Store.passwordInUse(pass.text)) {
      if (mounted) say('Elige otra contraseña');
      return;
    }
    if (registering && !await Store.register(name, pass.text, full.text.trim(), mail.text.trim())) {
      if (mounted) say('Ese usuario ya está registrado');
      return;
    }
    if (!mounted) return;
    if (!Store.login(name, pass.text)) return say('Cuenta no registrada o contraseña incorrecta');
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  String? required(String v) => v.trim().isEmpty ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const Text('UNO',
                  style: TextStyle(
                      fontSize: 84,
                      fontWeight: FontWeight.w900,
                      color: celeste,
                      shadows: [Shadow(color: bordeBoton, blurRadius: 18)])),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: relieve,
                child: Form(
                  key: form,
                  child: Column(children: [
                    if (registering) ...[
                      field('Nombre completo', full, required),
                      field('Correo electrónico', mail,
                          (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim()) ? null : 'Correo no válido'),
                    ],
                    field('Nombre de usuario', user, required),
                    field('Contraseña', pass, (v) => v.length < 4 ? 'Mínimo 4 caracteres' : null, secret: true),
                    if (registering)
                      field('Confirmar contraseña', again, (v) => v != pass.text ? 'No coinciden' : null, secret: true),
                    FilledButton(onPressed: submit, child: Text(registering ? 'Crear cuenta' : 'Entrar')),
                    TextButton(
                        onPressed: () => setState(() => registering = !registering),
                        child: Text(registering ? 'Ya tengo cuenta' : 'Registrar una cuenta')),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}
