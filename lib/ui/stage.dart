import 'dart:math' as math;

import 'package:flutter/material.dart';

/// ファンアプリのデザイン（劇場の夜とスポットライト、紙のチケット半券）
class St {
  static const night = Color(0xFF150D29); // 開演前の客席の暗さ
  static const velvet = Color(0xFF201640); // 緞帳
  static const velvet2 = Color(0xFF2B1F52);
  static const line = Color(0xFF3B2E68);
  static const spot = Color(0xFFFFC14D); // スポットライト
  static const paper = Color(0xFFF7EFDF); // チケットの紙
  static const paperInk = Color(0xFF2B1D14);
  static const paperSub = Color(0xFF8A7A66);
  static const text = Color(0xFFF4EFFF);
  static const sub = Color(0xFFA99DCC);
  static const ok = Color(0xFF5BD69A);
  static const warn = Color(0xFFFF8A5B);

  static const tab = [FontFeature.tabularFigures()];

  static ThemeData theme() {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
    return base.copyWith(
      scaffoldBackgroundColor: night,
      colorScheme: const ColorScheme.dark(
        primary: spot,
        onPrimary: paperInk,
        secondary: spot,
        surface: velvet,
        onSurface: text,
        surfaceContainerHighest: velvet2,
        outlineVariant: line,
      ),
      dividerColor: line,
      textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
      appBarTheme: const AppBarTheme(
        backgroundColor: night,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: text,
        titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: text),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: spot,
          foregroundColor: paperInk,
          disabledBackgroundColor: velvet2,
          disabledForegroundColor: sub,
          minimumSize: const Size(44, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(44, 48),
          side: const BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: spot, textStyle: const TextStyle(fontWeight: FontWeight.w700))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: velvet,
        labelStyle: const TextStyle(color: sub),
        hintStyle: const TextStyle(color: sub),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: spot, width: 2)),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? spot : Colors.transparent),
        checkColor: const WidgetStatePropertyAll(paperInk),
        side: const BorderSide(color: sub, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? paperInk : sub),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? spot : velvet2),
      ),
      dialogTheme: DialogThemeData(backgroundColor: velvet, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: velvet, surfaceTintColor: Colors.transparent, dragHandleColor: line),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: paper,
        contentTextStyle: const TextStyle(color: paperInk, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: spot),
    );
  }
}

/// 見出し（ラベルを重ねず、文字の大きさと太さで区切る）
class StHead extends StatelessWidget {
  const StHead(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 26, 0, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: .2))),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: St.spot)),
          ),
      ]),
    );
  }
}

/// 緞帳色のパネル
class Velvet extends StatelessWidget {
  const Velvet({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.glow, this.margin = const EdgeInsets.only(bottom: 12)});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;
  final Color? glow; // 上辺にかすかに差す照明の色
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: St.velvet,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: St.line.withValues(alpha: .7)),
              gradient: glow == null
                  ? null
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [glow!.withValues(alpha: .16), St.velvet.withValues(alpha: 0)],
                      stops: const [0, .6],
                    ),
            ),
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- チケット半券

/// 半券の形：ミシン目の位置の上下に半円の切り欠き
class StubClipper extends CustomClipper<Path> {
  const StubClipper(this.cut, {this.vertical = false, this.r = 11});
  final double cut; // ミシン目の位置（横型は x、縦型は y）
  final bool vertical;
  final double r;
  @override
  Path getClip(Size size) {
    final body = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    final holes = Path();
    if (vertical) {
      holes.addOval(Rect.fromCircle(center: Offset(0, cut), radius: r));
      holes.addOval(Rect.fromCircle(center: Offset(size.width, cut), radius: r));
    } else {
      holes.addOval(Rect.fromCircle(center: Offset(cut, 0), radius: r));
      holes.addOval(Rect.fromCircle(center: Offset(cut, size.height), radius: r));
    }
    return Path.combine(PathOperation.difference, body, holes);
  }

  @override
  bool shouldReclip(StubClipper old) => old.cut != cut || old.vertical != vertical;
}

/// ミシン目の点線
class Perforation extends StatelessWidget {
  const Perforation({super.key, this.vertical = true, this.color = const Color(0x552B1D14)});
  final bool vertical;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PerfPainter(vertical, color), size: vertical ? const Size(2, double.infinity) : const Size(double.infinity, 2));
}

class _PerfPainter extends CustomPainter {
  _PerfPainter(this.vertical, this.color);
  final bool vertical;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const dash = 5.0, gap = 5.0;
    final len = vertical ? size.height : size.width;
    for (double d = 14; d < len - 14; d += dash + gap) {
      if (vertical) {
        canvas.drawLine(Offset(size.width / 2, d), Offset(size.width / 2, math.min(d + dash, len - 14)), p);
      } else {
        canvas.drawLine(Offset(d, size.height / 2), Offset(math.min(d + dash, len - 14), size.height / 2), p);
      }
    }
  }

  @override
  bool shouldRepaint(_PerfPainter old) => false;
}

/// 紙の質感（ごく薄い繊維の筋）
class PaperGrain extends CustomPainter {
  const PaperGrain(this.seed);
  final int seed;
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final p = Paint()
      ..color = const Color(0x0F2B1D14)
      ..strokeWidth = .8;
    for (var i = 0; i < 46; i++) {
      final x = r.nextDouble() * size.width;
      final y = r.nextDouble() * size.height;
      canvas.drawLine(Offset(x, y), Offset(x + 6 + r.nextDouble() * 14, y + r.nextDouble() * 2 - 1), p);
    }
  }

  @override
  bool shouldRepaint(PaperGrain old) => false;
}

/// 「入場済」のスタンプ
class Stamp extends StatelessWidget {
  const Stamp({super.key, required this.text, required this.color, this.size = 1});
  final String text;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -.22,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8 * size, vertical: 3 * size),
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: .85), width: 2 * size),
          borderRadius: BorderRadius.circular(6 * size),
        ),
        child: Text(text, style: TextStyle(color: color.withValues(alpha: .85), fontWeight: FontWeight.w900, fontSize: 13 * size, letterSpacing: 2 * size)),
      ),
    );
  }
}

// ---------------------------------------------------------------- 照明の絵（写真の代わり）

/// ステージ照明のビームを描く。投稿の画像や公演のキービジュアルの代わりに使う
class StageLights extends CustomPainter {
  const StageLights({required this.color, this.seed = 1, this.beams = 4});
  final Color color;
  final int seed;
  final int beams;
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, St.night, .78)!, St.night],
        ).createShader(rect),
    );
    for (var i = 0; i < beams; i++) {
      final x = size.width * (.12 + r.nextDouble() * .76);
      final spread = size.width * (.18 + r.nextDouble() * .22);
      final tilt = (r.nextDouble() - .5) * size.width * .5;
      final path = Path()
        ..moveTo(x - 6, 0)
        ..lineTo(x + 6, 0)
        ..lineTo(x + tilt + spread / 2, size.height)
        ..lineTo(x + tilt - spread / 2, size.height)
        ..close();
      final c = i.isEven ? color : Color.lerp(color, St.spot, .55)!;
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c.withValues(alpha: .75), c.withValues(alpha: 0)],
          ).createShader(rect)
          ..blendMode = BlendMode.plus,
      );
    }
    // 床に落ちた光
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2, size.height * .98), width: size.width * .9, height: size.height * .22),
      Paint()
        ..shader = RadialGradient(colors: [color.withValues(alpha: .35), color.withValues(alpha: 0)])
            .createShader(Rect.fromCenter(center: Offset(size.width / 2, size.height), width: size.width, height: size.height * .3)),
    );
  }

  @override
  bool shouldRepaint(StageLights old) => old.color != color || old.seed != seed;
}

/// 頭文字の丸（メンバーのアイコン代わり）
class Initial extends StatelessWidget {
  const Initial({super.key, required this.name, required this.color, this.size = 38});
  final String name;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) {
    final light = color.computeLuminance() > .6;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 12)],
      ),
      child: Text(name.characters.first, style: TextStyle(fontSize: size * .44, fontWeight: FontWeight.w900, color: light ? St.paperInk : Colors.white)),
    );
  }
}

/// 経過時間（たった今／◯分前／◯時間前／日付）
String ago(DateTime at, DateTime now) {
  final d = now.difference(at);
  if (d.inMinutes < 1) return 'たった今';
  if (d.inMinutes < 60) return '${d.inMinutes}分前';
  if (d.inHours < 24) return '${d.inHours}時間前';
  if (d.inDays < 7) return '${d.inDays}日前';
  return '${at.month}/${at.day}';
}
