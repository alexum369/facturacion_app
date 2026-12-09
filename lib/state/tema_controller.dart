import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Modo claro / oscuro / sistema, guardado en el teléfono (punto extra).
class TemaController extends ChangeNotifier {
  static const _clave = 'tema';
  ThemeMode modo = ThemeMode.system;

  Future<void> cargar() async {
    final p = await SharedPreferences.getInstance();
    modo = ThemeMode.values[p.getInt(_clave) ?? ThemeMode.system.index];
    notifyListeners();
  }

  Future<void> cambiar(ThemeMode nuevo) async {
    modo = nuevo;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt(_clave, nuevo.index);
  }
}
