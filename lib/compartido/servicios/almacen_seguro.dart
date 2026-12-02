import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DatosAuthSeguros extends GotrueAsyncStorage {
  const DatosAuthSeguros(this._seguro, this._anterior, this.espacio);
  final FlutterSecureStorage _seguro;
  final GotrueAsyncStorage _anterior;
  final String espacio;

  String _clave(String key) => '$espacio:$key';

  @override
  Future<String?> getItem({required String key}) async {
    final actual = await _seguro.read(key: _clave(key));
    final anterior = await _anterior.getItem(key: key);
    if (anterior == null) return actual;
    if (actual == null) await setItem(key: key, value: anterior);
    if (await _seguro.read(key: _clave(key)) != (actual ?? anterior)) {
      throw StateError('No se pudo verificar el almacenamiento seguro.');
    }
    await _anterior.removeItem(key: key);
    return actual ?? anterior;
  }

  @override
  Future<void> setItem({required String key, required String value}) =>
      _seguro.write(key: _clave(key), value: value);

  @override
  Future<void> removeItem({required String key}) async {
    await _anterior.removeItem(key: key);
    await _seguro.delete(key: _clave(key));
  }
}

class SesionSegura extends LocalStorage {
  const SesionSegura(this._datos, this._clave);
  final DatosAuthSeguros _datos;
  final String _clave;

  @override
  Future<void> initialize() async {}
  @override
  Future<String?> accessToken() => _datos.getItem(key: _clave);
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<void> persistSession(String persistSessionString) =>
      _datos.setItem(key: _clave, value: persistSessionString);
  @override
  Future<void> removePersistedSession() => _datos.removeItem(key: _clave);
}
