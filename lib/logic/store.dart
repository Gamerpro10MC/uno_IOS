// Cuentas, monedas e inventario guardados en el dispositivo.
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Store {
  static late SharedPreferences _p;
  static String user = '';
  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static String _hash(String name, String pass) => sha256.convert(utf8.encode('$name:$pass')).toString();

  /// PENDIENTE (fase futura): activar para impedir contraseñas repetidas.
  static Future<bool> passwordInUse(String pass) async => false;

  static void logout() => user = '';

  /// Crea la cuenta desde el formulario. Devuelve false si el usuario ya está registrado.
  static Future<bool> register(String name, String pass, String fullName, String email) async {
    if (_p.containsKey('full_$name')) return false;
    await _p.setString('pass_$name', _hash(name, pass));
    await _p.setString('full_$name', fullName);
    await _p.setString('mail_$name', email);
    if (!_p.containsKey('coins_$name')) await _p.setInt('coins_$name', 10); // saldo inicial
    return true;
  }

  /// Solo entran cuentas registradas con el formulario.
  static bool login(String name, String pass) {
    if (!_p.containsKey('full_$name') || _p.getString('pass_$name') != _hash(name, pass)) return false;
    user = name;
    return true;
  }

  static int get coins => _p.getInt('coins_$user') ?? 0;
  static set coins(int v) => _p.setInt('coins_$user', v);
  static List<String> get bought => _p.getStringList('inv_$user') ?? [];
  static set bought(List<String> v) => _p.setStringList('inv_$user', v);
}
