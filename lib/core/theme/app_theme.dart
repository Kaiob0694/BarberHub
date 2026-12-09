import 'package:flutter/material.dart';

class AppColors {
  static const Color fundo = Color(0xFF0E0E10);
  static const Color superficie = Color(0xFF17171A);
  static const Color superficie2 = Color(0xFF1F1F24);
  static const Color borda = Color(0xFF2C2C33);
  static const Color texto = Color(0xFFF2F2F3);
  static const Color suave = Color(0xFF9A9AA5);
  static const Color destaque = Color(0xFFD4A24C);
  static const Color textoSobreDestaque = Color(0xFF1A1405);
  static const Color erro = Color(0xFFE5604F);
  static const Color sucesso = Color(0xFF4FBF8B);

  // Efeito "vidro" do login (branco com transparência)
  static const Color vidro = Color(0x12FFFFFF);
  static const Color vidroBorda = Color(0x24FFFFFF);
  static const Color campo = Color(0x0FFFFFFF);
}

class AppTheme {
  static final ThemeData recepcao = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFFF8F6F2),
    colorScheme: const ColorScheme.light(
      primary: Color(0xFF82491F),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFF3E3D1),
      onPrimaryContainer: Color(0xFF59300F),
      surface: Colors.white,
      onSurface: Color(0xFF27221D),
      onSurfaceVariant: Color(0xFF655D53),
      outline: Color(0xFF82766A),
      outlineVariant: Color(0xFFE6DED4),
      error: Color(0xFFA02C23),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF27221D),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
    ),
  );

  static ThemeData get escuro {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.fundo,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.destaque,
        onPrimary: AppColors.textoSobreDestaque,
        surface: AppColors.superficie,
        error: AppColors.erro,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.superficie,
        foregroundColor: AppColors.texto,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.superficie,
        indicatorColor: AppColors.superficie2,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.destaque,
          foregroundColor: AppColors.textoSobreDestaque,
          disabledBackgroundColor: AppColors.superficie2,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.texto,
          side: const BorderSide(color: AppColors.borda),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.destaque),
      ),
    );
  }
}
