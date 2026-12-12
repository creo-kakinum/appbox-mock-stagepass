import 'dart:async';

import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../env.dart';
import '../models.dart';
import 'admin.dart';
import 'common.dart';
import 'fan.dart';
import 'panel.dart';

const _ink = Color(0xFF14121C);
const _accent = Color(0xFF7B5CFF);

/// 全体の枠。モックでは「モック版」表示と、ファンアプリ／管理Web／操作パネルの切替を持つ。
/// 広い画面（PC）では3つを横に並べる。本番ビルド（APP_ENV=prod）ではこれらを含めない。
class Shell extends StatefulWidget {
  const Shell({super.key, required this.c});
  final AppController c;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int view = 0;
  Notice? banner;
  Timer? _t;

  static const target = String.fromEnvironment('APP_TARGET', defaultValue: 'fan');

  @override
  void initState() {
    super.initState();
    widget.c.toast.addListener(_onToast);
    widget.c.push.addListener(_onPush);
  }

  @override
  void dispose() {
    widget.c.toast.removeListener(_onToast);
    widget.c.push.removeListener(_onPush);
    _t?.cancel();
    super.dispose();
  }

  void _onToast() {
    final t = widget.c.toast.value;
    if (t == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 3)));
    widget.c.toast.value = null;
  }

  void _onPush() {
    final n = widget.c.push.value;
    if (n == null || !mounted) return;
    setState(() => banner = n);
    _t?.cancel();
    _t = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => banner = null);
    });
  }

  void _tapBanner() {
    final n = banner;
    if (n == null) return;
    final c = widget.c;
    c.readNotice(n.id);
    // 通知の種類に合わせて開く画面を変える
    var tab = 0;
    if (n.kind == 'goods') tab = 2;
    if (n.kind == 'attend') tab = 3;
    if (n.kind == 'remind') tab = 1;
    c.openTab(tab);
    setState(() {
      banner = null;
      view = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final wide = MediaQuery.of(context).size.width >= 1180;
    Widget body;
    if (!Env.isMock) {
      body = target == 'admin' ? AdminApp(c: c) : FanApp(c: c);
    } else if (wide) {
      body = Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
          child: _Pane(
            label: 'ファンアプリ（スマホ）',
            icon: Icons.phone_iphone,
            child: SizedBox(width: 400, child: _PhoneFrame(child: _withBanner(FanApp(c: c)))),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
            child: _Pane(
              label: '管理Web（事務所・劇団・物販スタッフ）',
              icon: Icons.space_dashboard_outlined,
              child: ClipRRect(borderRadius: BorderRadius.circular(16), child: AdminApp(c: c)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 16, 16),
          child: _Pane(label: '操作パネル（モックのみ）', icon: Icons.tune, child: SizedBox(width: 340, child: ScenarioPanel(c: c))),
        ),
      ]);
    } else {
      body = IndexedStack(index: view, children: [_withBanner(FanApp(c: c)), AdminApp(c: c), ScenarioPanel(c: c)]);
    }
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          if (Env.isMock) _MockBar(c: c),
          if (Env.isMock && !wide) _ModeTabs(index: view, onChanged: (i) => setState(() => view = i)),
          Expanded(child: body),
        ]),
      ),
    );
  }

  /// ファンアプリの上に、端末のプッシュ通知のようなバナーを重ねる
  Widget _withBanner(Widget child) {
    final c = widget.c;
    return Stack(children: [
      Positioned.fill(child: child),
      AnimatedPositioned(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        left: 8,
        right: 8,
        top: banner == null ? -160 : 8,
        child: banner == null ? const SizedBox.shrink() : _PushCard(n: banner!, c: c, onTap: _tapBanner),
      ),
    ]);
  }
}

class _Pane extends StatelessWidget {
  const _Pane({required this.label, required this.icon, required this.child});
  final String label;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.grey)),
        ]),
      ),
      Expanded(child: child),
    ]);
  }
}

class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0A10),
        borderRadius: BorderRadius.circular(44),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 30, offset: Offset(0, 16))],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(34), child: child),
    );
  }
}

class _MockBar extends StatelessWidget {
  const _MockBar({required this.c});
  final AppController c;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Container(
        width: double.infinity,
        color: _ink,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(6)),
            child: const Text('モック版', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('架空の団体・架空データのみ・実在の個人情報は入力禁止',
                style: TextStyle(color: Colors.white70, fontSize: 11), overflow: TextOverflow.ellipsis),
          ),
          if (c.s.atVenue != null) ...[
            const Icon(Icons.place, size: 13, color: Color(0xFFFFC857)),
            const SizedBox(width: 2),
            const Text('会場', style: TextStyle(color: Color(0xFFFFC857), fontSize: 11, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
          ],
          Text('現在 ${fmtDateTime(c.s.now)}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

/// ファンアプリ／管理Web／操作パネルの切替（狭い画面のみ）
class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    const icons = [Icons.phone_iphone, Icons.space_dashboard_outlined, Icons.tune];
    const labels = ['ファンアプリ', '管理Web', '操作パネル'];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: dark ? const Color(0xFF221E2E) : const Color(0xFFE5E3EE), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 38,
                decoration: BoxDecoration(
                  color: index == i ? (dark ? const Color(0xFF353046) : Colors.white) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: index == i ? const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))] : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icons[i], size: 16, color: index == i ? _accent : Colors.grey),
                    const SizedBox(width: 6),
                    Text(labels[i],
                        style: TextStyle(fontSize: 13, fontWeight: index == i ? FontWeight.w700 : FontWeight.w500, color: index == i ? null : Colors.grey)),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _PushCard extends StatelessWidget {
  const _PushCard({required this.n, required this.c, required this.onTap});
  final Notice n;
  final AppController c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = n.tenantId == null ? _accent : tenantColor(c.s, n.tenantId!);
    return Material(
      elevation: 10,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(18),
      color: Theme.of(context).colorScheme.surface,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [_accent, Color(0xFFFF4F8B)]), borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.confirmation_number, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('STAGEPASS', style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 6),
                  if (n.tenantId != null)
                    Flexible(
                      child: Text(tenantById(c.s, n.tenantId!).name,
                          style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                    ),
                  const Spacer(),
                  const Text('今', style: TextStyle(fontSize: 11, color: Colors.grey)),
                ]),
                const SizedBox(height: 2),
                Text(n.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                Text(n.body, style: const TextStyle(fontSize: 12.5), maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
