import 'package:flutter/material.dart';

import '../../compartido/servicios/servicio_autenticacion.dart';
import '../../compartido/servicios/repositorio_cliente.dart';
import '../../compartido/widgets/contenido_cliente.dart';
import '../../compartido/widgets/controles_app.dart';
import '../../compartido/widgets/dialogo_cierre_sesion.dart';
import '../capturas/pantalla_capturas.dart';
import '../../compartido/widgets/portada_modulo.dart';

class PantallaPerfil extends StatelessWidget {
  const PantallaPerfil({super.key, this.perfil, this.cerrarSesion, this.repo});
  final PerfilAutenticado? perfil;
  final Future<void> Function()? cerrarSesion;
  final RepositorioCliente? repo;

  Widget _salir(BuildContext context, Future<void> Function() salir) =>
      OutlinedButton(
        onPressed: () => confirmarCierreSesion(
          context,
          salir,
          detalle: perfil?.rol == RolPerfil.admin
              ? null
              : 'Tus capturas y notas se conservarán.',
        ),
        child: const Text('Cerrar sesión'),
      );

  @override
  Widget build(BuildContext context) {
    final repo = this.repo;
    final salir = cerrarSesion;
    return pantallaCliente(
      'Perfil',
      repo == null
          ? ListaCliente(
              children: [
                PortadaModulo(
                  titulo: perfil?.rol == RolPerfil.admin
                      ? 'Perfil administrativo'
                      : 'Perfil del Usuario',
                  icono: perfil?.rol == RolPerfil.admin
                      ? Icons.admin_panel_settings_outlined
                      : Icons.person_outline,
                ),
                if (perfil case final perfil?)
                  FichaCliente(
                    titulo: perfil.nombre,
                    subtitulo: perfil.rol == RolPerfil.admin
                        ? 'Administrador'
                        : 'Cliente',
                    icono: Icons.badge_outlined,
                  ),
                if (salir != null) _salir(context, salir),
              ],
            )
          : ConsultaCliente<FilaCliente>(
              cargar: repo.perfil,
              cabecera: salir == null ? null : _salir(context, salir),
              builder: (context, fila, recargar) {
                final avatar = fila['avatar_path'] as String?;
                return ListaCliente(
                  actualizar: recargar,
                  children: [
                    if (perfil?.rol == RolPerfil.admin)
                      const PortadaModulo(
                        titulo: 'Perfil administrativo',
                        icono: Icons.admin_panel_settings_outlined,
                      ),
                    TarjetaApp(
                      degradado: const LinearGradient(
                        colors: [Color(0x73526c73), Color(0x22202528)],
                      ),
                      child: Column(
                        spacing: 10,
                        children: [
                          ClipOval(
                            child: SizedBox.square(
                              dimension: 76,
                              child: avatar == null || avatar.isEmpty
                                  ? const ColoredBox(
                                      color: Color(0x403d5b61),
                                      child: Icon(
                                        Icons.person_outline,
                                        size: 36,
                                      ),
                                    )
                                  : FotoCliente(
                                      repo: repo,
                                      ruta: avatar,
                                      personal: true,
                                    ),
                            ),
                          ),
                          Text(
                            dato(fila, 'nombre').isEmpty
                                ? 'Sin nombre'
                                : dato(fila, 'nombre'),
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          if (repo.correo case final correo?
                              when correo.isNotEmpty)
                            Text(correo, textAlign: TextAlign.center),
                          Text(
                            fila['rol'] == 'admin'
                                ? 'Administrador'
                                : 'Cliente',
                          ),
                        ],
                      ),
                    ),
                    BotonSecundario(
                      texto: 'Editar perfil',
                      alPulsar: () async {
                        final cambio = await abrirCliente<bool>(
                          context,
                          EditorCliente(
                            titulo: 'Editar perfil',
                            foto: true,
                            campos: [
                              campoCliente(
                                'Nombre',
                                inicial: dato(fila, 'nombre'),
                                requerido: true,
                              ),
                            ],
                            complemento: Text(repo.correo ?? ''),
                            guardar: (campos, foto, alTransferir) {
                              if (campos[0].runes.length > 120) {
                                throw const FormatException(
                                  'Usa hasta 120 caracteres.',
                                );
                              }
                              return repo.guardarPerfil(
                                campos[0],
                                foto: foto,
                                anterior: avatar,
                                alTransferir: alTransferir,
                              );
                            },
                          ),
                        );
                        if (context.mounted && cambio == true) recargar();
                      },
                    ),
                    if (perfil?.rol != RolPerfil.admin) ...[
                      const EncabezadoApp(titulo: 'Bitácora personal'),
                      FichaCliente(
                        titulo: 'Mis capturas',
                        icono: Icons.set_meal_outlined,
                        alAbrir: () => abrirCliente<void>(
                          context,
                          PantallaCapturas(repo: repo),
                        ),
                      ),
                      FichaCliente(
                        titulo: 'Notas personales',
                        icono: Icons.notes_outlined,
                        alAbrir: () => abrirCliente<void>(
                          context,
                          PantallaArchivo(
                            repo: repo,
                            tipo: ArchivoCliente.notas,
                          ),
                        ),
                      ),
                      FichaCliente(
                        titulo: 'Mis reportes',
                        icono: Icons.flag_outlined,
                        alAbrir: () => abrirCliente<void>(
                          context,
                          PantallaArchivo(
                            repo: repo,
                            tipo: ArchivoCliente.reportes,
                          ),
                        ),
                      ),
                    ],
                    if (salir != null) _salir(context, salir),
                  ],
                );
              },
            ),
    );
  }
}
