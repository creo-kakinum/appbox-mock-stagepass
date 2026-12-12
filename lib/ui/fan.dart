import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../controller.dart';
import '../engine.dart';
import '../models.dart';
import 'common.dart';

/// ファンアプリ（スマホ）。アプリ内の画面遷移は専用の Navigator で行う（PC表示でもスマホ枠の中で動く）
class FanApp extends StatelessWidget {
  const FanApp({super.key, required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _FanGate(c: c)));
  }
}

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
        if (!asked && !s.loggedIn) {
          return _NotifAsk(c: c, onDone: () => setState(() => asked = true));
        }
        if (!s.loggedIn) return _Login(c: c);
        if (s.follows.isEmpty) return _PickOshi(c: c, first: true);
        return _FanRoot(c: c);
      },
    );
  }
}

// ---------------------------------------------------------------- 初回起動

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: [Color(0xFF7B5CFF), Color(0xFFFF4F8B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: const Icon(Icons.confirmation_number, color: Colors.white, size: 38),
      ),
      const SizedBox(height: 12),
      const Text('STAGEPASS', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2)),
      const Text('推しの現場を、ひとつのアプリで。', style: TextStyle(color: Colors.grey)),
    ]);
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
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 40, 24, 24), children: [
          const _Brand(),
          const SizedBox(height: 28),
          const Text('はじめに', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('STAGEPASS は、アーティスト・劇団・ライブハウスの公式ファンクラブをひとつにまとめたアプリです。チケット、グッズの事前注文、参戦記録、会員証をここで使えます。'),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                Text('取得する情報', style: TextStyle(fontWeight: FontWeight.w800)),
                SizedBox(height: 6),
                Text('・会員情報（ニックネーム・会員番号）\n・参戦記録（チェックインした公演と日時）\n・会場での位置情報（チェックインのときだけ）\n・グッズの注文履歴'),
              ]),
            ),
          ),
          CheckboxListTile(
            value: a,
            onChanged: (v) => setState(() => a = v ?? false),
            title: const Text('利用規約に同意する'),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          CheckboxListTile(
            value: b,
            onChanged: (v) => setState(() => b = v ?? false),
            title: const Text('プライバシーポリシーに同意する'),
            subtitle: const Text('参戦記録は、あなたがフォローした団体だけが見られます'),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: a && b ? widget.c.agree : null, child: const Text('同意してはじめる')),
        ]),
      ),
    );
  }
}

class _NotifAsk extends StatelessWidget {
  const _NotifAsk({required this.c, required this.onDone});
  final AppController c;
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.notifications_active, size: 64, color: Color(0xFF7B5CFF)),
            const SizedBox(height: 16),
            const Text('お知らせを受け取りますか？', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('公演の前日リマインド、グッズの受取準備、会場到着時のチェックインなどをお知らせします。', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  const Text('“STAGEPASS”は通知を送信します。よろしいですか？', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('（端末の確認画面のモック）', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: OutlinedButton(
                            onPressed: () {
                              c.setNotif(false);
                              onDone();
                            },
                            child: const Text('許可しない'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: FilledButton(
                            onPressed: () {
                              c.setNotif(true);
                              onDone();
                            },
                            child: const Text('許可'))),
                  ]),
                ]),
              ),
            ),
          ]),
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
  final id = TextEditingController(text: 'F0001');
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
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 40, 24, 24), children: [
          const _Brand(),
          const SizedBox(height: 28),
          TextField(controller: id, decoration: const InputDecoration(labelText: '会員番号またはSTAGEPASS ID')),
          const SizedBox(height: 12),
          TextField(controller: pw, obscureText: true, decoration: const InputDecoration(labelText: 'パスワード')),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await showProgress(context, 'ログインしています…', ms: 700);
              setState(() => err = widget.c.login(id.text, pw.text));
            },
            child: const Text('ログイン'),
          ),
          const SizedBox(height: 8),
          const Text('モック：F0001 / 0000 が入力済みです。別の団体のファンクラブに入っていても、ひとつのIDで使えます。',
              style: TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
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
    sel = s.follows.isNotEmpty ? s.follows.toSet() : s.fans.where((f) => f.id == AppState.me).map((f) => f.tenantId).toSet();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.c.s;
    return Scaffold(
      appBar: widget.first ? null : AppBar(title: const Text('推しの設定')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 24), children: [
          if (widget.first) const Text('推しを選んでください', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const Text('選んだ団体のファンクラブ会員証・公演・グッズがアプリに表示されます。あとから変えられます。', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          for (final t in s.tenants)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: sel.contains(t.id) ? Color(t.color) : Theme.of(context).dividerColor, width: sel.contains(t.id) ? 2 : 1),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() => sel.contains(t.id) ? sel.remove(t.id) : sel.add(t.id)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    TenantMark(t: t, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(child: Text(t.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                          const SizedBox(width: 6),
                          Pill(t.kind, color: Color(t.color)),
                        ]),
                        Text(t.catchCopy, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        if (fanOf(s, AppState.me, t.id) != null)
                          const Text('ファンクラブ会員', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                    Icon(sel.contains(t.id) ? Icons.check_circle : Icons.circle_outlined, color: sel.contains(t.id) ? Color(t.color) : Colors.grey),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: sel.isEmpty
                ? null
                : () {
                    widget.c.saveFollows(s.tenants.where((t) => sel.contains(t.id)).map((t) => t.id).toList());
                    if (!widget.first) Navigator.pop(context);
                  },
            child: Text(sel.isEmpty ? '1つ以上選んでください' : '${sel.length}つの団体をフォローする'),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- メイン

class _FanRoot extends StatelessWidget {
  const _FanRoot({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final unread = myNotices(s).where((n) => !n.read).length;
    const titles = ['ホーム', '公演', 'グッズ', '参戦記録', '会員証'];
    final pages = [_Home(c: c), _Shows(c: c), _Goods(c: c), _Records(c: c), _Cards(c: c)];
    return Scaffold(
      appBar: AppBar(
        title: Text(c.fanTab == 0 ? 'STAGEPASS' : titles[c.fanTab]),
        actions: [
          IconButton(
            tooltip: 'お知らせ',
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _Notices(c: c))),
            icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_outlined)),
          ),
        ],
      ),
      body: pages[c.fanTab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: c.fanTab,
        onDestinationSelected: c.openTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'ホーム'),
          NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: '公演'),
          NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), selectedIcon: Icon(Icons.shopping_bag), label: 'グッズ'),
          NavigationDestination(icon: Icon(Icons.style_outlined), selectedIcon: Icon(Icons.style), label: '参戦記録'),
          NavigationDestination(icon: Icon(Icons.badge_outlined), selectedIcon: Icon(Icons.badge), label: '会員証'),
        ],
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final next = upcoming(s, s.follows);
    // 会場チェックインできる公演
    Show? live;
    String? liveWhy;
    for (final sh in next) {
      if (myTicket(s, sh.id) != null && entryOpen(s, sh) && !s.attends.any((a) => a.fanId == AppState.me && a.showId == sh.id)) {
        live = sh;
        liveWhy = checkinBlock(s, sh);
        break;
      }
    }
    final mine = next.where((sh) => myTicket(s, sh.id) != null).toList();
    final orders = myOrders(s).where((o) => o.status == '準備中' || o.status == '受取可能').toList();
    final coupons = myCoupons(s).where((x) => s.follows.contains(x.tenantId)).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      Text('こんにちは、${s.myName}さん', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      Text('通算 ${myAttends(s).length} 回参戦 ・ ${s.follows.length}つの推しをフォロー中', style: const TextStyle(color: Colors.grey)),
      if (live != null) ...[
        const SizedBox(height: 12),
        _CheckinCard(c: c, sh: live, why: liveWhy),
      ],
      SectionTitle('次の現場', trailing: TextButton(onPressed: () => c.openTab(1), child: const Text('公演一覧'))),
      if (mine.isEmpty)
        const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('チケットを持っている公演はまだありません。「公演」から申し込めます。')))
      else
        for (final sh in mine.take(2)) _NextShowCard(c: c, sh: sh),
      if (orders.isNotEmpty) ...[
        const SectionTitle('グッズの事前注文'),
        for (final o in orders) _OrderTile(c: c, o: o),
      ],
      if (coupons.isNotEmpty) ...[
        const SectionTitle('使えるクーポン'),
        for (final cp in coupons) _CouponTile(c: c, cp: cp),
      ],
      SectionTitle('推しのファンランク', trailing: TextButton(onPressed: () => c.openTab(3), child: const Text('参戦記録'))),
      for (final id in s.follows) _RankRow(c: c, tenantId: id),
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
    final col = tenantColor(c.s, sh.tenantId);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [col, Color.lerp(col, const Color(0xFF14121C), .55)!]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.place, color: Colors.white, size: 18),
          SizedBox(width: 4),
          Text('本日の現場', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 4),
        Text(sh.title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
        Text('${venueById(c.s, sh.venueId).name}  開場 ${fmtTime(sh.doors)} / 開演 ${fmtTime(sh.start)}', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF14121C)),
            onPressed: why != null
                ? null
                : () async {
                    await showProgress(context, '位置情報を確認しています…', ms: 900);
                    c.checkin(sh.id);
                    if (context.mounted) {
                      final a = myAttends(c.s).first;
                      await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _AttendDetail(c: c, a: a, fresh: true)));
                    }
                  },
            icon: const Icon(Icons.how_to_reg),
            label: const Text('チェックインして参戦カードをもらう'),
          ),
        ),
        if (why != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(why!, style: const TextStyle(color: Colors.white70, fontSize: 12))),
      ]),
    );
  }
}

class _NextShowCard extends StatelessWidget {
  const _NextShowCard({required this.c, required this.sh});
  final AppController c;
  final Show sh;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, sh.tenantId);
    final days = dayOf(sh.start).difference(dayOf(s.now)).inDays;
    final ordered = s.orders.any((o) => o.fanId == AppState.me && o.showId == sh.id && o.status != 'キャンセル');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _ShowDetail(c: c, showId: sh.id))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              TenantMark(t: t, size: 34),
              const SizedBox(width: 10),
              Expanded(child: Text(t.name, style: TextStyle(fontWeight: FontWeight.w800, color: Color(t.color)))),
              Pill(days <= 0 ? '本日' : 'あと$days日', color: Color(t.color), filled: days <= 1),
            ]),
            const SizedBox(height: 8),
            Text(sh.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text('${fmtDate(sh.start)} 開場${fmtTime(sh.doors)} ／ ${venueById(s, sh.venueId).name}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showTicket(context, c, sh.id),
                  icon: const Icon(Icons.qr_code_2, size: 18),
                  label: const Text('電子チケット'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ordered
                    ? OutlinedButton.icon(onPressed: () => c.openTab(2), icon: const Icon(Icons.check, size: 18), label: const Text('注文済み'))
                    : FilledButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _OrderPage(c: c, showId: sh.id))),
                        icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                        label: const Text('グッズ予約'),
                      ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.c, required this.tenantId});
  final AppController c;
  final String tenantId;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, tenantId);
    final f = fanOf(s, AppState.me, tenantId);
    final v = f?.visits ?? 0;
    final ri = rankIndex(v);
    final need = toNextRank(v);
    final lo = rankFrom[ri];
    final hi = ri < rankFrom.length - 1 ? rankFrom[ri + 1] : v;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          TenantMark(t: t, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis)),
                Pill(ranks[ri], color: rankColors[ri], filled: true),
              ]),
              const SizedBox(height: 6),
              Bar(ratio: hi == lo ? 1.0 : (v - lo) / (hi - lo), color: Color(t.color)),
              const SizedBox(height: 4),
              Text(need == 0 ? '参戦$v回・最高ランクです' : '参戦$v回・${ranks[ri + 1]}まであと$need回', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _CouponTile extends StatelessWidget {
  const _CouponTile({required this.c, required this.cp});
  final AppController c;
  final Coupon cp;
  @override
  Widget build(BuildContext context) {
    final col = tenantColor(c.s, cp.tenantId);
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: col.withValues(alpha: .15), child: Text('${cp.percent}%', style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 13))),
        title: Text(cp.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${tenantById(c.s, cp.tenantId).name} ・ ${cp.reason} ・ ${fmtDate(cp.expires)}まで'),
      ),
    );
  }
}

// ---------------------------------------------------------------- 公演

class _Shows extends StatelessWidget {
  const _Shows({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final list = upcoming(s, s.follows);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      const Text('フォロー中の団体の、これからの公演', style: TextStyle(color: Colors.grey)),
      const SizedBox(height: 8),
      if (list.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('予定されている公演はありません'))),
      for (final sh in list) _ShowTile(c: c, sh: sh),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _PickOshi(c: c))),
        icon: const Icon(Icons.favorite_border, size: 18),
        label: const Text('推しを追加・変更'),
      ),
    ]);
  }
}

class _ShowTile extends StatelessWidget {
  const _ShowTile({required this.c, required this.sh});
  final AppController c;
  final Show sh;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, sh.tenantId);
    final has = myTicket(s, sh.id) != null;
    final left = sh.capacity - sh.sold;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _ShowDetail(c: c, showId: sh.id))),
        child: Row(children: [
          Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 18),
            color: Color(t.color),
            child: Column(children: [
              Text('${sh.start.month}月', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              Text('${sh.start.day}', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
              Text(fmtTime(sh.start), style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(t.color))),
                Text(sh.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(venueById(s, sh.venueId).name, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, children: [
                  if (has) const Pill('チケットあり', color: Color(0xFF1E9E5A)),
                  if (!has && left <= 0) const Pill('完売', color: Colors.grey),
                  if (!has && left > 0 && left < sh.capacity * 0.1) Pill('残りわずか', color: Color(t.color)),
                  if (!has && left > 0) Pill(sh.price == 0 ? '無料' : yen(sh.price), color: Colors.grey),
                ]),
              ]),
            ),
          ),
          const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.chevron_right, color: Colors.grey)),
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
        final tk = myTicket(s, sh.id);
        final left = sh.capacity - sh.sold;
        final ended = !sh.end.isAfter(s.now);
        return Scaffold(
          appBar: AppBar(title: Text(t.name)),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(colors: [Color(t.color), Color.lerp(Color(t.color), const Color(0xFF14121C), .6)!]),
              ),
              child: Center(child: Icon(kindIcon(t.kind), size: 56, color: Colors.white.withValues(alpha: .9))),
            ),
            const SizedBox(height: 12),
            Text(sh.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            _info(Icons.event, fmtFull(sh.start), '開場 ${fmtTime(sh.doors)} ／ 開演 ${fmtTime(sh.start)}'),
            _info(Icons.place_outlined, venueById(s, sh.venueId).name, venueById(s, sh.venueId).area),
            _info(Icons.confirmation_number_outlined, sh.price == 0 ? '無料' : yen(sh.price), '販売 ${sh.sold}/${sh.capacity}'),
            const SizedBox(height: 12),
            if (tk != null)
              FilledButton.icon(onPressed: () => showTicket(context, c, sh.id), icon: const Icon(Icons.qr_code_2), label: Text('電子チケットを表示（${tk.seat}）'))
            else if (ended)
              const FilledButton(onPressed: null, child: Text('終了した公演です'))
            else if (left <= 0)
              const FilledButton(onPressed: null, child: Text('完売しました'))
            else
              FilledButton(
                onPressed: () async {
                  final ok = await confirm(context, 'チケットを購入', '「${sh.title}」\n${fmtFull(sh.start)}\n${yen(sh.price)}（登録済みのカード ****1234 で決済）',
                      ok: '購入する');
                  if (!ok || !context.mounted) return;
                  await showProgress(context, '決済しています…（モック）');
                  try {
                    c.buyTicket(sh.id);
                    if (context.mounted) showTicket(context, c, sh.id);
                  } catch (x) {
                    c.say(x.toString());
                  }
                },
                child: Text('チケットを購入（${sh.price == 0 ? '無料' : yen(sh.price)}）'),
              ),
            const SizedBox(height: 8),
            if (!ended)
              OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _OrderPage(c: c, showId: sh.id))),
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('この公演のグッズを事前注文'),
              ),
            const SectionTitle('この公演の物販'),
            const Text('事前注文すると、指定した時間に「事前注文受取」レーンで受取QRを見せるだけで受け取れます。物販の行列に並ぶ必要はありません。', style: TextStyle(fontSize: 13)),
          ]),
        );
      },
    );
  }

  Widget _info(IconData i, String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 20, color: Colors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(b, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
          ),
        ]),
      );
}

/// 電子チケット（入場QR）
void showTicket(BuildContext context, AppController c, String showId) {
  final s = c.s;
  final sh = showById(s, showId);
  final tk = myTicket(s, showId);
  if (tk == null) return;
  final t = tenantById(s, sh.tenantId);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t.name, style: TextStyle(fontWeight: FontWeight.w800, color: Color(t.color))),
          Text(sh.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          Text('${fmtFull(sh.start)} ／ ${tk.seat}', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          Opacity(
            opacity: tk.used ? .3 : 1,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: QrImageView(data: 'STAGEPASS:TICKET:${tk.id}', size: 200, backgroundColor: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(tk.used ? '入場済みです' : '入場ゲートでこのQRを見せてください。読み取ると参戦カードが届きます。', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text('チケット番号 ${tk.id}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ]),
      ),
    ),
  );
}

// ---------------------------------------------------------------- グッズ

class _Goods extends StatelessWidget {
  const _Goods({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final orders = myOrders(s);
    final shows = upcoming(s, s.follows);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      const SectionTitle('注文したグッズ'),
      if (orders.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('まだ注文はありません'))),
      for (final o in orders) _OrderTile(c: c, o: o),
      const SectionTitle('事前注文できる公演'),
      for (final sh in shows)
        Card(
          child: ListTile(
            leading: TenantMark(t: tenantById(s, sh.tenantId), size: 36),
            title: Text(sh.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${fmtDate(sh.start)} ${venueById(s, sh.venueId).name}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _OrderPage(c: c, showId: sh.id))),
          ),
        ),
    ]);
  }
}

Color _statusColor(String st) {
  switch (st) {
    case '受取可能':
      return const Color(0xFF1E9E5A);
    case '受取済':
      return Colors.grey;
    case 'キャンセル':
      return Colors.redAccent;
  }
  return const Color(0xFFE08A00);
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
    return Card(
      child: ListTile(
        leading: Icon(o.status == '受取可能' ? Icons.qr_code_2 : Icons.shopping_bag_outlined, color: _statusColor(o.status), size: 30),
        title: Text('${sh.title}（${o.items}点）', style: const TextStyle(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${fmtDate(sl.start)} ${fmtTime(sl.start)}〜${fmtTime(sl.end)} 受取 ・ ${yen(o.total)}'),
        trailing: Pill(o.status, color: _statusColor(o.status)),
        onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _OrderDetail(c: c, orderId: o.id))),
      ),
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
        final ps = s.products.where((p) => p.tenantId == sh.tenantId).toList();
        final slots = slotsOf(s, sh.id);
        final cps = myCoupons(s, tenantId: sh.tenantId);
        if (coupon != null && !cps.any((x) => x.id == coupon)) coupon = null;
        final sub = ps.fold<int>(0, (a, p) => a + p.price * (qty[p.id] ?? 0));
        var pct = 0;
        for (final x in cps) {
          if (x.id == coupon) pct = x.percent;
        }
        final disc = sub * pct ~/ 100;
        final count = qty.values.fold<int>(0, (a, b) => a + b);
        return Scaffold(
          appBar: AppBar(title: const Text('グッズ事前注文')),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 120), children: [
            Text(t.name, style: TextStyle(fontWeight: FontWeight.w800, color: Color(t.color))),
            Text(sh.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            Text('${fmtFull(sh.start)} ／ ${venueById(s, sh.venueId).name}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SectionTitle('商品'),
            for (final p in ps)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(color: Color(t.color).withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
                      child: Icon(productIcon(p.icon), color: Color(t.color)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${yen(p.price)} ・ ${p.stock <= 0 ? '売り切れ' : (p.stock < 30 ? '残り${p.stock}' : '在庫あり')} ・ ${p.limit}点まで',
                            style: TextStyle(fontSize: 12, color: p.stock < 30 ? Colors.redAccent : Colors.grey)),
                      ]),
                    ),
                    IconButton(
                      onPressed: (qty[p.id] ?? 0) <= 0 ? null : () => setState(() => qty[p.id] = (qty[p.id] ?? 0) - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    SizedBox(width: 22, child: Text('${qty[p.id] ?? 0}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
                    IconButton(
                      onPressed: (qty[p.id] ?? 0) >= p.limit || (qty[p.id] ?? 0) >= p.stock ? null : () => setState(() => qty[p.id] = (qty[p.id] ?? 0) + 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ]),
                ),
              ),
            const SectionTitle('受取時間'),
            const Text('時間ごとに人数を区切って、物販の行列をなくします。', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            for (final sl in slots)
              Builder(builder: (_) {
                final closed = !s.now.isBefore(sl.start);
                final full = sl.left <= 0;
                final on = slot == sl.id;
                return Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14), side: BorderSide(color: on ? Color(t.color) : Theme.of(context).dividerColor, width: on ? 2 : 1)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: closed || full ? null : () => setState(() => slot = sl.id),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, color: on ? Color(t.color) : Colors.grey),
                        const SizedBox(width: 8),
                        Text('${fmtTime(sl.start)}〜${fmtTime(sl.end)}', style: TextStyle(fontWeight: FontWeight.w800, color: closed || full ? Colors.grey : null)),
                        const SizedBox(width: 12),
                        Expanded(child: Bar(ratio: sl.taken / sl.cap, color: full ? Colors.grey : Color(t.color))),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 64,
                          child: Text(closed ? '受付終了' : (full ? '満員' : '残り${sl.left}'),
                              textAlign: TextAlign.right, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: full || closed ? Colors.grey : null)),
                        ),
                      ]),
                    ),
                  ),
                );
              }),
            if (cps.isNotEmpty) ...[
              const SectionTitle('クーポン'),
              for (final x in cps)
                CheckboxListTile(
                  value: coupon == x.id,
                  onChanged: (v) => setState(() => coupon = v == true ? x.id : null),
                  title: Text(x.title),
                  subtitle: Text('${fmtDate(x.expires)}まで'),
                  contentPadding: EdgeInsets.zero,
                ),
            ],
          ]),
          bottomSheet: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, border: Border(top: BorderSide(color: Theme.of(context).dividerColor))),
            child: SafeArea(
              top: false,
              child: Row(children: [
                Expanded(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$count点 ${disc > 0 ? '（-${yen(disc)}）' : ''}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    Text(yen(sub - disc), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  ]),
                ),
                FilledButton(
                  onPressed: count == 0 || slot == null
                      ? null
                      : () async {
                          var p2 = 0;
                          for (final x in myCoupons(c.s, tenantId: sh.tenantId)) {
                            if (x.id == coupon) p2 = x.percent;
                          }
                          final sub2 = ps.fold<int>(0, (a, p) => a + p.price * (qty[p.id] ?? 0));
                          final pay = sub2 - sub2 * p2 ~/ 100;
                          final ok = await confirm(context, '注文を確定', '合計 ${yen(pay)}\n受取 ${fmtTime(slotById(s, slot!).start)}〜\n登録済みのカード ****1234 で決済します（モック）',
                              ok: '確定する');
                          if (!ok || !context.mounted) return;
                          await showProgress(context, '決済しています…（モック）');
                          try {
                            final o = c.placeOrder(sh.id, slot!, Map<String, int>.from(qty), coupon);
                            if (context.mounted) {
                              Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => _OrderDetail(c: c, orderId: o.id, fresh: true)));
                            }
                          } catch (x) {
                            c.say(x.toString());
                          }
                        },
                  child: Text(slot == null ? '受取時間を選ぶ' : '注文する'),
                ),
              ]),
            ),
          ),
        );
      },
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
        final col = tenantColor(s, sh.tenantId);
        final active = o.status == '準備中' || o.status == '受取可能';
        return Scaffold(
          appBar: AppBar(title: const Text('受取QR')),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            if (fresh)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF1E9E5A).withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
                child: const Row(children: [
                  Icon(Icons.check_circle, color: Color(0xFF1E9E5A)),
                  SizedBox(width: 8),
                  Expanded(child: Text('注文を受け付けました。当日はこのQRを見せるだけで受け取れます。', style: TextStyle(fontWeight: FontWeight.w700))),
                ]),
              ),
            Center(child: Pill(o.status, color: _statusColor(o.status), filled: true)),
            const SizedBox(height: 10),
            Center(
              child: Opacity(
                opacity: active ? 1 : .3,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: col, width: 3)),
                  child: QrImageView(data: 'STAGEPASS:ORDER:${o.id}', size: 190, backgroundColor: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(child: Text('注文番号 ${o.id}', style: const TextStyle(color: Colors.grey))),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(sh.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('受取：${fmtDate(sl.start)} ${fmtTime(sl.start)}〜${fmtTime(sl.end)}（物販「事前注文受取」レーン）', style: const TextStyle(fontSize: 13)),
                  const Divider(height: 20),
                  for (final l in o.lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        Expanded(child: Text('${productById(s, l.productId).name} × ${l.qty}')),
                        Text(yen(l.price * l.qty)),
                      ]),
                    ),
                  if (o.discount > 0) Row(children: [const Expanded(child: Text('クーポン割引')), Text('-${yen(o.discount)}')]),
                  const Divider(height: 20),
                  Row(children: [
                    const Expanded(child: Text('合計', style: TextStyle(fontWeight: FontWeight.w800))),
                    Text(yen(o.total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  ]),
                  if (o.pickedAt != null) Text('受取日時 ${fmtDateTime(o.pickedAt!)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ]),
              ),
            ),
            if (o.status == '準備中')
              OutlinedButton(
                onPressed: () async {
                  if (await confirm(context, '注文を取り消しますか？', '決済は取り消され、在庫と受取枠が戻ります。', ok: '取り消す')) {
                    c.cancelOrder(o.id);
                  }
                },
                child: const Text('注文を取り消す'),
              ),
          ]),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- 参戦記録

class _Records extends StatelessWidget {
  const _Records({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final all = myAttends(s).where((a) => s.follows.contains(a.tenantId)).toList();
    final year = all.where((a) => a.at.year == s.now.year).length;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Row(children: [
        Expanded(child: Kpi(label: '通算参戦', value: '${all.length}回')),
        const SizedBox(width: 8),
        Expanded(child: Kpi(label: '${s.now.year}年', value: '$year回')),
        const SizedBox(width: 8),
        Expanded(child: Kpi(label: '行った会場', value: '${all.map((a) => showById(s, a.showId).venueId).toSet().length}か所')),
      ]),
      for (final id in s.follows) _RankRow(c: c, tenantId: id),
      const SectionTitle('参戦カード'),
      if (all.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('会場でチェックインすると、ここに参戦カードが増えていきます'))),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .72,
        children: [
          for (final a in all)
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _AttendDetail(c: c, a: a))),
              child: AttendCard(c: c, a: a, small: true),
            ),
        ],
      ),
    ]);
  }
}

/// デジタル参戦カード
class AttendCard extends StatelessWidget {
  const AttendCard({super.key, required this.c, required this.a, this.small = false});
  final AppController c;
  final Attend a;
  final bool small;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final sh = showById(s, a.showId);
    final t = tenantById(s, a.tenantId);
    final col = Color(t.color);
    final f = small ? 1.0 : 1.6;
    return Container(
      padding: EdgeInsets.all(12 * f),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16 * f),
        gradient: LinearGradient(
          colors: [col, Color.lerp(col, const Color(0xFF7B5CFF), .5)!, const Color(0xFF14121C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, .55, 1],
        ),
        boxShadow: [BoxShadow(color: col.withValues(alpha: .35), blurRadius: 14 * f, offset: Offset(0, 6 * f))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(kindIcon(t.kind), color: Colors.white, size: 16 * f),
          SizedBox(width: 4 * f),
          Expanded(
            child: Text(t.name, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11 * f), overflow: TextOverflow.ellipsis),
          ),
        ]),
        const Spacer(),
        Text('#${a.nth}', style: TextStyle(color: Colors.white, fontSize: 34 * f, fontWeight: FontWeight.w900, height: 1)),
        Text('通算${a.nth}回目の参戦', style: TextStyle(color: Colors.white70, fontSize: 10 * f)),
        SizedBox(height: 6 * f),
        Text(sh.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12 * f)),
        SizedBox(height: 4 * f),
        Text('${a.at.year}.${a.at.month}.${a.at.day}  ${venueById(s, sh.venueId).name}',
            maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white70, fontSize: 10 * f)),
      ]),
    );
  }
}

class _AttendDetail extends StatelessWidget {
  const _AttendDetail({required this.c, required this.a, this.fresh = false});
  final AppController c;
  final Attend a;
  final bool fresh;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final f = fanOf(s, AppState.me, a.tenantId);
    final v = f?.visits ?? a.nth;
    return Scaffold(
      appBar: AppBar(title: const Text('参戦カード')),
      body: ListView(padding: const EdgeInsets.fromLTRB(24, 12, 24, 24), children: [
        if (fresh) const Center(child: Text('参戦カードが届きました！', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: fresh ? 0.6 : 1.0, end: 1.0),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (_, k, child) => Transform.scale(scale: k, child: child),
          child: AspectRatio(aspectRatio: .72, child: AttendCard(c: c, a: a)),
        ),
        const SizedBox(height: 16),
        Text('記録方法：${a.how} ／ ${fmtFull(a.at)}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 8),
        Text('${tenantById(s, a.tenantId).name}のファンランク：${rankOf(v)}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
        if (toNextRank(v) > 0)
          Text('${ranks[rankIndex(v) + 1]}まであと${toNextRank(v)}回', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- 会員証・設定

class _Cards extends StatefulWidget {
  const _Cards({required this.c});
  final AppController c;
  @override
  State<_Cards> createState() => _CardsState();
}

class _CardsState extends State<_Cards> {
  int page = 0;
  final pc = PageController(viewportFraction: .92);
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
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      SizedBox(
        height: 380,
        child: PageView(
          controller: pc,
          onPageChanged: (i) => setState(() => page = i),
          children: [
            for (final id in ids) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: _MemberCard(c: c, tenantId: id)),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < ids.length; i++)
          Container(
            width: i == page ? 18 : 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(color: i == page ? Theme.of(context).colorScheme.primary : Colors.grey.withValues(alpha: .4), borderRadius: BorderRadius.circular(9)),
          ),
      ]),
      const SectionTitle('設定'),
      Card(
        child: Column(children: [
          SwitchListTile(value: s.notif, onChanged: c.setNotif, title: const Text('プッシュ通知'), subtitle: const Text('前日リマインド・グッズ受取・会場到着など')),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('推しの追加・変更'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _PickOshi(c: c))),
          ),
          ListTile(leading: const Icon(Icons.credit_card), title: const Text('お支払い方法'), subtitle: const Text('VISA ****1234（モック）')),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('ログアウト'),
            onTap: () async {
              if (await confirm(context, 'ログアウトしますか？', '参戦記録や注文はアカウントに残ります。', ok: 'ログアウト')) c.logout();
            },
          ),
        ]),
      ),
    ]);
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.c, required this.tenantId});
  final AppController c;
  final String tenantId;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, tenantId);
    final f = fanOf(s, AppState.me, tenantId);
    final col = Color(t.color);
    final v = f?.visits ?? 0;
    final ri = rankIndex(v);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(colors: [col, Color.lerp(col, const Color(0xFF14121C), .7)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(kindIcon(t.kind), color: Colors.white),
          const SizedBox(width: 6),
          Expanded(child: Text('${t.name} OFFICIAL FAN CLUB', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: rankColors[ri], borderRadius: BorderRadius.circular(99)),
            child: Text(ranks[ri], style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
          ),
        ]),
        const SizedBox(height: 10),
        Text(s.myName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
        Text('会員番号 ${f?.memberNo ?? '-'}', style: const TextStyle(color: Colors.white70)),
        const Spacer(),
        Center(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: QrImageView(data: 'STAGEPASS:MEMBER:$tenantId:${f?.memberNo ?? ''}', size: 140, backgroundColor: Colors.white),
          ),
        ),
        const Spacer(),
        Row(children: [
          Text('参戦 $v回', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          const Spacer(),
          Text('入会 ${f == null ? '-' : '${f.joined.year}.${f.joined.month}'}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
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
              ? const Center(child: Text('お知らせはありません'))
              : ListView.separated(
                  itemCount: ns.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final n = ns[i];
                    final col = n.tenantId == null ? Theme.of(context).colorScheme.primary : tenantColor(s, n.tenantId!);
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: col.withValues(alpha: .14),
                        child: Icon(_noticeIcon(n.kind), color: col, size: 20),
                      ),
                      title: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w500 : FontWeight.w800)),
                      subtitle: Text('${n.body}\n${fmtDateTime(n.at)}'),
                      isThreeLine: true,
                      trailing: n.read ? null : Container(width: 8, height: 8, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
                      onTap: () => c.readNotice(n.id),
                    );
                  },
                ),
        );
      },
    );
  }
}

IconData _noticeIcon(String k) {
  switch (k) {
    case 'remind':
      return Icons.event_available;
    case 'goods':
      return Icons.shopping_bag_outlined;
    case 'attend':
      return Icons.style;
    case 'coupon':
      return Icons.local_offer_outlined;
    case 'campaign':
      return Icons.campaign_outlined;
  }
  return Icons.notifications_none;
}
