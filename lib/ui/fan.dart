import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../controller.dart';
import '../engine.dart';
import '../models.dart';
import 'common.dart' show productIcon, kindIcon, rankColors, confirm, showProgress;
import 'stage.dart';

/// ファンアプリ（スマホ）。劇場の夜の配色で、チケットや参戦記録は紙の半券として見せる。
/// アプリ内の画面遷移は専用の Navigator で行う（PC表示でもスマホ枠の中で動く）
class FanApp extends StatelessWidget {
  const FanApp({super.key, required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: St.theme(),
      child: DefaultTextStyle(
        style: const TextStyle(color: St.text, fontSize: 14, height: 1.5),
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) => Navigator(
            key: ValueKey(c.s.me), // ユーザーを切り替えたら画面の積み重ねをリセット
            onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _FanGate(c: c)),
          ),
        ),
      ),
    );
  }
}

Color tc(AppState s, String tenantId) => Color(tenantById(s, tenantId).color);

void _go(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

void _say(AppController c, Object x) => c.say(x.toString());

const _wd = ['月', '火', '水', '木', '金', '土', '日'];

class _FanGate extends StatefulWidget {
  const _FanGate({required this.c});
  final AppController c;
  @override
  State<_FanGate> createState() => _FanGateState();
}

class _FanGateState extends State<_FanGate> {
  bool asked = false;
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        if (!s.agreed) {
          asked = false;
          return _Consent(c: c);
        }
        if (!asked && !s.loggedIn) return _NotifAsk(c: c, onDone: () => setState(() => asked = true));
        if (!s.loggedIn) return _Login(c: c);
        if (s.follows.isEmpty) return _PickOshi(c: c, first: true);
        return _FanRoot(c: c);
      },
    );
  }
}

// ================================================================ 初回起動

class _Wordmark extends StatelessWidget {
  const _Wordmark();
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        width: 120,
        height: 70,
        child: ClipPath(
          clipper: const StubClipper(84, r: 9),
          child: Container(
            color: St.paper,
            child: Row(children: [
              const Expanded(child: Center(child: Icon(Icons.confirmation_number_outlined, color: St.paperInk, size: 30))),
              const Perforation(),
              Container(width: 34, alignment: Alignment.center, child: const Icon(Icons.star_rounded, color: St.spot, size: 22)),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 16),
      const Text('STAGEPASS', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 6, color: St.text)),
      const SizedBox(height: 2),
      const Text('推しの現場が、ぜんぶ手のひらに。', style: TextStyle(color: St.sub)),
    ]);
  }
}

/// 上からスポットライトが当たったような背景
class _Spotlit extends StatelessWidget {
  const _Spotlit({required this.child, this.color = St.spot});
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -1.25),
          radius: 1.1,
          colors: [color.withValues(alpha: .22), St.night.withValues(alpha: 0)],
        ),
      ),
      child: child,
    );
  }
}

class _Consent extends StatefulWidget {
  const _Consent({required this.c});
  final AppController c;
  @override
  State<_Consent> createState() => _ConsentState();
}

class _ConsentState extends State<_Consent> {
  bool a = false, b = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _Spotlit(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 48, 24, 24), children: [
            const _Wordmark(),
            const SizedBox(height: 36),
            const Text('アーティスト・劇団・ライブハウスの公式ファンクラブが、ひとつのアプリに。会員証、チケット、グッズの取り置き、参戦の記録をここで。',
                style: TextStyle(fontSize: 15, height: 1.7)),
            const SizedBox(height: 18),
            const Velvet(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('アプリが使う情報', style: TextStyle(fontWeight: FontWeight.w800)),
                SizedBox(height: 8),
                Text('会員情報（ニックネーム・会員番号）\n参戦の記録（チェックインした公演と日時）\n会場での位置情報（チェックインのときだけ）\nグッズの取り置き履歴',
                    style: TextStyle(color: St.sub, height: 1.8)),
              ]),
            ),
            _check(a, '利用規約に同意する', null, (v) => setState(() => a = v)),
            _check(b, 'プライバシーポリシーに同意する', '参戦の記録は、あなたがフォローした団体だけが見られます', (v) => setState(() => b = v)),
            const SizedBox(height: 16),
            FilledButton(onPressed: a && b ? widget.c.agree : null, child: const Text('同意してはじめる')),
          ]),
        ),
      ),
    );
  }

  Widget _check(bool v, String t, String? sub, ValueChanged<bool> on) => CheckboxListTile(
        value: v,
        onChanged: (x) => on(x ?? false),
        title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: sub == null ? null : Text(sub, style: const TextStyle(color: St.sub, fontSize: 12)),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
      );
}

class _NotifAsk extends StatelessWidget {
  const _NotifAsk({required this.c, required this.onDone});
  final AppController c;
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) {
    void pick(bool v) {
      c.setNotif(v);
      onDone();
    }

    return Scaffold(
      body: _Spotlit(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Icon(Icons.notifications_active_rounded, size: 56, color: St.spot),
              const SizedBox(height: 18),
              const Text('開演前、ちゃんと知らせます', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              const Text('前日のリマインド、グッズの受け取り準備、推しの新しい投稿、レターへのハートをお知らせします。',
                  textAlign: TextAlign.center, style: TextStyle(color: St.sub, height: 1.7)),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: St.velvet2, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  const Text('“STAGEPASS”は通知を送信します。よろしいですか？', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  const Text('端末の確認画面（モック）', style: TextStyle(fontSize: 11, color: St.sub)),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => pick(false), child: const Text('許可しない'))),
                    const SizedBox(width: 10),
                    Expanded(child: FilledButton(onPressed: () => pick(true), child: const Text('許可'))),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Login extends StatefulWidget {
  const _Login({required this.c});
  final AppController c;
  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login> {
  late final id = TextEditingController(text: widget.c.s.me);
  final pw = TextEditingController(text: '0000');
  String? err;
  @override
  void dispose() {
    id.dispose();
    pw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _Spotlit(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 48, 24, 24), children: [
            const _Wordmark(),
            const SizedBox(height: 36),
            TextField(controller: id, decoration: const InputDecoration(labelText: 'STAGEPASS ID または会員番号')),
            const SizedBox(height: 12),
            TextField(controller: pw, obscureText: true, decoration: const InputDecoration(labelText: 'パスワード')),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err!, style: const TextStyle(color: St.warn))),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () async {
                await showProgress(context, 'ログインしています…', ms: 600);
                setState(() => err = widget.c.login(id.text, pw.text));
              },
              child: const Text('ログイン'),
            ),
            const SizedBox(height: 12),
            Text('モック：${widget.c.s.me} / 0000 は入力済みです。いくつの団体のファンクラブに入っていても、IDはひとつです。',
                style: const TextStyle(fontSize: 12, color: St.sub)),
          ]),
        ),
      ),
    );
  }
}

/// 推し（フォローする団体）を選ぶ
class _PickOshi extends StatefulWidget {
  const _PickOshi({required this.c, this.first = false});
  final AppController c;
  final bool first;
  @override
  State<_PickOshi> createState() => _PickOshiState();
}

class _PickOshiState extends State<_PickOshi> {
  late final Set<String> sel;
  @override
  void initState() {
    super.initState();
    final s = widget.c.s;
    sel = s.follows.isNotEmpty ? s.follows.toSet() : s.fans.where((f) => f.id == s.me).map((f) => f.tenantId).toSet();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.c.s;
    return Scaffold(
      appBar: widget.first ? null : AppBar(title: const Text('推しの設定')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 28, 20, 24), children: [
          if (widget.first) const Text('あなたの推しは？', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('選んだ団体の会員証・公演・投稿が届くようになります。あとから変えられます。', style: TextStyle(color: St.sub)),
          const SizedBox(height: 20),
          for (final t in s.tenants) _oshi(t),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: sel.isEmpty
                ? null
                : () {
                    widget.c.saveFollows(s.tenants.where((t) => sel.contains(t.id)).map((t) => t.id).toList());
                    if (!widget.first) Navigator.pop(context);
                  },
            child: Text(sel.isEmpty ? 'ひとつ以上選んでください' : '${sel.length}つの推しをフォローする'),
          ),
        ]),
      ),
    );
  }

  Widget _oshi(Tenant t) {
    final on = sel.contains(t.id);
    final col = Color(t.color);
    return GestureDetector(
      onTap: () => setState(() => on ? sel.remove(t.id) : sel.add(t.id)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(bottom: 12),
        height: 96,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? col : St.line, width: on ? 2 : 1),
          boxShadow: on ? [BoxShadow(color: col.withValues(alpha: .35), blurRadius: 24)] : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: StageLights(color: col, seed: t.id.hashCode, beams: on ? 5 : 3))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(children: [
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.kind, style: TextStyle(color: Color.lerp(col, Colors.white, .4), fontSize: 12, fontWeight: FontWeight.w700)),
                    Text(t.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                    Text(t.catchCopy, style: const TextStyle(color: St.sub, fontSize: 12)),
                  ]),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: on ? col : Colors.transparent, border: Border.all(color: on ? col : St.sub, width: 2)),
                  child: on ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : null,
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ================================================================ 骨組み

class _Tab {
  const _Tab(this.icon, this.on, this.label);
  final IconData icon;
  final IconData on;
  final String label;
}

class _FanRoot extends StatelessWidget {
  const _FanRoot({required this.c});
  final AppController c;
  static const _tabs = [
    _Tab(Icons.home_outlined, Icons.home_rounded, 'ホーム'),
    _Tab(Icons.forum_outlined, Icons.forum_rounded, 'タイムライン'),
    _Tab(Icons.event_outlined, Icons.event_rounded, '公演'),
    _Tab(Icons.style_outlined, Icons.style_rounded, '参戦記録'),
    _Tab(Icons.person_outline_rounded, Icons.person_rounded, 'マイページ'),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [_Home(c: c), _Timeline(c: c), _Shows(c: c), _Records(c: c), _MyPage(c: c)];
    return Scaffold(
      extendBody: true,
      body: SafeArea(bottom: false, child: pages[c.fanTab]),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          height: 64,
          decoration: BoxDecoration(
            color: St.velvet2.withValues(alpha: .96),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: St.line),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 8))],
          ),
          child: Row(children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => c.openTab(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(c.fanTab == i ? _tabs[i].on : _tabs[i].icon, color: c.fanTab == i ? St.spot : St.sub, size: 24),
                    const SizedBox(height: 2),
                    Text(_tabs[i].label,
                        style: TextStyle(fontSize: 10, fontWeight: c.fanTab == i ? FontWeight.w800 : FontWeight.w500, color: c.fanTab == i ? St.spot : St.sub)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// タブの上部（大きな見出しと、ポイント・お知らせ）
class _Top extends StatelessWidget {
  const _Top({required this.c, required this.title, this.sub});
  final AppController c;
  final String title;
  final String? sub;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final unread = myNotices(s).where((n) => !n.read).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.25)),
            if (sub != null) Text(sub!, style: const TextStyle(color: St.sub, fontSize: 13)),
          ]),
        ),
        GestureDetector(
          onTap: () => _go(context, _Points(c: c)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: St.velvet2, borderRadius: BorderRadius.circular(99)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.star_rounded, color: St.spot, size: 16),
              const SizedBox(width: 3),
              Text('${myPoints(s)}', style: const TextStyle(fontWeight: FontWeight.w900, fontFeatures: St.tab)),
              const Text(' pt', style: TextStyle(fontSize: 11, color: St.sub)),
            ]),
          ),
        ),
        IconButton(
          tooltip: 'お知らせ',
          onPressed: () => _go(context, _Notices(c: c)),
          icon: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: St.warn,
            label: Text('$unread'),
            child: const Icon(Icons.notifications_none_rounded, color: St.text),
          ),
        ),
      ]),
    );
  }
}

const _pad = EdgeInsets.fromLTRB(20, 4, 20, 110);

// ================================================================ ホーム

class _Home extends StatelessWidget {
  const _Home({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final next = upcoming(s, s.follows);
    final mine = next.where((sh) => myTicket(s, sh.id) != null).toList();
    Show? today;
    String? todayWhy;
    for (final sh in mine) {
      if (entryOpen(s, sh) && !s.attends.any((a) => a.fanId == s.me && a.showId == sh.id)) {
        today = sh;
        todayWhy = checkinBlock(s, sh);
        break;
      }
    }
    final live = liveShow(s);
    final h = s.now.hour;
    final hello = h < 5 ? 'こんばんは' : (h < 11 ? 'おはようございます' : (h < 18 ? 'こんにちは' : 'こんばんは'));
    final posts = feed(s, s.follows).take(2).toList();
    return ListView(padding: EdgeInsets.zero, children: [
      _Top(c: c, title: '${s.myName.split(' ').last}さん', sub: mine.isEmpty
              ? '$hello。推しの現場を見つけよう'
              : (sameDay(mine.first.start, s.now) ? '$hello。今日は現場の日です' : '$hello。次の現場まで、あと${dayOf(mine.first.start).difference(dayOf(s.now)).inDays}日')),
      Padding(
        padding: _pad,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (live != null) _LiveBanner(c: c, sh: live),
          if (today != null) _CheckinCard(c: c, sh: today, why: todayWhy),
          StHead(mine.isEmpty ? '次の現場' : '次の現場まで', action: '公演をさがす', onAction: () => c.openTab(2)),
          if (mine.isEmpty)
            Velvet(
              onTap: () => c.openTab(2),
              child: const Text('登録されたチケットはまだありません。プレイガイドで買ったチケットを「公演」から登録すると、ここに半券が並びます。', style: TextStyle(color: St.sub)),
            )
          else ...[
            TicketStub(c: c, sh: mine.first, big: true),
            const SizedBox(height: 10),
            _StubActions(c: c, sh: mine.first),
            for (final sh in mine.skip(1).take(2)) Padding(padding: const EdgeInsets.only(top: 12), child: TicketStub(c: c, sh: sh)),
          ],
          const StHead('今日の推し活'),
          _DailyCheck(c: c),
          _MissionList(c: c),
          if (posts.isNotEmpty) ...[
            StHead('推しのいま', action: 'タイムラインへ', onAction: () => c.openTab(1)),
            for (final p in posts) _PostCard(c: c, p: p),
          ],
        ]),
      ),
    ]);
  }
}

/// チケット半券（ホームの主役）
class TicketStub extends StatelessWidget {
  const TicketStub({super.key, required this.c, required this.sh, this.big = false});
  final AppController c;
  final Show sh;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, sh.tenantId);
    final col = Color(t.color);
    final tk = myTicket(s, sh.id);
    final days = dayOf(sh.start).difference(dayOf(s.now)).inDays;
    final h = big ? 168.0 : 112.0;
    final stubW = big ? 96.0 : 78.0;
    return GestureDetector(
      onTap: () => _go(context, _ShowDetail(c: c, showId: sh.id)),
      child: LayoutBuilder(builder: (context, box) {
        final cut = box.maxWidth - stubW;
        return Container(
          decoration: BoxDecoration(boxShadow: [BoxShadow(color: col.withValues(alpha: big ? .35 : .18), blurRadius: big ? 30 : 16, offset: const Offset(0, 10))]),
          child: ClipPath(
            clipper: StubClipper(cut),
            child: SizedBox(
              height: h,
              child: Stack(children: [
                Positioned.fill(child: Container(color: St.paper, child: CustomPaint(painter: PaperGrain(sh.id.hashCode)))),
                Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 8, color: col)),
                Row(children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(22, big ? 18 : 12, 12, big ? 16 : 10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.name, style: TextStyle(color: Color.lerp(col, St.paperInk, .25), fontWeight: FontWeight.w900, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text(sh.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: St.paperInk, fontSize: big ? 19 : 15, fontWeight: FontWeight.w900, height: 1.3)),
                        const Spacer(),
                        Text('${fmtDate(sh.start)}  開場 ${fmtTime(sh.doors)}',
                            style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w700, fontSize: 12.5, fontFeatures: St.tab)),
                        Text('${venueById(s, sh.venueId).name}${tk == null ? '' : '　${tk.seat}'}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: St.paperSub, fontSize: 12)),
                      ]),
                    ),
                  ),
                  const Perforation(),
                  SizedBox(
                    width: stubW - 2,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (days <= 0)
                        Text('本日', style: TextStyle(color: col, fontSize: big ? 26 : 20, fontWeight: FontWeight.w900))
                      else ...[
                        const Text('あと', style: TextStyle(color: St.paperSub, fontSize: 11, fontWeight: FontWeight.w700)),
                        Text('$days', style: TextStyle(color: St.paperInk, fontSize: big ? 46 : 30, fontWeight: FontWeight.w900, height: 1.05, fontFeatures: St.tab)),
                        const Text('日', style: TextStyle(color: St.paperSub, fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                      if (tk != null && tk.used) const Padding(padding: EdgeInsets.only(top: 6), child: Stamp(text: '入場済', color: Color(0xFFD6336C), size: .7)),
                    ]),
                  ),
                ]),
              ]),
            ),
          ),
        );
      }),
    );
  }
}

class _StubActions extends StatelessWidget {
  const _StubActions({required this.c, required this.sh});
  final AppController c;
  final Show sh;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    Order? o;
    for (final x in myOrders(s)) {
      if (x.showId == sh.id && x.status != 'キャンセル') o = x;
    }
    final ord = o;
    return Row(children: [
      Expanded(
        child: OutlinedButton.icon(
          onPressed: () => showTicket(context, c, sh.id),
          icon: const Icon(Icons.qr_code_2_rounded, size: 20),
          label: const Text('電子チケット'),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: ord == null
            ? FilledButton.icon(
                onPressed: () => _go(context, _OrderPage(c: c, showId: sh.id)),
                icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                label: const Text('取り置き'),
              )
            : OutlinedButton.icon(
                onPressed: () => _go(context, _OrderDetail(c: c, orderId: ord.id)),
                icon: Icon(ord.status == '受取可能' ? Icons.qr_code_rounded : Icons.inventory_2_outlined, size: 20, color: ord.status == '受取可能' ? St.ok : null),
                label: Text(ord.status == '受取可能' ? '受け取れます' : (ord.status == '受取済' ? '受け取り済み' : '取り置き中')),
              ),
      ),
    ]);
  }
}

class _CheckinCard extends StatelessWidget {
  const _CheckinCard({required this.c, required this.sh, required this.why});
  final AppController c;
  final Show sh;
  final String? why;
  @override
  Widget build(BuildContext context) {
    final col = tc(c.s, sh.tenantId);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: St.spot.withValues(alpha: .6))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: StageLights(color: col, seed: 7, beams: 5))),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [St.night.withValues(alpha: .55), St.night.withValues(alpha: .25), St.night.withValues(alpha: .7)],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('今日は現場の日', style: TextStyle(color: St.spot, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(sh.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              Text('${venueById(c.s, sh.venueId).name}　開場 ${fmtTime(sh.doors)}／開演 ${fmtTime(sh.start)}', style: const TextStyle(color: St.sub, fontSize: 12.5)),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: why != null
                    ? null
                    : () async {
                        await showProgress(context, '位置情報を確認しています…', ms: 800);
                        c.checkin(sh.id);
                        if (!context.mounted) return;
                        final a = myAttends(c.s).first;
                        _go(context, _AttendDetail(c: c, attendId: a.id, fresh: true));
                      },
                icon: const Icon(Icons.how_to_reg_rounded),
                label: const Text('チェックインして参戦カードをもらう'),
              ),
              if (why != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(why!, style: const TextStyle(color: St.sub, fontSize: 12))),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _LiveBanner extends StatelessWidget {
  const _LiveBanner({required this.c, required this.sh});
  final AppController c;
  final Show sh;
  @override
  Widget build(BuildContext context) {
    final t = tenantById(c.s, sh.tenantId);
    final cols = t.members.isEmpty ? [Color(t.color)] : t.members.map((m) => Color(m.color)).toList();
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => _CheerMode(c: c, showId: sh.id))),
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(colors: cols.length > 1 ? cols.take(5).toList() : [cols.first, Color.lerp(cols.first, St.night, .5)!]),
        ),
        child: const Row(children: [
          Icon(Icons.flashlight_on_rounded, color: Colors.white, size: 34),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('開演中　応援モード', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
              Text('スマホがペンライトに。推しの色で会場を染めよう', style: TextStyle(color: Colors.white, fontSize: 12.5)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: Colors.white),
        ]),
      ),
    );
  }
}

class _DailyCheck extends StatelessWidget {
  const _DailyCheck({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final done = checkedToday(s);
    final streak = checkStreak(s);
    return Velvet(
      glow: done ? null : St.spot,
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.local_fire_department_rounded, color: St.spot, size: 22),
            Text('$streak', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, fontFeatures: St.tab, height: 1.1)),
            const Text(' 日連続', style: TextStyle(color: St.sub, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          Row(children: [for (var i = 6; i >= 0; i--) _dot(s, i)]),
        ]),
        const Spacer(),
        done
            ? const Column(children: [
                Icon(Icons.check_circle_rounded, color: St.ok, size: 30),
                Text('チェック済み', style: TextStyle(fontSize: 11, color: St.sub)),
              ])
            : FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52), padding: const EdgeInsets.symmetric(horizontal: 16)),
                onPressed: () {
                  if (c.dailyCheck()) c.say('推しチェック完了　+10pt');
                },
                child: const Text('推しチェック\n+10pt', textAlign: TextAlign.center, style: TextStyle(height: 1.25)),
              ),
      ]),
    );
  }

  Widget _dot(AppState s, int daysAgo) {
    final d = dayOf(s.now).subtract(Duration(days: daysAgo));
    final on = s.points.any((p) => p.fanId == s.me && p.why == '推しチェック' && sameDay(p.at, d));
    return Container(
      width: 22,
      height: 22,
      margin: const EdgeInsets.only(right: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: on ? St.spot : St.velvet2),
      child: Text(_wd[d.weekday - 1], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: on ? St.paperInk : St.sub)),
    );
  }
}

class _MissionList extends StatelessWidget {
  const _MissionList({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final ms = missions(c.s).skip(1).toList();
    return Velvet(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Column(children: [
        for (final m in ms)
          InkWell(
            onTap: () => c.openTab(m.tab),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(children: [
                Icon(m.complete ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: m.complete ? St.ok : St.sub, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(m.title,
                      style: TextStyle(fontWeight: FontWeight.w700, color: m.complete ? St.sub : St.text, decoration: m.complete ? TextDecoration.lineThrough : null)),
                ),
                if (m.goal > 1) Text('${math.min(m.done, m.goal)}/${m.goal}  ', style: const TextStyle(color: St.sub, fontFeatures: St.tab)),
                if (m.pts > 0) Text('+${m.pts}pt', style: const TextStyle(color: St.spot, fontWeight: FontWeight.w800, fontFeatures: St.tab)),
              ]),
            ),
          ),
      ]),
    );
  }
}

// ================================================================ タイムライン・レター

class _Timeline extends StatefulWidget {
  const _Timeline({required this.c});
  final AppController c;
  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  String? only;
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    if (only != null && !s.follows.contains(only)) only = null;
    final posts = feed(s, only == null ? s.follows : [only!]);
    return ListView(padding: EdgeInsets.zero, children: [
      _Top(c: c, title: 'タイムライン', sub: '推しからの投稿と、あなたからのレター'),
      SizedBox(
        height: 52,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(20, 8, 20, 8), children: [
          _chip('すべて', null, St.spot),
          for (final id in s.follows) _chip(tenantById(s, id).name, id, tc(s, id)),
        ]),
      ),
      Padding(
        padding: _pad,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _LetterPrompt(c: c, tenantId: only ?? s.follows.first),
          for (final p in posts) _PostCard(c: c, p: p),
        ]),
      ),
    ]);
  }

  Widget _chip(String label, String? id, Color col) {
    final on = only == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => only = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: on ? col : St.velvet, borderRadius: BorderRadius.circular(99), border: Border.all(color: on ? col : St.line)),
          child: Text(label,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: on ? (col.computeLuminance() > .5 ? St.paperInk : Colors.white) : St.sub)),
        ),
      ),
    );
  }
}

class _LetterPrompt extends StatelessWidget {
  const _LetterPrompt({required this.c, required this.tenantId});
  final AppController c;
  final String tenantId;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final mine = s.letters.where((l) => l.fanId == s.me).toList();
    final hearts = mine.where((l) => l.heartAt != null).length;
    return Velvet(
      onTap: () => _go(context, _LetterWrite(c: c, tenantId: tenantId)),
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: St.paper, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.mail_outline_rounded, color: St.paperInk),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('応援レターを書く', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            Text(mine.isEmpty ? 'メンバーが読むと、ハートが返ってきます' : 'これまで${mine.length}通　ハートが返ってきたレター $hearts通',
                style: const TextStyle(color: St.sub, fontSize: 12)),
          ]),
        ),
        const Icon(Icons.edit_rounded, color: St.spot),
      ]),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this.c, required this.p});
  final AppController c;
  final Post p;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, p.tenantId);
    var mc = Color(t.color);
    for (final m in t.members) {
      if (m.name == p.author) mc = Color(m.color);
    }
    final liked = isLiked(s, p);
    return Velvet(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Row(children: [
            Initial(name: p.author, color: mc, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.author, style: const TextStyle(fontWeight: FontWeight.w900)),
                Text('${t.name}　${ago(p.at, s.now)}', style: const TextStyle(color: St.sub, fontSize: 12)),
              ]),
            ),
          ]),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Text(p.body, style: const TextStyle(fontSize: 14.5, height: 1.7))),
        if (p.art > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(height: 170, child: CustomPaint(painter: StageLights(color: mc, seed: p.art * 31, beams: 3 + p.art % 3), size: Size.infinite)),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
          child: Row(children: [
            _Heart(on: liked, color: mc, onTap: () => c.like(p.id)),
            Text('${p.likes}', style: TextStyle(fontWeight: FontWeight.w800, color: liked ? mc : St.sub, fontFeatures: St.tab)),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _go(context, _LetterWrite(c: c, tenantId: p.tenantId, to: p.author)),
              icon: const Icon(Icons.mail_outline_rounded, size: 18),
              label: Text(p.author == t.name || t.members.length <= 1 ? 'レターを書く' : '${p.author}にレター'),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// 押すとはずむハート
class _Heart extends StatefulWidget {
  const _Heart({required this.on, required this.color, required this.onTap});
  final bool on;
  final Color color;
  final VoidCallback onTap;
  @override
  State<_Heart> createState() => _HeartState();
}

class _HeartState extends State<_Heart> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        if (!widget.on) a.forward(from: 0);
        widget.onTap();
      },
      icon: AnimatedBuilder(
        animation: a,
        builder: (_, __) => Transform.scale(
          scale: 1 + math.sin(a.value * math.pi) * .45,
          child: Icon(widget.on ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: widget.on ? widget.color : St.sub),
        ),
      ),
    );
  }
}

const _papers = [Color(0xFFF7EFDF), Color(0xFFFCE3EC), Color(0xFFE3EEFC), Color(0xFFE6F5E4)];

class _LetterWrite extends StatefulWidget {
  const _LetterWrite({required this.c, required this.tenantId, this.to});
  final AppController c;
  final String tenantId;
  final String? to;
  @override
  State<_LetterWrite> createState() => _LetterWriteState();
}

class _LetterWriteState extends State<_LetterWrite> {
  late String tid = widget.tenantId;
  late String to = widget.to ?? tenantById(widget.c.s, widget.tenantId).name;
  int paper = 0;
  final body = TextEditingController();
  bool sent = false;
  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final t = tenantById(s, tid);
    final names = <String>[t.name, ...t.members.map((m) => m.name).where((n) => n != t.name)];
    if (!names.contains(to)) to = t.name;
    Color colOf(String n) {
      for (final m in t.members) {
        if (m.name == n) return Color(m.color);
      }
      return Color(t.color);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('応援レター')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
        if (s.follows.length > 1)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final id in s.follows)
              ChoiceChip(
                label: Text(tenantById(s, id).name),
                selected: tid == id,
                onSelected: (_) => setState(() => tid = id),
                selectedColor: tc(s, id).withValues(alpha: .5),
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
          ]),
        const SizedBox(height: 14),
        const Text('宛先', style: TextStyle(color: St.sub, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        SizedBox(
          height: 74,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final n in names)
              GestureDetector(
                onTap: () => setState(() => to = n),
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: to == n ? St.spot : Colors.transparent, width: 2)),
                      child: Initial(name: n, color: colOf(n), size: 40),
                    ),
                    Text(n == t.name ? 'みんなへ' : n, style: TextStyle(fontSize: 11, color: to == n ? St.text : St.sub)),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Text('便せん', style: TextStyle(color: St.sub, fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          for (var i = 0; i < _papers.length; i++)
            GestureDetector(
              onTap: () => setState(() => paper = i),
              child: Container(
                width: 30,
                height: 30,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(color: _papers[i], shape: BoxShape.circle, border: Border.all(color: paper == i ? St.spot : St.line, width: paper == i ? 3 : 1)),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        AnimatedSlide(
          offset: sent ? const Offset(0, -1.6) : Offset.zero,
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeInBack,
          child: AnimatedOpacity(
            opacity: sent ? 0 : 1,
            duration: const Duration(milliseconds: 520),
            child: Container(
              decoration: BoxDecoration(
                color: _papers[paper],
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8))],
              ),
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${to == t.name ? '${t.name}のみなさん' : '$toさん'}へ', style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 6),
                TextField(
                  controller: body,
                  maxLines: 9,
                  maxLength: 400,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: St.paperInk, fontSize: 15, height: 2),
                  cursorColor: St.paperInk,
                  decoration: const InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'ライブの感想、好きなところ、次の現場の意気込み…',
                    hintStyle: TextStyle(color: St.paperSub),
                    counterStyle: TextStyle(color: St.paperSub),
                  ),
                ),
                Align(alignment: Alignment.centerRight, child: Text('${s.myName}より', style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w700))),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: body.text.trim().length < 5 || sent
              ? null
              : () async {
                  try {
                    c.sendLetter(tid, to, body.text, paper);
                  } catch (x) {
                    _say(c, x);
                    return;
                  }
                  setState(() => sent = true);
                  await Future<void>.delayed(const Duration(milliseconds: 650));
                  if (!context.mounted) return;
                  c.say('レターを届けました。読まれるとハートが返ってきます');
                  Navigator.pop(context);
                },
          icon: const Icon(Icons.send_rounded),
          label: const Text('レターを送る'),
        ),
        const SizedBox(height: 8),
        const Text('レターは運営スタッフが確認してからメンバーに届きます。', textAlign: TextAlign.center, style: TextStyle(color: St.sub, fontSize: 12)),
      ]),
    );
  }
}

// ================================================================ 公演・チケット

class _Shows extends StatelessWidget {
  const _Shows({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final list = upcoming(s, s.follows);
    final orders = myOrders(s).where((o) => o.status == '準備中' || o.status == '受取可能').toList();
    return ListView(padding: EdgeInsets.zero, children: [
      _Top(c: c, title: '公演', sub: 'フォロー中の推しの、これからの現場'),
      Padding(
        padding: _pad,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (orders.isNotEmpty) ...[
            const StHead('取り置き中のグッズ'),
            for (final o in orders) _OrderTile(c: c, o: o),
          ],
          const StHead('これからの公演'),
          if (list.isEmpty) const Velvet(child: Text('予定されている公演はありません', style: TextStyle(color: St.sub))),
          for (final sh in list) _ShowRow(c: c, sh: sh),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => _go(context, _PickOshi(c: c)),
            icon: const Icon(Icons.favorite_border_rounded, size: 18),
            label: const Text('推しを追加・変更'),
          ),
        ]),
      ),
    ]);
  }
}

class _ShowRow extends StatelessWidget {
  const _ShowRow({required this.c, required this.sh});
  final AppController c;
  final Show sh;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, sh.tenantId);
    final col = Color(t.color);
    final has = myTicket(s, sh.id) != null;
    final left = sh.capacity - sh.sold;
    return Velvet(
      padding: EdgeInsets.zero,
      onTap: () => _go(context, _ShowDetail(c: c, showId: sh.id)),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            width: 70,
            decoration: BoxDecoration(border: Border(right: BorderSide(color: col, width: 3))),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${sh.start.month}月', style: TextStyle(color: col, fontSize: 12, fontWeight: FontWeight.w800)),
              Text('${sh.start.day}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, height: 1.1, fontFeatures: St.tab)),
              Text(_wd[sh.start.weekday - 1], style: const TextStyle(color: St.sub, fontSize: 12)),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color.lerp(col, Colors.white, .3))),
                Text(sh.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                Text('${venueById(s, sh.venueId).name}　開演 ${fmtTime(sh.start)}', style: const TextStyle(fontSize: 12, color: St.sub)),
                const SizedBox(height: 6),
                Text(has ? 'チケット登録済み' : (left <= 0 ? '完売' : (left < sh.capacity * .1 ? '残りわずか' : 'チケット発売中')),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: has ? St.ok : (left <= 0 ? St.sub : St.spot))),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ShowDetail extends StatelessWidget {
  const _ShowDetail({required this.c, required this.showId});
  final AppController c;
  final String showId;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final sh = showById(s, showId);
        final t = tenantById(s, sh.tenantId);
        final col = Color(t.color);
        final tk = myTicket(s, sh.id);
        final ended = !sh.end.isAfter(s.now);
        return Scaffold(
          body: CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 230,
              backgroundColor: St.night,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(fit: StackFit.expand, children: [
                  CustomPaint(painter: StageLights(color: col, seed: sh.id.hashCode, beams: 6)),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 18,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.name, style: TextStyle(color: Color.lerp(col, Colors.white, .35), fontWeight: FontWeight.w800)),
                      Text(sh.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.3)),
                    ]),
                  ),
                ]),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _info(Icons.event_rounded, fmtDate(sh.start), '開場 ${fmtTime(sh.doors)}　開演 ${fmtTime(sh.start)}'),
                  _info(Icons.place_outlined, venueById(s, sh.venueId).name, venueById(s, sh.venueId).area),
                  _info(Icons.confirmation_number_outlined, sh.price == 0 ? '入場無料' : '${yen(sh.price)}（税込）', '販売 ${sh.sold} / ${sh.capacity}席'),
                  const SizedBox(height: 14),
                  if (tk != null) ...[
                    TicketStub(c: c, sh: sh),
                    const SizedBox(height: 10),
                    FilledButton.icon(onPressed: () => showTicket(context, c, sh.id), icon: const Icon(Icons.qr_code_2_rounded), label: const Text('電子チケットを表示')),
                  ] else if (!ended)
                    Velvet(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Text('チケットは公式プレイガイドで', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                        const SizedBox(height: 4),
                        const Text('購入したチケットの受付番号を登録すると、アプリが電子チケットになり、入場と同時に参戦が記録されます。',
                            style: TextStyle(color: St.sub, fontSize: 13)),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => _external(context, t.name),
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('プレイガイドで購入する'),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: () => _register(context, sh),
                          icon: const Icon(Icons.add_card_rounded),
                          label: const Text('購入済みのチケットを登録'),
                        ),
                      ]),
                    )
                  else
                    const Velvet(child: Text('この公演は終了しました', style: TextStyle(color: St.sub))),
                  if (!ended) ...[
                    const StHead('グッズ'),
                    Velvet(
                      onTap: () => _go(context, _OrderPage(c: c, showId: sh.id)),
                      child: const Row(children: [
                        Icon(Icons.shopping_bag_outlined, color: St.spot),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('グッズを取り置き予約', style: TextStyle(fontWeight: FontWeight.w900)),
                            Text('時間を選んで、会場で受け取り・お支払い。物販の列に並びません', style: TextStyle(color: St.sub, fontSize: 12)),
                          ]),
                        ),
                        Icon(Icons.chevron_right_rounded, color: St.sub),
                      ]),
                    ),
                  ],
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }

  Widget _info(IconData i, String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(i, size: 22, color: St.spot),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(b, style: const TextStyle(fontSize: 12, color: St.sub)),
            ]),
          ),
        ]),
      );

  void _external(BuildContext context, String name) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.open_in_new_rounded, color: St.spot, size: 36),
          const SizedBox(height: 10),
          const Text('公式プレイガイドに移動します', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text('$nameのチケットは、提携プレイガイドのサイトで購入します。購入後に届く受付番号を、このアプリで登録してください。\n（モックのため移動しません）',
              textAlign: TextAlign.center, style: const TextStyle(color: St.sub, height: 1.7)),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('閉じる')),
        ]),
      ),
    );
  }

  Future<void> _register(BuildContext context, Show sh) async {
    final code = TextEditingController(text: 'PG-${7000000 + c.s.seq * 37 % 2999999}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Theme(
        data: St.theme(),
        child: AlertDialog(
          title: const Text('チケットを登録'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(sh.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: code, decoration: const InputDecoration(labelText: '受付番号', helperText: '購入完了メールに書かれています（モックは入力済み）')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('やめる')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('登録する')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await showProgress(context, 'プレイガイドに照会しています…', ms: 900);
    try {
      c.registerTicket(sh.id, code.text);
      if (context.mounted) showTicket(context, c, sh.id);
    } catch (x) {
      _say(c, x);
    }
  }
}

/// 電子チケット（入場QR）。縦長の紙のチケットとして出す
void showTicket(BuildContext context, AppController c, String showId) {
  final s = c.s;
  final sh = showById(s, showId);
  final tk = myTicket(s, showId);
  if (tk == null) return;
  final t = tenantById(s, sh.tenantId);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ClipPath(
          clipper: const StubClipper(304, vertical: true, r: 14),
          child: Container(
            color: St.paper,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(height: 10, color: Color(t.color)),
              SizedBox(
                height: 290,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Column(children: [
                    Text(t.name, style: TextStyle(fontWeight: FontWeight.w900, color: Color.lerp(Color(t.color), St.paperInk, .3))),
                    Text(sh.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: St.paperInk)),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Stack(alignment: Alignment.center, children: [
                        Opacity(opacity: tk.used ? .25 : 1, child: QrImageView(data: 'STAGEPASS:TICKET:${tk.id}', size: 196, backgroundColor: St.paper)),
                        if (tk.used) const Stamp(text: '入場済', color: Color(0xFFD6336C), size: 1.6),
                      ]),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 8, child: Perforation(vertical: false)),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: Row(children: [
                  Expanded(child: _kv('日時', fmtFull(sh.start))),
                  Expanded(child: _kv('席', tk.seat)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: Text(tk.used ? '入場済みです。参戦カードは「参戦記録」にあります。' : '入場ゲートでこのQRを見せてください。読み取ると参戦カードが届きます。',
                    textAlign: TextAlign.center, style: const TextStyle(color: St.paperSub, fontSize: 12)),
              ),
            ]),
          ),
        ),
      ),
    ),
  );
}

Widget _kv(String k, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k, style: const TextStyle(color: St.paperSub, fontSize: 11, fontWeight: FontWeight.w700)),
      Text(v, style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w900, fontSize: 13)),
    ]);

// ================================================================ グッズ取り置き

Color _statusColor(String st) {
  switch (st) {
    case '受取可能':
      return St.ok;
    case '受取済':
      return St.sub;
    case 'キャンセル':
      return St.warn;
  }
  return St.spot;
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.c, required this.o});
  final AppController c;
  final Order o;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final sh = showById(s, o.showId);
    final sl = slotById(s, o.slotId);
    final col = _statusColor(o.status);
    return Velvet(
      onTap: () => _go(context, _OrderDetail(c: c, orderId: o.id)),
      child: Row(children: [
        Icon(o.status == '受取可能' ? Icons.qr_code_2_rounded : Icons.inventory_2_outlined, color: col, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(sh.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${fmtDate(sl.start)} ${fmtTime(sl.start)}〜 受取　${o.items}点 ${yen(o.total)}', style: const TextStyle(color: St.sub, fontSize: 12)),
          ]),
        ),
        Text(o.status, style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 12)),
      ]),
    );
  }
}

class _OrderPage extends StatefulWidget {
  const _OrderPage({required this.c, required this.showId});
  final AppController c;
  final String showId;
  @override
  State<_OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<_OrderPage> {
  final qty = <String, int>{};
  String? slot;
  String? coupon;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final sh = showById(s, widget.showId);
        final t = tenantById(s, sh.tenantId);
        final col = Color(t.color);
        final ps = s.products.where((p) => p.tenantId == sh.tenantId).toList();
        final slots = slotsOf(s, sh.id);
        final cps = myCoupons(s, tenantId: sh.tenantId);
        if (coupon != null && !cps.any((x) => x.id == coupon)) coupon = null;
        final sub = ps.fold<int>(0, (a, p) => a + p.price * (qty[p.id] ?? 0));
        var pct = 0;
        for (final x in cps) {
          if (x.id == coupon) pct = x.percent;
        }
        final pay = sub - sub * pct ~/ 100;
        final count = qty.values.fold<int>(0, (a, b) => a + b);
        return Scaffold(
          appBar: AppBar(title: const Text('グッズ取り置き')),
          body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 140), children: [
            Text(t.name, style: TextStyle(fontWeight: FontWeight.w800, color: Color.lerp(col, Colors.white, .3))),
            Text(sh.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            Text('${fmtFull(sh.start)}　${venueById(s, sh.venueId).name}', style: const TextStyle(color: St.sub, fontSize: 12)),
            const StHead('グッズを選ぶ'),
            for (final p in ps)
              Velvet(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(colors: [col.withValues(alpha: .45), St.velvet2], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    ),
                    child: Icon(productIcon(p.icon), color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(yen(p.price), style: const TextStyle(fontWeight: FontWeight.w900, fontFeatures: St.tab)),
                      Text(p.stock <= 0 ? '売り切れ' : (p.stock < 30 ? '残り${p.stock}点' : 'おひとり${p.limit}点まで'),
                          style: TextStyle(fontSize: 11.5, color: p.stock < 30 ? St.warn : St.sub)),
                    ]),
                  ),
                  _Stepper(value: qty[p.id] ?? 0, max: math.min(p.limit, p.stock), onChanged: (v) => setState(() => qty[p.id] = v)),
                ]),
              ),
            const StHead('受け取る時間'),
            const Text('時間ごとに人数を区切って、物販の行列をなくします。', style: TextStyle(fontSize: 12.5, color: St.sub)),
            const SizedBox(height: 10),
            for (final sl in slots) _slot(s, sl, col),
            if (cps.isNotEmpty) ...[
              const StHead('クーポン'),
              for (final x in cps)
                Velvet(
                  onTap: () => setState(() => coupon = coupon == x.id ? null : x.id),
                  child: Row(children: [
                    Icon(coupon == x.id ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: coupon == x.id ? St.spot : St.sub),
                    const SizedBox(width: 10),
                    Expanded(child: Text(x.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text('${fmtDate(x.expires)}まで', style: const TextStyle(color: St.sub, fontSize: 11)),
                  ]),
                ),
            ],
          ]),
          bottomSheet: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            decoration: const BoxDecoration(color: St.velvet, border: Border(top: BorderSide(color: St.line))),
            child: SafeArea(
              top: false,
              child: Row(children: [
                Expanded(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$count点　会場でのお支払い${pct > 0 ? '（$pct%OFF）' : ''}', style: const TextStyle(fontSize: 11.5, color: St.sub)),
                    Text(yen(pay), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, fontFeatures: St.tab)),
                  ]),
                ),
                FilledButton(
                  onPressed: count == 0 || slot == null
                      ? null
                      : () async {
                          final sl = slotById(s, slot!);
                          final ok = await confirm(context, '取り置きを予約しますか？',
                              '${fmtDate(sl.start)} ${fmtTime(sl.start)}〜${fmtTime(sl.end)} に受け取り\n会場でのお支払い ${yen(pay)}（現金・各種キャッシュレス）',
                              ok: '予約する');
                          if (!ok || !context.mounted) return;
                          try {
                            final o = c.placeOrder(sh.id, slot!, Map<String, int>.from(qty), coupon);
                            if (context.mounted) {
                              Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => _OrderDetail(c: c, orderId: o.id, fresh: true)));
                            }
                          } catch (x) {
                            _say(c, x);
                          }
                        },
                  child: Text(slot == null ? '時間を選ぶ' : '予約する'),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Widget _slot(AppState s, Slot sl, Color col) {
    final closed = !s.now.isBefore(sl.start);
    final full = sl.left <= 0;
    final on = slot == sl.id;
    final dis = closed || full;
    return GestureDetector(
      onTap: dis ? null : () => setState(() => slot = sl.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: on ? St.spot.withValues(alpha: .12) : St.velvet,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? St.spot : St.line, width: on ? 2 : 1),
        ),
        child: Row(children: [
          Text('${fmtTime(sl.start)}〜${fmtTime(sl.end)}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, fontFeatures: St.tab, color: dis ? St.sub : St.text)),
          const SizedBox(width: 14),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: sl.taken / sl.cap,
                minHeight: 8,
                backgroundColor: St.velvet2,
                color: full ? St.sub : (sl.left < sl.cap * .2 ? St.warn : col),
              ),
            ),
          ),
          SizedBox(
            width: 66,
            child: Text(closed ? '受付終了' : (full ? '満員' : '残り${sl.left}'),
                textAlign: TextAlign.right, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: dis ? St.sub : St.text)),
          ),
        ]),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.max, required this.onChanged});
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: St.velvet2, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(visualDensity: VisualDensity.compact, onPressed: value <= 0 ? null : () => onChanged(value - 1), icon: const Icon(Icons.remove_rounded, size: 18)),
        SizedBox(width: 18, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontFeatures: St.tab))),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value >= max ? null : () => onChanged(value + 1),
          icon: Icon(Icons.add_rounded, size: 18, color: value >= max ? St.sub : St.spot),
        ),
      ]),
    );
  }
}

class _OrderDetail extends StatelessWidget {
  const _OrderDetail({required this.c, required this.orderId, this.fresh = false});
  final AppController c;
  final String orderId;
  final bool fresh;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final o = s.orders.firstWhere((x) => x.id == orderId);
        final sh = showById(s, o.showId);
        final sl = slotById(s, o.slotId);
        final active = o.status == '準備中' || o.status == '受取可能';
        return Scaffold(
          appBar: AppBar(title: const Text('受取QR')),
          body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
            if (fresh)
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text('取り置きを予約しました。当日はこのQRを見せて、受け取りとお支払いをしてください。', style: TextStyle(fontWeight: FontWeight.w700, height: 1.7)),
              ),
            ClipPath(
              clipper: const StubClipper(300, vertical: true, r: 14),
              child: Container(
                color: St.paper,
                child: Column(children: [
                  SizedBox(
                    height: 300,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(o.status, style: TextStyle(color: o.status == '受取可能' ? const Color(0xFF1E9E5A) : St.paperSub, fontWeight: FontWeight.w900, fontSize: 16)),
                      const SizedBox(height: 6),
                      Stack(alignment: Alignment.center, children: [
                        Opacity(opacity: active ? 1 : .25, child: QrImageView(data: 'STAGEPASS:ORDER:${o.id}', size: 200, backgroundColor: St.paper)),
                        if (o.status == '受取済') const Stamp(text: '受取済', color: Color(0xFF1E9E5A), size: 1.6),
                      ]),
                      Text('取り置き番号 ${o.id}', style: const TextStyle(color: St.paperSub, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 8, child: Perforation(vertical: false)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(sh.title, style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w900)),
                      Text('${fmtDate(sl.start)} ${fmtTime(sl.start)}〜${fmtTime(sl.end)}　物販「取り置き受取」レーン', style: const TextStyle(color: St.paperSub, fontSize: 12)),
                      const SizedBox(height: 10),
                      for (final l in o.lines)
                        Row(children: [
                          Expanded(child: Text('${productById(s, l.productId).name} × ${l.qty}', style: const TextStyle(color: St.paperInk))),
                          Text(yen(l.price * l.qty), style: const TextStyle(color: St.paperInk, fontFeatures: St.tab)),
                        ]),
                      if (o.discount > 0)
                        Row(children: [
                          const Expanded(child: Text('クーポン', style: TextStyle(color: St.paperInk))),
                          Text('-${yen(o.discount)}', style: const TextStyle(color: St.paperInk, fontFeatures: St.tab)),
                        ]),
                      const Divider(color: Color(0x332B1D14), height: 20),
                      Row(children: [
                        Expanded(child: Text(o.status == '受取済' ? 'お支払い済み' : '会場でのお支払い', style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w800))),
                        Text(yen(o.total), style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w900, fontSize: 20, fontFeatures: St.tab)),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            if (o.status == '準備中')
              OutlinedButton(
                onPressed: () async {
                  if (await confirm(context, '取り置きを取り消しますか？', '在庫と受取の枠が戻ります。', ok: '取り消す')) c.cancelOrder(o.id);
                },
                child: const Text('取り置きを取り消す'),
              ),
          ]),
        );
      },
    );
  }
}

// ================================================================ 参戦記録

class _Records extends StatelessWidget {
  const _Records({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final all = myAttends(s).where((a) => s.follows.contains(a.tenantId)).toList();
    final year = all.where((a) => a.at.year == s.now.year).length;
    final venues = all.map((a) => showById(s, a.showId).venueId).toSet().length;
    return ListView(padding: EdgeInsets.zero, children: [
      _Top(c: c, title: '参戦記録', sub: 'チェックインした現場が、半券になって残ります'),
      Padding(
        padding: _pad,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 10),
          Row(children: [_big('${all.length}', '記録した参戦'), _big('$year', '${s.now.year}年'), _big('$venues', '行った会場')]),
          for (final id in s.follows) _RankRow(c: c, tenantId: id),
          const StHead('半券コレクション'),
          if (all.isEmpty) const Velvet(child: Text('会場でチェックインすると、ここに半券が増えていきます', style: TextStyle(color: St.sub))),
          for (final a in all)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(onTap: () => _go(context, _AttendDetail(c: c, attendId: a.id)), child: AttendStub(c: c, a: a)),
            ),
        ]),
      ),
    ]);
  }

  Widget _big(String n, String label) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(n, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, height: 1.1, fontFeatures: St.tab)),
          Text(label, style: const TextStyle(color: St.sub, fontSize: 12)),
        ]),
      );
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.c, required this.tenantId});
  final AppController c;
  final String tenantId;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, tenantId);
    final f = fanOf(s, s.me, tenantId);
    final v = f?.visits ?? 0;
    final ri = rankIndex(v);
    final need = toNextRank(v);
    final lo = rankFrom[ri];
    final hi = ri < rankFrom.length - 1 ? rankFrom[ri + 1] : v;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(children: [
        Container(width: 4, height: 42, decoration: BoxDecoration(color: Color(t.color), borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis)),
              Text(ranks[ri], style: TextStyle(fontWeight: FontWeight.w900, color: rankColors[ri])),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(value: hi == lo ? 1.0 : (v - lo) / (hi - lo), minHeight: 6, backgroundColor: St.velvet2, color: rankColors[ri]),
            ),
            const SizedBox(height: 3),
            Text(need == 0 ? '参戦$v回　最高ランク' : '参戦$v回　${ranks[ri + 1]}まであと$need回', style: const TextStyle(fontSize: 11.5, color: St.sub)),
          ]),
        ),
      ]),
    );
  }
}

/// 参戦の半券（横長）
class AttendStub extends StatelessWidget {
  const AttendStub({super.key, required this.c, required this.a});
  final AppController c;
  final Attend a;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final sh = showById(s, a.showId);
    final t = tenantById(s, a.tenantId);
    final col = Color(t.color);
    return LayoutBuilder(builder: (context, box) {
      return ClipPath(
        clipper: StubClipper(box.maxWidth - 84),
        child: SizedBox(
          height: 120,
          child: Stack(children: [
            Positioned.fill(child: Container(color: St.paper, child: CustomPaint(painter: PaperGrain(a.id.hashCode)))),
            Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 8, color: col)),
            Row(children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 10, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.name, style: TextStyle(color: Color.lerp(col, St.paperInk, .25), fontWeight: FontWeight.w900, fontSize: 11.5)),
                    Text(sh.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w900, fontSize: 15, height: 1.3)),
                    const Spacer(),
                    Row(children: [
                      Expanded(
                        child: Text('${a.at.year}.${a.at.month}.${a.at.day}　${venueById(s, sh.venueId).name}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: St.paperSub, fontSize: 11.5)),
                      ),
                      if (a.rating > 0) Text('★' * a.rating, style: const TextStyle(color: Color(0xFFE0A100), fontSize: 11)),
                    ]),
                  ]),
                ),
              ),
              const Perforation(),
              SizedBox(
                width: 82,
                child: Stack(alignment: Alignment.center, children: [
                  Positioned(
                    top: 12,
                    child: Column(children: [
                    const Text('通算', style: TextStyle(color: St.paperSub, fontSize: 10, fontWeight: FontWeight.w700)),
                    Text('${a.nth}', style: const TextStyle(color: St.paperInk, fontSize: 34, fontWeight: FontWeight.w900, height: 1.05, fontFeatures: St.tab)),
                    const Text('回目', style: TextStyle(color: St.paperSub, fontSize: 10, fontWeight: FontWeight.w700)),
                  ]),
                  ),
                  Positioned(bottom: 10, child: Stamp(text: '入場済', color: col, size: .6)),
                ]),
              ),
            ]),
          ]),
        ),
      );
    });
  }
}

/// 参戦の詳細。半券をめくると裏に参戦メモ
class _AttendDetail extends StatefulWidget {
  const _AttendDetail({required this.c, required this.attendId, this.fresh = false});
  final AppController c;
  final String attendId;
  final bool fresh;
  @override
  State<_AttendDetail> createState() => _AttendDetailState();
}

class _AttendDetailState extends State<_AttendDetail> with SingleTickerProviderStateMixin {
  late final AnimationController flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final Attend a = widget.c.s.attends.firstWhere((x) => x.id == widget.attendId);
  late int rating = a.rating;
  late final TextEditingController best = TextEditingController(text: a.best);
  late final TextEditingController memo = TextEditingController(text: a.memo);

  @override
  void dispose() {
    flip.dispose();
    best.dispose();
    memo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final f = fanOf(s, s.me, a.tenantId);
    final v = f?.visits ?? a.nth;
    final sh = showById(s, a.showId);
    final col = tc(s, a.tenantId);
    return Scaffold(
      appBar: AppBar(title: const Text('参戦カード')),
      body: _Spotlit(
        color: col,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
          if (widget.fresh)
            Text('参戦おめでとう！\n通算${a.nth}回目の半券が届きました', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.5)),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: widget.fresh ? 0.0 : 1.0, end: 1.0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (_, k, child) => Transform.translate(offset: Offset(0, (1 - k) * 80), child: Opacity(opacity: k.clamp(0.0, 1.0).toDouble(), child: child)),
            child: GestureDetector(
              onTap: () => flip.isCompleted ? flip.reverse() : flip.forward(),
              child: AnimatedBuilder(
                animation: flip,
                builder: (_, __) {
                  final ang = flip.value * math.pi;
                  final back = ang > math.pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .0012)
                      ..rotateX(ang),
                    child: back ? Transform(alignment: Alignment.center, transform: Matrix4.rotationX(math.pi), child: _back(sh)) : AttendStub(c: c, a: a),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text('半券をタップすると裏返ります', textAlign: TextAlign.center, style: TextStyle(color: St.sub, fontSize: 12)),
          const SizedBox(height: 18),
          Text('${tenantById(s, a.tenantId).name}のファンランク：${rankOf(v)}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900)),
          if (toNextRank(v) > 0) Text('${ranks[rankIndex(v) + 1]}まであと${toNextRank(v)}回', textAlign: TextAlign.center, style: const TextStyle(color: St.sub)),
          const StHead('参戦メモ'),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(onPressed: () => setState(() => rating = i), icon: Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded, color: St.spot, size: 34)),
          ]),
          const SizedBox(height: 8),
          TextField(controller: best, decoration: const InputDecoration(labelText: 'いちばん良かった曲・場面')),
          const SizedBox(height: 10),
          TextField(controller: memo, maxLines: 4, decoration: const InputDecoration(labelText: 'メモ（あとで読み返す自分へ）')),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final first = a.rating == 0 && a.best.isEmpty && a.memo.isEmpty;
              c.saveMemo(a.id, rating, best.text, memo.text);
              c.say(first ? '参戦メモを残しました　+15pt' : '参戦メモを更新しました');
              setState(() {});
              flip.forward();
            },
            child: const Text('メモを残す'),
          ),
        ]),
      ),
    );
  }

  Widget _back(Show sh) {
    return Container(
      height: 120,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: BoxDecoration(color: St.paper, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(sh.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w900))),
          Text('★' * a.rating + '☆' * (5 - a.rating), style: const TextStyle(color: Color(0xFFE0A100))),
        ]),
        const SizedBox(height: 4),
        if (a.best.isNotEmpty) Text('ベスト：${a.best}', style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w700, fontSize: 13)),
        Expanded(
          child: Text(a.memo.isEmpty ? 'まだメモがありません。下で書き残せます。' : a.memo,
              overflow: TextOverflow.fade, style: const TextStyle(color: St.paperSub, fontSize: 12.5, height: 1.6)),
        ),
      ]),
    );
  }
}

// ================================================================ 応援モード（ペンライト）

class _CheerMode extends StatefulWidget {
  const _CheerMode({required this.c, required this.showId});
  final AppController c;
  final String showId;
  @override
  State<_CheerMode> createState() => _CheerModeState();
}

class _CheerModeState extends State<_CheerMode> with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  int pick = 0;
  int mine = 0;
  final bursts = <int>[];

  @override
  void dispose() {
    pulse.dispose();
    widget.c.saveCheers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final sh = showById(s, widget.showId);
    final t = tenantById(s, sh.tenantId);
    final ms = t.members.isEmpty ? [Member(name: t.name, color: t.color)] : t.members;
    final m = ms[pick % ms.length];
    final col = Color(m.color);
    final light = col.computeLuminance() > .6;
    final fg = light ? St.paperInk : Colors.white;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              c.cheer(1);
              setState(() {
                mine++;
                bursts.add(mine);
                if (bursts.length > 6) bursts.removeAt(0);
              });
            },
            child: AnimatedBuilder(
              animation: pulse,
              builder: (_, __) => Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: .9 + pulse.value * .35,
                    colors: [Color.lerp(col, Colors.white, .35)!, col, Color.lerp(col, Colors.black, .55)!],
                    stops: const [0, .55, 1],
                  ),
                ),
              ),
            ),
          ),
        ),
        for (final b in bursts) _Burst(key: ValueKey(b), seed: b, color: fg),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: fg)),
              Expanded(child: Text(sh.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w800))),
              const SizedBox(width: 48),
            ]),
            const Spacer(),
            IgnorePointer(
              child: Column(children: [
                Text(m.name, style: TextStyle(color: fg, fontSize: 40, fontWeight: FontWeight.w900)),
                Text('画面をタップして応援', style: TextStyle(color: fg.withValues(alpha: .8))),
                const SizedBox(height: 18),
                Text('${venueCheers(s, sh)}', style: TextStyle(color: fg, fontSize: 30, fontWeight: FontWeight.w900, fontFeatures: St.tab)),
                Text('会場みんなの応援　あなた $mine回', style: TextStyle(color: fg.withValues(alpha: .8), fontSize: 12)),
              ]),
            ),
            const Spacer(),
            Container(
              height: 78,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(22)),
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < ms.length; i++)
                  GestureDetector(
                    onTap: () => setState(() => pick = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      child: Column(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: i == pick ? 34 : 28,
                          height: i == pick ? 34 : 28,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Color(ms[i].color), border: Border.all(color: Colors.white, width: i == pick ? 3 : 0)),
                        ),
                        const SizedBox(height: 2),
                        Text(ms[i].name, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// タップした瞬間に浮かぶハート
class _Burst extends StatelessWidget {
  const _Burst({super.key, required this.seed, required this.color});
  final int seed;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final r = math.Random(seed);
    final x = r.nextDouble() * 1.4 - .7;
    final size = 26 + r.nextDouble() * 20;
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          builder: (_, k, __) => Align(
            alignment: Alignment(x, .35 - k * .9),
            child: Opacity(opacity: (1 - k).clamp(0.0, 1.0).toDouble(), child: Icon(Icons.favorite_rounded, color: color.withValues(alpha: .9), size: size)),
          ),
        ),
      ),
    );
  }
}

// ================================================================ マイページ・特典

class _MyPage extends StatefulWidget {
  const _MyPage({required this.c});
  final AppController c;
  @override
  State<_MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<_MyPage> {
  final pc = PageController(viewportFraction: .9);
  int page = 0;
  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final ids = s.follows;
    if (page >= ids.length) page = 0;
    final letters = s.letters.where((l) => l.fanId == s.me).toList();
    final orders = myOrders(s);
    return ListView(padding: EdgeInsets.zero, children: [
      _Top(c: c, title: 'マイページ', sub: '${s.myName}　${s.me}'),
      const SizedBox(height: 10),
      SizedBox(
        height: 214,
        child: PageView(
          controller: pc,
          onPageChanged: (i) => setState(() => page = i),
          children: [for (final id in ids) Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: _MemberCard(c: c, tenantId: id))],
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < ids.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: i == page ? 18 : 6,
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(color: i == page ? St.spot : St.line, borderRadius: BorderRadius.circular(9)),
          ),
      ]),
      Padding(
        padding: _pad,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 12),
          _menu(Icons.card_giftcard_rounded, 'ポイントで特典に応募', '${myPoints(s)}pt　お見送り会・サイン入りポスターなど', () => _go(context, _Rewards(c: c)), hi: true),
          _menu(Icons.inventory_2_outlined, 'グッズの取り置き', orders.isEmpty ? 'まだありません' : '${orders.length}件', orders.isEmpty ? null : () => _go(context, _OrderList(c: c))),
          _menu(Icons.mail_outline_rounded, '送った応援レター', letters.isEmpty ? 'まだありません' : '${letters.length}通　ハート ${letters.where((l) => l.heartAt != null).length}',
              () => _go(context, _MyLetters(c: c))),
          _menu(Icons.local_offer_outlined, 'クーポン', '${myCoupons(s).length}枚', () => _go(context, _Coupons(c: c))),
          const StHead('設定'),
          Velvet(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              SwitchListTile(value: s.notif, onChanged: c.setNotif, title: const Text('プッシュ通知'), subtitle: const Text('リマインド・受取準備・投稿・ハート', style: TextStyle(color: St.sub))),
              ListTile(
                leading: const Icon(Icons.favorite_border_rounded),
                title: const Text('推しの追加・変更'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _go(context, _PickOshi(c: c)),
              ),
              ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: const Text('ログアウト'),
                onTap: () async {
                  if (await confirm(context, 'ログアウトしますか？', '参戦記録やポイントはアカウントに残ります。', ok: 'ログアウト')) c.logout();
                },
              ),
            ]),
          ),
        ]),
      ),
    ]);
  }

  Widget _menu(IconData i, String t, String sub, VoidCallback? on, {bool hi = false}) => Velvet(
        onTap: on,
        glow: hi ? St.spot : null,
        child: Row(children: [
          Icon(i, color: hi ? St.spot : St.text),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: const TextStyle(fontWeight: FontWeight.w900)),
              Text(sub, style: const TextStyle(color: St.sub, fontSize: 12)),
            ]),
          ),
          if (on != null) const Icon(Icons.chevron_right_rounded, color: St.sub),
        ]),
      );
}

/// 会員証。団体の色の照明が差すカード
class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.c, required this.tenantId});
  final AppController c;
  final String tenantId;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, tenantId);
    final f = fanOf(s, s.me, tenantId);
    final col = Color(t.color);
    final v = f?.visits ?? 0;
    final ri = rankIndex(v);
    return GestureDetector(
      onTap: () => _showMemberQr(context, t, f?.memberNo ?? ''),
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: col.withValues(alpha: .35), blurRadius: 22, offset: const Offset(0, 10))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: StageLights(color: col, seed: t.id.hashCode + 3, beams: 4))),
            Positioned(right: -20, top: -20, child: Icon(kindIcon(t.kind), size: 140, color: Colors.white.withValues(alpha: .07))),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${t.name} ファンクラブ', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: rankColors[ri], borderRadius: BorderRadius.circular(99)),
                    child: Text(ranks[ri], style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w900)),
                  ),
                ]),
                const Spacer(),
                Text(s.myName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                Text('会員番号 ${f?.memberNo ?? '-'}', style: const TextStyle(color: St.sub, fontFeatures: St.tab)),
                const SizedBox(height: 10),
                Row(children: [
                  Text('参戦 $v回', style: const TextStyle(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  const Icon(Icons.qr_code_2_rounded, size: 18, color: St.sub),
                  const Text(' タップで会員QR', style: TextStyle(color: St.sub, fontSize: 12)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _showMemberQr(BuildContext context, Tenant t, String no) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${t.name} 会員証', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: St.paper, borderRadius: BorderRadius.circular(16)),
            child: QrImageView(data: 'STAGEPASS:MEMBER:${t.id}:$no', size: 190, backgroundColor: St.paper),
          ),
          const SizedBox(height: 8),
          Text('会員番号 $no', style: const TextStyle(color: St.sub)),
        ]),
      ),
    );
  }
}

class _Rewards extends StatelessWidget {
  const _Rewards({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final rs = s.rewards.where((r) => s.follows.contains(r.tenantId)).toList();
        return Scaffold(
          appBar: AppBar(title: const Text('特典')),
          body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
            GestureDetector(
              onTap: () => _go(context, _Points(c: c)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${myPoints(s)}', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, height: 1, fontFeatures: St.tab, color: St.spot)),
                const Text(' pt', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: St.spot)),
                const Spacer(),
                const Text('ためかた・履歴', style: TextStyle(color: St.sub, fontSize: 12)),
                const Icon(Icons.chevron_right_rounded, color: St.sub),
              ]),
            ),
            const SizedBox(height: 6),
            const Text('参戦 +100　グッズ受取 +30　レター +20　参戦メモ +15　推しチェック +10　いいね +2', style: TextStyle(color: St.sub, fontSize: 11.5)),
            const SizedBox(height: 16),
            if (rs.isEmpty) const Text('フォロー中の推しの特典はまだありません', style: TextStyle(color: St.sub)),
            for (final r in rs) _RewardCard(c: c, r: r),
          ]),
        );
      },
    );
  }
}

IconData _rewardIcon(String k) {
  switch (k) {
    case 'wave':
      return Icons.waving_hand_rounded;
    case 'sign':
      return Icons.draw_rounded;
    case 'wall':
      return Icons.wallpaper_rounded;
    case 'stage':
      return Icons.theater_comedy_rounded;
    case 'drink':
      return Icons.local_bar_rounded;
  }
  return Icons.card_giftcard_rounded;
}

class _RewardCard extends StatefulWidget {
  const _RewardCard({required this.c, required this.r});
  final AppController c;
  final Reward r;
  @override
  State<_RewardCard> createState() => _RewardCardState();
}

class _RewardCardState extends State<_RewardCard> {
  int n = 1;
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final r = widget.r;
    final col = tc(s, r.tenantId);
    final mine = myEntries(s, r);
    final closed = r.drawn || !s.now.isBefore(r.deadline);
    final won = iWon(s, r);
    String status;
    if (r.instant) {
      status = won ? '受け取り済み' : 'すぐもらえる';
    } else if (r.drawn) {
      status = mine == 0 ? '抽選終了' : (won ? '当選' : '落選');
    } else if (closed) {
      status = '受付終了';
    } else {
      status = mine > 0 ? '応募中 $mine口' : '${fmtDate(r.deadline)}まで';
    }
    return Velvet(
      glow: won ? St.spot : col,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: col.withValues(alpha: .25), borderRadius: BorderRadius.circular(14)),
            child: Icon(_rewardIcon(r.icon), color: Color.lerp(col, Colors.white, .3)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tenantById(s, r.tenantId).name, style: TextStyle(color: Color.lerp(col, Colors.white, .3), fontSize: 11.5, fontWeight: FontWeight.w800)),
              Text(r.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              Text(r.detail, style: const TextStyle(color: St.sub, fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Text('${r.cost}pt', style: const TextStyle(fontWeight: FontWeight.w900, color: St.spot, fontFeatures: St.tab)),
          Text(r.instant ? '' : '／1口　応募 ${r.entries}口', style: const TextStyle(color: St.sub, fontSize: 12, fontFeatures: St.tab)),
          const Spacer(),
          Text(status, style: TextStyle(fontWeight: FontWeight.w900, color: won ? St.spot : St.text)),
        ]),
        if (!closed && !(r.instant && won)) ...[
          const SizedBox(height: 10),
          Row(children: [
            if (!r.instant) _Stepper(value: n, max: 5, onChanged: (v) => setState(() => n = math.max(1, v))),
            if (!r.instant) const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () {
                  try {
                    c.enterReward(r.id, r.instant ? 1 : n);
                    c.say(r.instant ? '受け取りました　-${r.cost}pt' : '$n口応募しました　-${r.cost * n}pt');
                  } catch (x) {
                    _say(c, x);
                  }
                },
                child: Text(r.instant ? '${r.cost}ptで受け取る' : '${r.cost * n}ptで応募'),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final tx = myPointTx(s);
    return Scaffold(
      appBar: AppBar(title: const Text('推しポイント')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
        Text('${myPoints(s)} pt', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: St.spot, fontFeatures: St.tab)),
        const Text('ポイントは特典の応募に使えます。現場に行くほど、たくさんたまります。', style: TextStyle(color: St.sub)),
        const StHead('履歴'),
        for (final p in tx)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              SizedBox(width: 54, child: Text('${p.at.month}/${p.at.day}', style: const TextStyle(color: St.sub, fontFeatures: St.tab))),
              Expanded(child: Text(p.why)),
              Text('${p.pts > 0 ? '+' : ''}${p.pts}', style: TextStyle(fontWeight: FontWeight.w900, color: p.pts > 0 ? St.spot : St.sub, fontFeatures: St.tab)),
            ]),
          ),
      ]),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('グッズの取り置き')),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [for (final o in myOrders(c.s)) _OrderTile(c: c, o: o)]),
      ),
    );
  }
}

class _MyLetters extends StatelessWidget {
  const _MyLetters({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final ls = s.letters.where((l) => l.fanId == s.me).toList()..sort((a, b) => b.at.compareTo(a.at));
        return Scaffold(
          appBar: AppBar(title: const Text('送った応援レター')),
          body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
            FilledButton.icon(
              onPressed: () => _go(context, _LetterWrite(c: c, tenantId: s.follows.first)),
              icon: const Icon(Icons.edit_rounded),
              label: const Text('新しいレターを書く'),
            ),
            const SizedBox(height: 16),
            if (ls.isEmpty) const Text('まだレターはありません', style: TextStyle(color: St.sub)),
            for (final l in ls)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _papers[l.paper % _papers.length], borderRadius: BorderRadius.circular(6)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${l.to}へ', style: const TextStyle(color: St.paperInk, fontWeight: FontWeight.w900))),
                    Text(fmtDate(l.at), style: const TextStyle(color: St.paperSub, fontSize: 12)),
                  ]),
                  const SizedBox(height: 6),
                  Text(l.body, style: const TextStyle(color: St.paperInk, height: 1.8)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Icon(l.heartAt != null ? Icons.favorite_rounded : Icons.schedule_rounded, size: 18, color: l.heartAt != null ? const Color(0xFFD6336C) : St.paperSub),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(l.heartAt != null ? '${l.to}が読んでハートをくれました（${fmtDate(l.heartAt!)}）' : 'メンバーに届けています',
                          style: TextStyle(color: l.heartAt != null ? const Color(0xFFD6336C) : St.paperSub, fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ]),
              ),
          ]),
        );
      },
    );
  }
}

class _Coupons extends StatelessWidget {
  const _Coupons({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final cs = myCoupons(s);
    return Scaffold(
      appBar: AppBar(title: const Text('クーポン')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
        if (cs.isEmpty) const Text('使えるクーポンはありません', style: TextStyle(color: St.sub)),
        for (final x in cs)
          Velvet(
            glow: tc(s, x.tenantId),
            child: Row(children: [
              Text('${x.percent}%', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: St.spot, fontFeatures: St.tab)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(x.title, style: const TextStyle(fontWeight: FontWeight.w900)),
                  Text('${tenantById(s, x.tenantId).name}　${x.reason}　${fmtDate(x.expires)}まで', style: const TextStyle(color: St.sub, fontSize: 12)),
                  const Text('グッズの取り置き予約で使えます（会場で割引）', style: TextStyle(color: St.sub, fontSize: 11.5)),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _Notices extends StatelessWidget {
  const _Notices({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final ns = myNotices(s);
        return Scaffold(
          appBar: AppBar(title: const Text('お知らせ'), actions: [TextButton(onPressed: c.readAll, child: const Text('すべて既読'))]),
          body: ns.isEmpty
              ? const Center(child: Text('お知らせはありません', style: TextStyle(color: St.sub)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 40),
                  itemCount: ns.length,
                  itemBuilder: (_, i) {
                    final n = ns[i];
                    final col = n.tenantId == null ? St.spot : tc(s, n.tenantId!);
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => c.readNotice(n.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: col.withValues(alpha: .18)),
                            child: Icon(noticeIcon(n.kind), color: col, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w600 : FontWeight.w900, color: n.read ? St.sub : St.text)),
                              Text(n.body, style: const TextStyle(color: St.sub, fontSize: 12.5)),
                              Text(ago(n.at, s.now), style: const TextStyle(color: St.sub, fontSize: 11)),
                            ]),
                          ),
                          if (!n.read) Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 6), decoration: const BoxDecoration(color: St.spot, shape: BoxShape.circle)),
                        ]),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

IconData noticeIcon(String k) {
  switch (k) {
    case 'remind':
      return Icons.event_available_rounded;
    case 'goods':
      return Icons.shopping_bag_outlined;
    case 'attend':
      return Icons.style_rounded;
    case 'coupon':
      return Icons.card_giftcard_rounded;
    case 'campaign':
      return Icons.campaign_outlined;
    case 'post':
      return Icons.forum_rounded;
    case 'letter':
      return Icons.favorite_rounded;
  }
  return Icons.notifications_none_rounded;
}
