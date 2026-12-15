import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../env.dart';
import '../models.dart';
import 'admin.dart';
import 'fan.dart';
import 'panel.dart';
import 'stage.dart';

const _bar = Color(0xFF0B0814);
const _accent = Color(0xFFFFC14D);

/// 全体の枠。モックに関係するもの（モック版の表示・ユーザー切替・アプリ／管理Webの切替・シナリオ操作）は
/// 画面のいちばん上の1行にまとめる。本番ビルド（APP_ENV=prod）ではこの行を含めない。
class Shell extends StatefulWidget {
  const Shell({super.key, required this.c});
  final AppController c;

  @override
  State<Shell> createState() => _ShellState();
}

enum Mode { fan, admin, both }

class _ShellState extends State<Shell> {
  final key = GlobalKey<ScaffoldState>();
  Mode view = Mode.fan;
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
      ..showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating, margin: const EdgeInsets.fromLTRB(16, 0, 16, 96), duration: const Duration(seconds: 3)));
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
    const tabs = {'goods': 2, 'attend': 3, 'remind': 0, 'post': 1, 'letter': 4, 'coupon': 4, 'campaign': 0, 'entry': 2, 'member': 4};
    c.openTab(tabs[n.kind] ?? 0);
    setState(() {
      banner = null;
      if (view == Mode.admin) view = Mode.fan;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final w = MediaQuery.of(context).size.width;
    final wide = w >= 1100; // 管理Webと並べられる広さ
    final framed = w >= 600; // スマホ以外（PC・タブレット）はスマホの枠に入れて見せる
    if (!wide && view == Mode.both) view = Mode.fan;
    Widget body;
    if (!Env.isMock) {
      body = target == 'admin' ? AdminApp(c: c) : FanApp(c: c);
    } else if (view == Mode.admin) {
      body = AdminApp(c: c);
    } else if (framed) {
      // 学生アプリのモックと同じく、スマホと同じ縦横比の枠を画面に収まる大きさで中央に置く
      final phone = FittedBox(fit: BoxFit.contain, child: _PhoneFrame(child: _withBanner(FanApp(c: c))));
      body = view == Mode.both
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                color: St.night,
                width: 440,
                padding: const EdgeInsets.all(12),
                child: Center(child: phone),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 20, 16),
                  child: ClipRRect(borderRadius: BorderRadius.circular(16), child: AdminApp(c: c)),
                ),
              ),
            ])
          : Container(
              color: St.night,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(12),
              child: phone,
            );
    } else {
      body = _withBanner(FanApp(c: c));
    }
    return Scaffold(
      key: key,
      endDrawer: Env.isMock
          ? Drawer(
              width: math.min(400.0, w * .92),
              child: SafeArea(child: ScenarioPanel(c: c, onClose: () => key.currentState?.closeEndDrawer())),
            )
          : null,
      body: SafeArea(
        child: Column(children: [
          if (Env.isMock) _MockBar(c: c, view: view, wide: wide, onView: (v) => setState(() => view = v), onScenario: () => key.currentState?.openEndDrawer()),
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

/// いちばん上の1行（モック専用）
class _MockBar extends StatelessWidget {
  const _MockBar({required this.c, required this.view, required this.wide, required this.onView, required this.onScenario});
  final AppController c;
  final Mode view;
  final bool wide;
  final ValueChanged<Mode> onView;
  final VoidCallback onScenario;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final adminMode = view == Mode.admin;
        final who = adminMode ? (c.admin == null ? '未ログイン' : c.admin!.name) : (wide ? s.myName : s.myName.split(' ').last);
        return Container(
          height: 44,
          color: _bar,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
            Expanded(
              child: Row(children: [
            Tooltip(
              message: '架空の団体・架空データのみ。実在の個人情報は入力しないでください',
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(6)),
                child: Text(wide ? 'モック版' : 'モック', style: const TextStyle(color: Color(0xFF2B1D14), fontWeight: FontWeight.w900, fontSize: 11)),
              ),
            ),
            const SizedBox(width: 6),
            // ユーザー切替
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 220 : 96),
              child: PopupMenuButton<String>(
                tooltip: 'ユーザーを切り替える',
                position: PopupMenuPosition.under,
                onSelected: (v) {
                  if (v.startsWith('fan:')) {
                    c.switchUser(v.substring(4));
                    if (view == Mode.admin) onView(Mode.fan);
                  } else if (v.startsWith('adm:')) {
                    c.switchAdmin(v.substring(4));
                    if (view == Mode.fan) onView(Mode.admin);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem<String>(enabled: false, height: 28, child: Text('ファンアプリのユーザー', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
                  for (final p in s.profiles)
                    PopupMenuItem<String>(
                      value: 'fan:${p.id}',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(p.id == s.me ? Icons.radio_button_checked : Icons.radio_button_off, size: 18),
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${p.label}　${p.id}', style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(enabled: false, height: 28, child: Text('管理Webのアカウント', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
                  for (final a in s.accounts)
                    PopupMenuItem<String>(
                      value: 'adm:${a.email}',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(c.admin?.email == a.email ? Icons.radio_button_checked : Icons.radio_button_off, size: 18),
                        title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${a.role}　${a.email}', style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFF221B33), borderRadius: BorderRadius.circular(99)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(adminMode ? Icons.badge_outlined : Icons.person_rounded, size: 15, color: Colors.white70),
                    const SizedBox(width: 4),
                    Flexible(child: Text(who, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))),
                    if (wide) const Icon(Icons.arrow_drop_down, size: 18, color: Colors.white70),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 6),
            // アプリ／管理Webの切替
            _Seg(
              value: view,
              items: [
                const MapEntry(Mode.fan, 'アプリ'),
                const MapEntry(Mode.admin, '管理'),
                if (wide) const MapEntry(Mode.both, '並べる'),
              ],
              onChanged: onView,
            ),
              ]),
            ),
            const SizedBox(width: 6),
            // シナリオ操作（現在時刻つき）
            InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: onScenario,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(border: Border.all(color: const Color(0xFF3B2E68)), borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (s.atVenue != null) const Padding(padding: EdgeInsets.only(right: 2), child: Icon(Icons.place, size: 13, color: _accent)),
                  Text(wide ? fmtDateTime(s.now) : '${s.now.month}/${s.now.day} ${fmtTime(s.now)}',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800, fontFeatures: St.tab)),
                  const SizedBox(width: 4),
                  const Icon(Icons.tune_rounded, size: 16, color: _accent),
                  if (wide) const Text(' シナリオ操作', style: TextStyle(color: _accent, fontSize: 11.5, fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _Seg extends StatelessWidget {
  const _Seg({required this.value, required this.items, required this.onChanged});
  final Mode value;
  final List<MapEntry<Mode, String>> items;
  final ValueChanged<Mode> onChanged;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: const Color(0xFF221B33), borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final e in items)
          GestureDetector(
            onTap: () => onChanged(e.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: value == e.key ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(99)),
              child: Text(e.value,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: value == e.key ? const Color(0xFF14121C) : Colors.white70)),
            ),
          ),
      ]),
    );
  }
}

class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    // 中身は一般的なスマホと同じ 390×800 で描く（枠の外側の大きさは FittedBox で画面に合わせる）
    return Container(
      width: 416,
      height: 826,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(48),
        border: Border.all(color: const Color(0xFF2B2440), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 40, offset: Offset(0, 18))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(38),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(size: const Size(390, 800), padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero),
          child: child,
        ),
      ),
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
    final color = n.tenantId == null ? _accent : Color(tenantById(c.s, n.tenantId!).color);
    return Material(
      elevation: 12,
      shadowColor: Colors.black54,
      borderRadius: BorderRadius.circular(20),
      color: const Color(0xF2F7F4FB),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: St.night, borderRadius: BorderRadius.circular(10)),
              child: Icon(noticeIcon(n.kind), color: _accent, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('STAGEPASS', style: TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 6),
                  if (n.tenantId != null)
                    Flexible(
                      child: Text(tenantById(c.s, n.tenantId!).name,
                          style: TextStyle(fontSize: 11, color: Color.lerp(color, Colors.black, .2), fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
                    ),
                  const Spacer(),
                  const Text('今', style: TextStyle(fontSize: 11, color: Colors.black54)),
                ]),
                const SizedBox(height: 2),
                Text(n.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF14121C))),
                Text(n.body, style: const TextStyle(fontSize: 12.5, color: Color(0xFF3A3448)), maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
