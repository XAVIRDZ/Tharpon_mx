import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colores_app.dart';
import 'medidas_app.dart';

abstract final class TemaApp {
  static const barraSistema = SystemUiOverlayStyle.light;
  static const familia = 'Inter';
  static const superficieCristal = Color(0x9426282c);
  static const panelCristal = Color(0xe226282c);
  static const campoCristal = Color(0x8925282b);
  static const bordeCristal = Color(0x40ffffff);
  static const formaCristal = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(MedidasApp.radioDialogo)),
    side: BorderSide(color: bordeCristal),
  );

  static const tipografia = TextTheme(
    displaySmall: TextStyle(fontSize: 38, fontWeight: FontWeight.w700),
    headlineMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
    headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
    titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    titleSmall: TextStyle(
      fontFamily: familia,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    ),
    bodyMedium: TextStyle(fontSize: 14),
    bodySmall: TextStyle(fontSize: 13, color: ColoresApp.textoSecundario),
    labelMedium: TextStyle(fontSize: 12, color: ColoresApp.etiqueta),
  );

  static final oscuro = ThemeData(
    fontFamily: familia,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: ColoresApp.accion,
      onPrimary: ColoresApp.tarjeta,
      secondary: ColoresApp.etiqueta,
      onSecondary: ColoresApp.tarjeta,
      surface: ColoresApp.fondo,
      onSurface: ColoresApp.textoPrincipal,
      onSurfaceVariant: ColoresApp.textoSecundario,
      surfaceContainer: ColoresApp.superficie,
      surfaceContainerHigh: ColoresApp.seleccionado,
      outline: ColoresApp.bordeAcceso,
      outlineVariant: ColoresApp.borde,
      error: ColoresApp.error,
      onError: ColoresApp.tarjeta,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: panelCristal,
    splashColor: const Color(0x28ffffff),
    highlightColor: const Color(0x14ffffff),
    focusColor: const Color(0x50ffffff),
    textTheme: tipografia,
    iconTheme: const IconThemeData(
      color: ColoresApp.etiqueta,
      size: MedidasApp.icono,
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.transparent,
      foregroundColor: ColoresApp.textoPrincipal,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: barraSistema,
    ),
    cardTheme: const CardThemeData(
      color: superficieCristal,
      elevation: MedidasApp.elevacionTarjeta,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: bordeCristal),
        borderRadius: BorderRadius.all(
          Radius.circular(MedidasApp.radioTarjeta),
        ),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: panelCristal,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black87,
      elevation: 12,
      shape: formaCristal,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: panelCristal,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black87,
      elevation: 12,
      shape: formaCristal,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: panelCristal,
      shape: formaCristal,
      elevation: 10,
      contentTextStyle: TextStyle(color: ColoresApp.textoPrincipal),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: panelCristal,
      modalBackgroundColor: panelCristal,
      surfaceTintColor: Colors.transparent,
      shape: formaCristal,
      elevation: 12,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: panelCristal,
      indicatorColor: Color(0x40ffffff),
      surfaceTintColor: Colors.transparent,
      elevation: 8,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: panelCristal,
      selectedItemColor: ColoresApp.textoPrincipal,
      unselectedItemColor: ColoresApp.textoSecundario,
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: campoCristal,
      selectedColor: Color(0xff515258),
      side: BorderSide(color: bordeCristal),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ColoresApp.accion,
      linearTrackColor: Color(0xff525359),
      circularTrackColor: Color(0xff525359),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: campoCristal,
      hintStyle: tipografia.bodySmall,
      labelStyle: tipografia.bodySmall,
      errorStyle: const TextStyle(color: ColoresApp.error),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: MedidasApp.medio,
        vertical: MedidasApp.normal,
      ),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(MedidasApp.radioControl),
        ),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(MedidasApp.radioControl),
        ),
        borderSide: BorderSide(color: Color(0xff858589)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        side: const BorderSide(color: bordeCristal),
        disabledBackgroundColor: ColoresApp.borde,
        disabledForegroundColor: ColoresApp.textoSecundario,
        minimumSize: const Size(0, MedidasApp.altoAccionPrincipal),
        animationDuration: MovimientoApp.pulsacion,
        textStyle: tipografia.titleSmall,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(MedidasApp.radioControl),
          ),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ColoresApp.textoPrincipal,
        minimumSize: const Size(0, MedidasApp.altoControl),
        animationDuration: MovimientoApp.pulsacion,
        textStyle: tipografia.titleSmall,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(MedidasApp.radioSecundario),
          ),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: campoCristal,
        foregroundColor: ColoresApp.textoPrincipal,
        minimumSize: const Size(0, MedidasApp.altoControl),
        side: const BorderSide(color: Color(0xff858589)),
        shape: formaCristal,
      ),
    ),
  );

  static final oscuroAltoContraste = oscuro.copyWith(
    cardTheme: oscuro.cardTheme.copyWith(color: ColoresApp.tarjeta),
    appBarTheme: oscuro.appBarTheme.copyWith(
      backgroundColor: ColoresApp.tarjeta,
    ),
    popupMenuTheme: oscuro.popupMenuTheme.copyWith(color: ColoresApp.tarjeta),
    dialogTheme: oscuro.dialogTheme.copyWith(
      backgroundColor: ColoresApp.tarjeta,
    ),
    inputDecorationTheme: oscuro.inputDecorationTheme.copyWith(
      fillColor: ColoresApp.tarjeta,
    ),
  );
}
