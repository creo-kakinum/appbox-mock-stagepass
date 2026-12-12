import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';

Color tenantColor(AppState s, String id) => Color(tenantById(s, id).color);

const rankColors = [Color(0xFFB0794A), Color(0xFF9AA4B2), Color(0xFFE2B33C), Color(0xFF8FD3F4)];

IconData productIcon(String k) {
  switch (k) {
    case 'shirt':
      return Icons.checkroom;
    case 'towel':
      return Icons.dry_cleaning;
    case 'light':
      return Icons.flashlight_on;
    case 'photo':
      return Icons.photo_library_outlined;
    case 'book':
      return Icons.menu_book;
    case 'badge':
      return Icons.local_activity_outlined;
    case 'cd':
      return Icons.album;
    case 'bag':
      return Icons.shopping_bag_outlined;
  }
  return Icons.redeem;
}

IconData kindIcon(String kind) {
  switch (kind) {
    case 'アイドル':
      return Icons.auto_awesome;
    case '劇団':
      return Icons.theater_comedy;
    case 'バンド':
      return Icons.music_note;
  }
  return Icons.speaker;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.filled = false});
  final String text;
  final Color? color;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? c : c.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: filled ? Colors.white : c)),
    );
  }
}

/// 団体のロゴ代わりの丸アイコン（架空団体なので画像は使わない）
class TenantMark extends StatelessWidget {
  const TenantMark({super.key, required this.t, this.size = 40});
  final Tenant t;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = Color(t.color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [c, Color.lerp(c, Colors.black, .35)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Icon(kindIcon(t.kind), color: Colors.white, size: size * .5),
    );
  }
}

/// 処理中の演出（決済・読み取りなど。実際の処理はしない）
Future<void> showProgress(BuildContext context, String label, {int ms = 1200}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(children: [
          const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
      ),
    ),
  );
  await Future<void>.delayed(Duration(milliseconds: ms));
  if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
}

Future<bool> confirm(BuildContext context, String title, String body, {String ok = 'OK'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('やめる')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
      ],
    ),
  );
  return r ?? false;
}

/// QRを読み取るカメラ画面のモック。選んだ読み取り対象を返す
Future<String?> showScanner(BuildContext context, String title, List<MapEntry<String, String>> targets) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 340,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            height: 170,
            decoration: BoxDecoration(color: const Color(0xFF0B0A10), borderRadius: BorderRadius.circular(14)),
            child: Stack(alignment: Alignment.center, children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(border: Border.all(color: Colors.white70, width: 2), borderRadius: BorderRadius.circular(12)),
              ),
              const _ScanLine(),
              const Positioned(bottom: 10, child: Text('カメラ（モック）', style: TextStyle(color: Colors.white54, fontSize: 11))),
            ]),
          ),
          const SizedBox(height: 12),
          const Text('読み取る画面を選んでください', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 6),
          for (final t in targets)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: OutlinedButton(onPressed: () => Navigator.pop(ctx, t.key), child: Text(t.value, textAlign: TextAlign.center)),
            ),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('閉じる'))],
    ),
  );
}

class _ScanLine extends StatefulWidget {
  const _ScanLine();
  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: a,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, -55 + 110 * a.value),
        child: Container(width: 130, height: 2, color: const Color(0xFFFF4F8B)),
      ),
    );
  }
}

/// 数値を大きく見せるカード（管理Webのダッシュボード用）
class Kpi extends StatelessWidget {
  const Kpi({super.key, required this.label, required this.value, this.sub, this.color});
  final String label;
  final String value;
  final String? sub;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color)),
          ),
          if (sub != null) Text(sub!, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
      ),
    );
  }
}

/// 横棒（割合）
class Bar extends StatelessWidget {
  const Bar({super.key, required this.ratio, required this.color, this.height = 8});
  final double ratio;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) {
    final double r = ratio.isNaN ? 0.0 : ratio.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          Positioned.fill(child: Container(color: color.withValues(alpha: .15))),
          FractionallySizedBox(widthFactor: r, child: Container(color: color)),
        ]),
      ),
    );
  }
}
