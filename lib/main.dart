import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'compartido/servicios/almacen_sesion.dart';
import 'compartido/servicios/almacen_seguro.dart';
import 'compartido/servicios/servicio_autenticacion.dart';
import 'compartido/widgets/cristal_app.dart';
import 'compartido/widgets/estado_operacion.dart';
import 'modulos/autenticacion/control_acceso.dart';
import 'modulos/autenticacion/pantalla_login.dart';
import 'modulos/inicio/pantalla_bienvenida.dart';
import 'nucleo/tema_app.dart';

void main() => iniciarApp(RolPerfil.cliente);

void iniciarApp(RolPerfil variante) {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      appFlavor != variante.name) {
    runApp(
      TarponMX(
        variante: variante,
        errorInicio: 'Usa el flavor ${variante.name} con su punto de entrada.',
      ),
    );
    return;
  }
  const url = String.fromEnvironment('SUPABASE_URL');
  const clave = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  const retornoWeb = String.fromEnvironment('SUPABASE_AUTH_REDIRECT_URL');
  const prefijoPublicable = 'sb_publishable_';
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      !clave.startsWith(prefijoPublicable) ||
      clave.length == prefijoPublicable.length) {
    runApp(TarponMX(variante: variante));
    return;
  }

  runApp(
    TarponMX(
      variante: variante,
      inicializacion: _inicializar(url, clave, uri, retornoWeb, variante),
      conectarDatos: true,
      animarFondo: true,
    ),
  );
}

Future<ServicioAutenticacion> _inicializar(
  String url,
  String clave,
  Uri uri,
  String retornoWeb,
  RolPerfil variante,
) async {
  final esMovil =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  final admin = variante == RolPerfil.admin;
  const retornoWebAdmin = String.fromEnvironment(
    'SUPABASE_ADMIN_AUTH_REDIRECT_URL',
  );
  final retorno = admin ? retornoWebAdmin : retornoWeb;
  final destino = esMovil
      ? (admin
            ? 'tharponmx-admin://auth/callback'
            : 'tharponmx://auth/callback')
      : (retorno.isEmpty ? null : retorno);
  final claveAnterior = 'sb-${uri.host.split('.').first}-auth-token';
  final claveSesion = admin ? '$claveAnterior-admin-v2' : '$claveAnterior-v2';
  final preferencias = SharedPreferencesGotrueAsyncStorage();
  final seguro = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? DatosAuthSeguros(
          const FlutterSecureStorage(),
          preferencias,
          'tharpon:${variante.name}:${uri.host}',
        )
      : null;
  final almacen = AlmacenSesion(
    seguro == null
        ? SharedPreferencesLocalStorage(persistSessionKey: claveSesion)
        : SesionSegura(seguro, claveSesion),
    anterior: admin
        ? null
        : SharedPreferencesLocalStorage(persistSessionKey: claveAnterior),
  );
  final callback = destino == null ? null : Uri.parse(destino);
  final supabase = await Supabase.initialize(
    url: url,
    publishableKey: clave,
    authOptions: FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
      localStorage: almacen,
      pkceAsyncStorage: AlmacenVerificadorPkce(
        seguro ?? preferencias,
        almacen,
        prefijo: admin ? 'admin-' : '',
      ),
      detectSessionInUriPredicate: (enlace) {
        if (callback != null &&
            (enlace.scheme != callback.scheme ||
                enlace.authority != callback.authority ||
                enlace.path != callback.path)) {
          return false;
        }
        final query = enlace.queryParameters;
        final fragmento = Uri.splitQueryString(enlace.fragment);
        if (query.containsKey('access_token') ||
            fragmento.containsKey('access_token')) {
          return false;
        }
        return query.containsKey('code') ||
            query.containsKey('error') ||
            fragmento.containsKey('error');
      },
    ),
  );
  return ServicioAutenticacion(
    supabase.client,
    redireccion: destino,
    almacen: almacen,
  );
}

class TarponMX extends StatelessWidget {
  const TarponMX({
    super.key,
    this.variante = RolPerfil.cliente,
    this.servicio,
    this.errorInicio,
    this.inicializacion,
    this.conectarDatos = false,
    this.animarFondo = false,
  });

  final RolPerfil variante;
  final ServicioAutenticacion? servicio;
  final String? errorInicio;
  final Future<ServicioAutenticacion>? inicializacion;
  final bool conectarDatos;
  final bool animarFondo;

  @override
  Widget build(BuildContext context) {
    final autenticacion = servicio;
    return MaterialApp(
      title: variante == RolPerfil.admin ? 'Tharpon MX Admin' : 'Tharpon MX',
      debugShowCheckedModeBanner: false,
      theme: TemaApp.oscuro,
      darkTheme: TemaApp.oscuro,
      highContrastDarkTheme: TemaApp.oscuroAltoContraste,
      themeMode: ThemeMode.dark,
      builder: (_, child) => FondoCristal(animar: animarFondo, child: child!),
      home: inicializacion != null
          ? FutureBuilder<ServicioAutenticacion>(
              future: inicializacion,
              builder: (context, resultado) {
                return TransicionEstado(
                  child: switch (resultado) {
                    AsyncSnapshot(hasError: true) => const PantallaEstadoAcceso(
                      mensaje: 'No se pudo iniciar la autenticación. Reinicia la aplicación.',
                    ),
                    AsyncSnapshot(data: final servicio?) => ControlAcceso(
                      variante: variante,
                      servicio: servicio,
                      cliente: conectarDatos ? Supabase.instance.client : null,
                    ),
                    _ => PantallaBienvenida(admin: variante == RolPerfil.admin),
                  },
                );
              },
            )
          : autenticacion == null
          ? PantallaEstadoAcceso(
              mensaje: errorInicio ?? 'Configura SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY para continuar.',
            )
          : ControlAcceso(servicio: autenticacion, variante: variante),
    );
  }
}
