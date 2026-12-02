import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarpon_mx/compartido/servicios/almacen_seguro.dart';

class _Anterior extends GotrueAsyncStorage {
  final valores = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => valores[key];
  @override
  Future<void> removeItem({required String key}) async => valores.remove(key);
  @override
  Future<void> setItem({required String key, required String value}) async =>
      valores[key] = value;
}

void main() {
  test('Migra una sesión y PKCE, aísla sabores y elimina al cerrar', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const seguro = FlutterSecureStorage();
    final anterior = _Anterior()
      ..valores.addAll({
        'sesion': 'sesion-sintetica',
        'pkce': 'pkce-sintetico',
      });
    final cliente = DatosAuthSeguros(seguro, anterior, 'cliente');
    final admin = DatosAuthSeguros(seguro, anterior, 'admin');
    final sesion = SesionSegura(cliente, 'sesion');
    expect(await sesion.accessToken(), 'sesion-sintetica');
    expect(await cliente.getItem(key: 'pkce'), 'pkce-sintetico');
    expect(anterior.valores, isEmpty);
    expect(await admin.getItem(key: 'sesion'), isNull);
    await sesion.removePersistedSession();
    await cliente.removeItem(key: 'pkce');
    expect(await sesion.hasAccessToken(), isFalse);
    expect(await cliente.getItem(key: 'pkce'), isNull);
  });
}
