import 'package:flutter/material.dart';

import 'controller.dart';
import 'env.dart';
import 'repository.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // モックは端末内に保存する（実際のサーバーには接続しない）。本番はここで本番用のリポジトリに差し替える
  final c = AppController(LocalRepository());
  await c.init();
  runApp(StagePassApp(c: c));
}

class StagePassApp extends StatelessWidget {
  const StagePassApp({super.key, required this.c});
  final AppController c;

  static const accent = Color(0xFF7B5CFF);
  static const ink = Color(0xFF14121C);

  ThemeData _theme(Brightness b) {
    final light = b == Brightness.light;
    final surface = light ? Colors.white : const Color(0xFF1A1724);
    final line = light ? const Color(0xFFE5E3EE) : const Color(0xFF2E2A3C);
    final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: b).copyWith(
      primary: accent,
      onPrimary: Colors.white,
      surface: surface,
      surfaceTint: Colors.transparent,
      surfaceContainerHighest: light ? const Color(0xFFF3F2F8) : const Color(0xFF221E2E),
      outlineVariant: line,
    );
    final r12 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      scaffoldBackgroundColor: light ? const Color(0xFFF3F2F8) : const Color(0xFF0E0C14),
      dividerColor: line,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: light ? ink : Colors.white),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: line)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(44, 50), shape: r12, textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 46),
          shape: r12,
          side: BorderSide(color: line),
          foregroundColor: light ? ink : Colors.white,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: accent, textStyle: const TextStyle(fontWeight: FontWeight.w700))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: accent, width: 2)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: light ? const Color(0xFFF3F2F8) : const Color(0xFF221E2E),
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: .14),
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (st) => TextStyle(
              fontSize: 11,
              fontWeight: st.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
              color: st.contains(WidgetState.selected) ? accent : Colors.grey),
        ),
        iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(color: st.contains(WidgetState.selected) ? accent : Colors.grey)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(backgroundColor: surface, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Env.isMock ? 'STAGEPASS（モック）' : 'STAGEPASS',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: Shell(c: c),
    );
  }
}
