import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../models.dart';
import 'common.dart';

/// 管理Web（団体のスタッフ・物販スタッフ・運営が使う）
class AdminApp extends StatelessWidget {
  const AdminApp({super.key, required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => c.admin == null ? _AdminLogin(c: c) : _AdminMain(c: c),
    );
  }
}

class _AdminLogin extends StatefulWidget {
  const _AdminLogin({required this.c});
  final AppController c;
  @override
  State<_AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<_AdminLogin> {
  final mail = TextEditingController(text: 'staff@luminas.example');
  final pw = TextEditingController(text: 'demo1234');
  String? err;
  @override
  void dispose() {
    mail.dispose();
    pw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.c.s;
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(20), children: [
            const Row(children: [
              Icon(Icons.space_dashboard, color: Color(0xFF7B5CFF)),
              SizedBox(width: 8),
              Text('STAGEPASS 管理', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 4),
            const Text('団体ごとに、自分たちのファン・公演・グッズだけを管理できます', style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 20),
            TextField(controller: mail, decoration: const InputDecoration(labelText: 'メールアドレス')),
            const SizedBox(height: 10),
            TextField(controller: pw, obscureText: true, decoration: const InputDecoration(labelText: 'パスワード')),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Colors.red))),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => setState(() => err = widget.c.adminLogin(mail.text, pw.text)), child: const Text('ログイン')),
            const SizedBox(height: 18),
            const Text('モック用アカウント（パスワードはすべて demo1234）', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final a in s.accounts)
                ActionChip(
                  label: Text('${a.tenantId == null ? '運営' : tenantById(s, a.tenantId!).name}・${a.role}'),
                  onPressed: () => setState(() {
                    mail.text = a.email;
                    err = null;
                  }),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

const _pages = {
  'dash': 'ダッシュボード',
  'fans': 'ファン',
  'entry': '入場受付',
  'pickup': 'グッズ受け渡し',
  'posts': 'タイムライン投稿',
  'letters': '応援レター',
  'rewards': 'ポイント特典',
  'push': 'プッシュ配信',
  'goods': 'グッズ・在庫',
  'tenants': '参加団体',
  'log': '操作ログ',
};

const _icons = {
  'dash': Icons.insights,
  'fans': Icons.groups_outlined,
  'entry': Icons.qr_code_scanner,
  'pickup': Icons.inventory_2_outlined,
  'posts': Icons.forum_outlined,
  'letters': Icons.mail_outline,
  'rewards': Icons.card_giftcard,
  'push': Icons.campaign_outlined,
  'goods': Icons.sell_outlined,
  'tenants': Icons.apartment,
  'log': Icons.receipt_long_outlined,
};

List<String> _allowed(Account a) {
  if (a.role == '物販スタッフ') return ['pickup', 'entry'];
  if (a.role == '運営') return _pages.keys.toList();
  return _pages.keys.where((k) => k != 'tenants').toList();
}

class _AdminMain extends StatefulWidget {
  const _AdminMain({required this.c});
  final AppController c;
  @override
  State<_AdminMain> createState() => _AdminMainState();
}

class _AdminMainState extends State<_AdminMain> {
  String pg = 'dash';
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final a = c.admin!;
    final keys = _allowed(a);
    if (!keys.contains(pg)) pg = keys.first;
    final s = c.s;
    final t = tenantById(s, c.adminTenant);
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 760;
      final header = Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor))),
        child: Row(children: [
          TenantMark(t: t, size: 30),
          const SizedBox(width: 8),
          Expanded(
            child: a.tenantId == null
                ? DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: c.adminTenant,
                      isExpanded: true,
                      items: [
                        for (final x in s.tenants) DropdownMenuItem(value: x.id, child: Text('${x.name}（${x.kind}）', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) {
                        if (v != null) c.selectTenant(v);
                      },
                    ),
                  )
                : Text(t.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16), overflow: TextOverflow.ellipsis),
          ),
          if (wide) Text('${a.name}（${a.role}）', style: const TextStyle(fontSize: 12, color: Colors.grey), overflow: TextOverflow.ellipsis)
          else Pill(a.role, color: Colors.grey),
          IconButton(tooltip: 'ログアウト', onPressed: c.adminLogout, icon: const Icon(Icons.logout, size: 20)),
        ]),
      );
      final content = _page(c, pg);
      if (wide) {
        return Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(children: [
            header,
            Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  width: 190,
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, border: Border(right: BorderSide(color: Theme.of(context).dividerColor))),
                  child: ListView(padding: const EdgeInsets.all(8), children: [
                    for (final k in keys)
                      ListTile(
                        dense: true,
                        selected: pg == k,
                        selectedTileColor: Theme.of(context).colorScheme.primary.withValues(alpha: .1),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        leading: Icon(_icons[k], size: 20),
                        title: Text(_pages[k]!, style: const TextStyle(fontWeight: FontWeight.w700)),
                        onTap: () => setState(() => pg = k),
                      ),
                  ]),
                ),
                Expanded(child: content),
              ]),
            ),
          ]),
        );
      }
      return Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Column(children: [
          header,
          SizedBox(
            height: 52,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), children: [
              for (final k in keys)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: pg == k,
                    avatar: Icon(_icons[k], size: 16),
                    label: Text(_pages[k]!),
                    onSelected: (_) => setState(() => pg = k),
                  ),
                ),
            ]),
          ),
          Expanded(child: content),
        ]),
      );
    });
  }

  Widget _page(AppController c, String k) {
    switch (k) {
      case 'fans':
        return _FansPage(c: c);
      case 'entry':
        return _EntryPage(c: c);
      case 'pickup':
        return _PickupPage(c: c);
      case 'push':
        return _PushPage(c: c);
      case 'posts':
        return _PostsPage(c: c);
      case 'letters':
        return _LettersPage(c: c);
      case 'rewards':
        return _RewardsPage(c: c);
      case 'goods':
        return _GoodsPage(c: c);
      case 'tenants':
        return _TenantsPage(c: c);
      case 'log':
        return _LogPage(c: c);
    }
    return _Dash(c: c, go: (p) => setState(() => pg = p));
  }
}

Widget _grid(BoxConstraints box, List<Widget> items, {double min = 170}) {
  final int n = (box.maxWidth / min).floor().clamp(1, 4).toInt();
  final rows = <Widget>[];
  for (var i = 0; i < items.length; i += n) {
    rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var j = 0; j < n; j++) ...[
        if (j > 0) const SizedBox(width: 10),
        Expanded(child: i + j < items.length ? items[i + j] : const SizedBox.shrink()),
      ],
    ]));
  }
  return Column(children: rows);
}

/// 団体の公演から、選べるもの（これからの公演）
List<Show> _tenantShows(AppState s, String tid) => upcoming(s, [tid]);

class _Dash extends StatelessWidget {
  const _Dash({required this.c, required this.go});
  final AppController c;
  final ValueChanged<String> go;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final tid = c.adminTenant;
    final t = tenantById(s, tid);
    final col = Color(t.color);
    final fs = fansOf(s, tid);
    final sup = fs.where(isSuper).length;
    final month = fs.where((f) => f.last != null && f.last!.year == s.now.year && f.last!.month == s.now.month).length;
    final sales = s.orders.where((o) => o.status != 'キャンセル' && showById(s, o.showId).tenantId == tid).fold<int>(0, (a, o) => a + o.total);
    final dist = List<int>.filled(4, 0);
    for (final f in fs) {
      dist[rankIndex(f.visits)]++;
    }
    final shows = _tenantShows(s, tid);
    final camps = s.campaigns.where((x) => x.tenantId == tid).toList();
    return LayoutBuilder(
      builder: (context, box) => ListView(padding: const EdgeInsets.all(14), children: [
        _grid(box, [
          Kpi(label: 'ファンクラブ会員', value: '${fs.length}人', sub: 'このアプリで会員証を発行'),
          Kpi(label: 'スーパーファン', value: '$sup人', sub: '参戦$superVisits回以上 or 購入${yen(superSpend)}以上', color: col),
          Kpi(label: '今月来場したファン', value: '$month人', sub: '${s.now.month}月の参戦記録'),
          Kpi(label: 'グッズ取り置き', value: yen(sales), sub: '会場で受け渡し・会計した分を含む'),
        ]),
        _grid(box, [
          Kpi(label: '今日アプリを開いたファン', value: '${(fs.length * .46).round()}人', sub: '推しチェック・タイムライン閲覧（模擬）'),
          Kpi(label: '未読の応援レター', value: '${s.letters.where((l) => l.tenantId == tid && l.heartAt == null).length}通', sub: 'ハートを返すとファンに通知', color: col),
          Kpi(label: '直近の投稿のいいね', value: '${s.posts.where((p) => p.tenantId == tid).fold<int>(0, (a, p) => a + p.likes)}', sub: 'タイムライン全体'),
          Kpi(label: '特典の応募', value: '${s.rewards.where((r) => r.tenantId == tid).fold<int>(0, (a, r) => a + r.entries)}口', sub: 'ポイントで応募'),
        ]),
        const SectionTitle('次の公演'),
        if (shows.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('予定されている公演はありません'))),
        for (final sh in shows.take(2))
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(sh.title, style: const TextStyle(fontWeight: FontWeight.w800))),
                  Text(fmtDateTime(sh.start), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  const SizedBox(width: 86, child: Text('チケット', style: TextStyle(fontSize: 12))),
                  Expanded(child: Bar(ratio: sh.sold / sh.capacity, color: col)),
                  SizedBox(width: 90, child: Text('${sh.sold}/${sh.capacity}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
                ]),
                const SizedBox(height: 6),
                for (final sl in slotsOf(s, sh.id))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      SizedBox(width: 86, child: Text('受取 ${fmtTime(sl.start)}', style: const TextStyle(fontSize: 12))),
                      Expanded(child: Bar(ratio: sl.taken / sl.cap, color: sl.left == 0 ? Colors.redAccent : const Color(0xFF7B5CFF))),
                      SizedBox(width: 90, child: Text('${sl.taken}/${sl.cap}人', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
                    ]),
                  ),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  OutlinedButton(onPressed: () => go('entry'), child: const Text('入場受付へ')),
                  OutlinedButton(onPressed: () => go('pickup'), child: const Text('グッズ受け渡しへ')),
                ]),
              ]),
            ),
          ),
        const SectionTitle('ファンランクの分布'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              for (var i = 3; i >= 0; i--)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    SizedBox(width: 80, child: Text(ranks[i], style: TextStyle(fontWeight: FontWeight.w800, color: rankColors[i]))),
                    Expanded(child: Bar(ratio: fs.isEmpty ? 0.0 : dist[i] / fs.length, color: rankColors[i], height: 12)),
                    SizedBox(width: 60, child: Text('${dist[i]}人', textAlign: TextAlign.right)),
                  ]),
                ),
              const SizedBox(height: 4),
              const Text('参戦回数でランクが上がり、ランクアップ時に自動でクーポンが届きます', style: TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
          ),
        ),
        SectionTitle('最近のプッシュ配信', trailing: TextButton(onPressed: () => go('push'), child: const Text('配信する'))),
        for (final x in camps.reversed.take(3)) _CampaignTile(x: x),
      ]),
    );
  }
}

class _CampaignTile extends StatelessWidget {
  const _CampaignTile({required this.x});
  final Campaign x;
  @override
  Widget build(BuildContext context) {
    final rate = x.reach == 0 ? 0.0 : x.opened / x.reach;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(x.title, style: const TextStyle(fontWeight: FontWeight.w700))),
            Text(fmtDateTime(x.at), style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 6, children: [
            Pill(segments[x.segment] ?? x.segment, color: Colors.grey),
            if (x.couponPercent > 0) Pill('クーポン${x.couponPercent}%OFF'),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Text('配信 ${x.reach}人', style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 10),
            Expanded(child: Bar(ratio: rate, color: const Color(0xFF1E9E5A))),
            const SizedBox(width: 8),
            Text('開封 ${(rate * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ]),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- ファン

class _FansPage extends StatefulWidget {
  const _FansPage({required this.c});
  final AppController c;
  @override
  State<_FansPage> createState() => _FansPageState();
}

class _FansPageState extends State<_FansPage> {
  String seg = 'all';
  String q = '';
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final tid = c.adminTenant;
    final next = _tenantShows(s, tid);
    var fs = fansOf(s, tid).where((f) => inSegment(s, f, seg, next.isEmpty ? null : next.first)).toList();
    if (q.isNotEmpty) fs = fs.where((f) => f.name.contains(q) || f.memberNo.contains(q.toUpperCase())).toList();
    fs.sort((a, b) => heat(b).compareTo(heat(a)));
    return ListView(padding: const EdgeInsets.all(14), children: [
      TextField(
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '名前・会員番号で検索'),
        onChanged: (v) => setState(() => q = v.trim()),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final k in segments.keys) ChoiceChip(label: Text(segments[k]!), selected: seg == k, onSelected: (_) => setState(() => seg = k)),
      ]),
      const SizedBox(height: 8),
      Text('${fs.length}人（熱量スコア順：参戦×10＋購入額千円ごとに1）', style: const TextStyle(fontSize: 12, color: Colors.grey)),
      const SizedBox(height: 6),
      for (final f in fs.take(60))
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: rankColors[rankIndex(f.visits)].withValues(alpha: .2),
              child: Text('${heat(f)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: rankColors[rankIndex(f.visits)])),
            ),
            title: Row(children: [
              Flexible(child: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              Pill(rankOf(f.visits), color: rankColors[rankIndex(f.visits)]),
              if (isSuper(f)) ...[const SizedBox(width: 4), const Pill('SUPER', color: Color(0xFFFF4F8B), filled: true)],
              if (s.profiles.any((p) => p.id == f.id)) ...[const SizedBox(width: 4), Pill(f.id == s.me ? 'アプリ操作中' : 'モックユーザー')],
            ]),
            subtitle: Text('${f.memberNo} ・ 参戦${f.visits}回 ・ ${yen(f.spend)} ・ 最終 ${f.last == null ? '-' : fmtDate(f.last!)}'),
            onTap: () => _fanDialog(context, s, f),
          ),
        ),
      if (fs.length > 60) const Padding(padding: EdgeInsets.all(8), child: Text('ほか省略（上位60人を表示）', style: TextStyle(color: Colors.grey))),
    ]);
  }

  void _fanDialog(BuildContext context, AppState s, Fan f) {
    final atts = f.id == s.me ? myAttends(s, f.tenantId) : <Attend>[];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(f.name),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('会員番号 ${f.memberNo} ／ ${f.area}'),
            Text('入会 ${f.joined.year}/${f.joined.month}/${f.joined.day}'),
            Text('参戦 ${f.visits}回（${rankOf(f.visits)}）・ 購入 ${yen(f.spend)}'),
            Text('熱量スコア ${heat(f)}${isSuper(f) ? '・スーパーファン' : ''}'),
            if (atts.isNotEmpty) ...[
              const Divider(),
              const Text('参戦履歴', style: TextStyle(fontWeight: FontWeight.w800)),
              for (final a in atts.take(6)) Text('・${fmtDate(a.at)} ${showById(s, a.showId).title}（${a.how}）', style: const TextStyle(fontSize: 12)),
            ],
            const SizedBox(height: 8),
            const Text('※ 個人の連絡先は表示しません。連絡はプッシュ配信で行います', style: TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('閉じる'))],
      ),
    );
  }
}

// ---------------------------------------------------------------- 入場受付

class _ShowPicker extends StatelessWidget {
  const _ShowPicker({required this.s, required this.shows, required this.value, required this.onChanged});
  final AppState s;
  final List<Show> shows;
  final String? value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: '公演'),
      items: [for (final sh in shows) DropdownMenuItem(value: sh.id, child: Text('${fmtDate(sh.start)} ${sh.title}', overflow: TextOverflow.ellipsis))],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _EntryPage extends StatefulWidget {
  const _EntryPage({required this.c});
  final AppController c;
  @override
  State<_EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<_EntryPage> {
  String? showId;
  final results = <String>[];
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final shows = _tenantShows(s, c.adminTenant);
    if (shows.isEmpty) return const Center(child: Text('これからの公演はありません'));
    if (!shows.any((x) => x.id == showId)) showId = shows.first.id;
    final sh = showById(s, showId!);
    final open = entryOpen(s, sh);
    return ListView(padding: const EdgeInsets.all(14), children: [
      _ShowPicker(s: s, shows: shows, value: showId, onChanged: (v) => setState(() => showId = v)),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Icon(open ? Icons.qr_code_scanner : Icons.schedule, size: 48, color: open ? const Color(0xFF7B5CFF) : Colors.grey),
            const SizedBox(height: 6),
            Text(open ? '入場受付中' : '受付時間外（${fmtDateTime(sh.start.subtract(const Duration(hours: 3)))} から）',
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('電子チケットのQRを読み取ると、入場の確認と同時にファンへ参戦カードが届きます', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: !open
                  ? null
                  : () async {
                      final k = await showScanner(context, '入場QRを読み取る', [
                        MapEntry('me', 'ファンアプリの電子チケット\n（${s.myName}）'),
                        const MapEntry('other', 'ほかの来場者のチケット'),
                      ]);
                      if (k == null || !context.mounted) return;
                      await showProgress(context, '照合しています…', ms: 600);
                      final r = k == 'me' ? c.scanMyTicket(sh.id) : c.scanOther(sh.id);
                      setState(() => results.insert(0, '${fmtTime(c.s.now)}  $r'));
                    },
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('QRを読み取る'),
            ),
          ]),
        ),
      ),
      if (results.isNotEmpty) ...[
        const SectionTitle('読み取り結果'),
        for (final r in results.take(12))
          Card(child: ListTile(dense: true, leading: Icon(r.contains('OK') ? Icons.check_circle : Icons.error_outline, color: r.contains('OK') ? const Color(0xFF1E9E5A) : Colors.orange), title: Text(r))),
      ],
    ]);
  }
}

// ---------------------------------------------------------------- グッズ受け渡し

class _PickupPage extends StatefulWidget {
  const _PickupPage({required this.c});
  final AppController c;
  @override
  State<_PickupPage> createState() => _PickupPageState();
}

class _PickupPageState extends State<_PickupPage> {
  String? showId;
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final shows = _tenantShows(s, c.adminTenant);
    if (shows.isEmpty) return const Center(child: Text('これからの公演はありません'));
    if (!shows.any((x) => x.id == showId)) showId = shows.first.id;
    final sh = showById(s, showId!);
    final os = s.orders.where((o) => o.showId == sh.id && o.status != 'キャンセル').toList();
    os.sort((a, b) => slotById(s, a.slotId).start.compareTo(slotById(s, b.slotId).start));
    final prep = os.where((o) => o.status == '準備中').length;
    final ready = os.where((o) => o.status == '受取可能').toList();
    final done = os.where((o) => o.status == '受取済').length;
    String nameOf(Order o) => o.fanId == s.me ? s.myName : (fanOf(s, o.fanId, sh.tenantId)?.name ?? o.fanId);
    return ListView(padding: const EdgeInsets.all(14), children: [
      _ShowPicker(s: s, shows: shows, value: showId, onChanged: (v) => setState(() => showId = v)),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, box) => _grid(box, [
          Kpi(label: '準備中', value: '$prep件'),
          Kpi(label: '受取可能', value: '${ready.length}件', color: const Color(0xFF1E9E5A)),
          Kpi(label: '受け渡し済み', value: '$done件'),
        ], min: 120),
      ),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(
          onPressed: ready.isEmpty
              ? null
              : () async {
                  final mine = ready.where((o) => o.fanId == s.me).toList();
                  final k = await showScanner(context, '受取QRを読み取る', [
                    if (mine.isNotEmpty) MapEntry(mine.first.id, 'ファンアプリの受取QR\n（${s.myName}・${mine.first.items}点）'),
                    MapEntry(ready.firstWhere((o) => o.fanId != s.me, orElse: () => ready.first).id, 'ほかのファンの受取QR'),
                  ]);
                  if (k == null || !context.mounted) return;
                  await showProgress(context, '照合しています…', ms: 500);
                  c.say(c.pickup(k));
                },
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('受取QRを読み取る'),
        ),
        OutlinedButton(onPressed: prep == 0 ? null : () => c.markReady(sh.id), child: const Text('準備完了にする（予約者に通知）')),
      ]),
      const SizedBox(height: 4),
      const Text('受取開始（開演3時間前）になると自動で「受取可能」になり、予約者に通知が届きます。お支払いは受け渡しのときに会場で行います', style: TextStyle(fontSize: 11, color: Colors.grey)),
      const SectionTitle('受取時間ごとの注文'),
      if (os.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('この公演の取り置き予約はまだありません'))),
      for (final o in os)
        Card(
          child: ListTile(
            dense: true,
            leading: Text(fmtTime(slotById(s, o.slotId).start), style: const TextStyle(fontWeight: FontWeight.w900)),
            title: Text('${nameOf(o)}（${o.id}）', style: TextStyle(fontWeight: o.fanId == s.me ? FontWeight.w900 : FontWeight.w600)),
            subtitle: Text(o.lines.map((l) => '${productById(s, l.productId).name}×${l.qty}').join('、'), maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: o.status == '受取可能'
                ? TextButton(onPressed: () => c.say(c.pickup(o.id)), child: const Text('受け渡し・会計'))
                : Pill(o.status, color: o.status == '受取済' ? Colors.grey : const Color(0xFFE08A00)),
          ),
        ),
    ]);
  }
}

// ---------------------------------------------------------------- プッシュ配信

class _PushPage extends StatefulWidget {
  const _PushPage({required this.c});
  final AppController c;
  @override
  State<_PushPage> createState() => _PushPageState();
}

class _PushPageState extends State<_PushPage> {
  String seg = 'super';
  int pct = 10;
  final title = TextEditingController(text: 'いつも応援ありがとう！');
  final body = TextEditingController(text: '日頃の感謝をこめて、次の公演のグッズに使えるクーポンをお届けします。');

  static const templates = {
    'super': ['いつも応援ありがとう！', '日頃の感謝をこめて、次の公演のグッズに使えるクーポンをお届けします。'],
    'ticket': ['グッズの取り置き予約は前日まで', '当日は並ばずに受け取れます。受取時間を選んで取り置き予約してください。'],
    'dormant': ['お久しぶりです！', '最近会えていないあなたへ。次の公演、ぜひ遊びに来てください。'],
    'new': ['はじめての現場ガイド', '初参戦の方向けに、会場の楽しみ方とおすすめグッズをまとめました。'],
    'all': ['新しい公演が決まりました', '詳しくはアプリの「公演」をご覧ください。'],
  };

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final tid = c.adminTenant;
    final reach = segmentReach(s, tid, seg);
    final camps = s.campaigns.where((x) => x.tenantId == tid).toList().reversed.toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('配信する相手', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final k in segments.keys)
                ChoiceChip(
                  label: Text(segments[k]!),
                  selected: seg == k,
                  onSelected: (_) => setState(() {
                    seg = k;
                    title.text = templates[k]![0];
                    body.text = templates[k]![1];
                  }),
                ),
            ]),
            const SizedBox(height: 8),
            Text('対象 $reach人', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            TextField(controller: title, decoration: const InputDecoration(labelText: 'タイトル')),
            const SizedBox(height: 8),
            TextField(controller: body, maxLines: 3, decoration: const InputDecoration(labelText: '本文')),
            const SizedBox(height: 8),
            Row(children: [
              const Text('クーポンを付ける'),
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: pct,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('なし')),
                  DropdownMenuItem(value: 5, child: Text('グッズ5%OFF')),
                  DropdownMenuItem(value: 10, child: Text('グッズ10%OFF')),
                  DropdownMenuItem(value: 15, child: Text('グッズ15%OFF')),
                ],
                onChanged: (v) => setState(() => pct = v ?? 0),
              ),
            ]),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: reach == 0 || title.text.trim().isEmpty
                  ? null
                  : () async {
                      final ok = await confirm(context, 'プッシュ配信', '${segments[seg]}（$reach人）に送ります。\n「${title.text}」', ok: '送信');
                      if (!ok || !context.mounted) return;
                      await showProgress(context, '配信しています…', ms: 900);
                      final n = c.sendCampaign(tid, seg, title.text.trim(), body.text.trim(), pct);
                      c.say('$n人に配信しました');
                    },
              icon: const Icon(Icons.send),
              label: const Text('配信する'),
            ),
            const SizedBox(height: 4),
            const Text('ファンアプリの本人が対象に含まれると、ファンアプリに通知が届きます（APPBOXのプッシュ配信・クーポン機能を利用）', style: TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
        ),
      ),
      const SectionTitle('配信履歴'),
      for (final x in camps) _CampaignTile(x: x),
    ]);
  }
}

// ---------------------------------------------------------------- グッズ・在庫

class _GoodsPage extends StatelessWidget {
  const _GoodsPage({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final t = tenantById(s, c.adminTenant);
    final ps = s.products.where((p) => p.tenantId == t.id).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      for (final p in ps)
        Card(
          child: ListTile(
            leading: Icon(productIcon(p.icon), color: Color(t.color)),
            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${yen(p.price)} ・ 在庫 ${p.stock} ・ お一人さま${p.limit}点まで'),
            trailing: p.stock < 30 ? const Pill('残りわずか', color: Colors.redAccent) : const Icon(Icons.edit_outlined, size: 18),
            onTap: () => _edit(context, p),
          ),
        ),
    ]);
  }

  Future<void> _edit(BuildContext context, Product p) async {
    final price = TextEditingController(text: '${p.price}');
    final stock = TextEditingController(text: '${p.stock}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p.name),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '価格（円）')),
          const SizedBox(height: 8),
          TextField(controller: stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '在庫')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('やめる')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    if (ok == true) {
      final pr = int.tryParse(price.text.trim());
      final st = int.tryParse(stock.text.trim());
      if (pr == null || st == null || pr < 0 || st < 0) {
        c.say('数字で入力してください');
      } else {
        c.saveProduct(p, pr, st);
        c.say('保存しました');
      }
    }
  }
}

// ---------------------------------------------------------------- 参加団体（運営のみ）

class _TenantsPage extends StatelessWidget {
  const _TenantsPage({required this.c});
  final AppController c;
  static const fee = {'ライト': 30000, 'スタンダード': 80000};
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final total = s.tenants.fold<int>(0, (a, t) => a + (fee[t.plan] ?? 0));
    return ListView(padding: const EdgeInsets.all(14), children: [
      const Text('1つのアプリを複数の団体で共有しています。団体ごとにデータは分かれ、各団体は自分のファンだけを見られます。', style: TextStyle(fontSize: 13)),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, box) => _grid(box, [
          Kpi(label: '参加団体', value: '${s.tenants.length}団体'),
          Kpi(label: 'アプリ利用者', value: '${s.fans.map((f) => f.id).toSet().length}人', sub: '複数団体の会員も1人として数える'),
          Kpi(label: '月額利用料（モック）', value: yen(total)),
        ]),
      ),
      for (final t in s.tenants)
        Card(
          child: ListTile(
            leading: TenantMark(t: t),
            title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${t.kind} ・ 会員 ${fansOf(s, t.id).length}人 ・ 公演 ${_tenantShows(s, t.id).length}件予定'),
            trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
              Pill(t.plan, color: Color(t.color)),
              const SizedBox(height: 2),
              Text('${yen(fee[t.plan] ?? 0)}/月', style: const TextStyle(fontSize: 11)),
            ]),
            onTap: () => c.selectTenant(t.id),
          ),
        ),
      const SizedBox(height: 6),
      const Text('団体を押すと、その団体の管理画面に切り替わります', style: TextStyle(fontSize: 11, color: Colors.grey)),
    ]);
  }
}

class _LogPage extends StatelessWidget {
  const _LogPage({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: s.logs.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final l = s.logs[i];
        return ListTile(dense: true, title: Text(l.what), subtitle: Text('${fmtDateTime(l.at)} ・ ${l.who}'));
      },
    );
  }
}


// ---------------------------------------------------------------- タイムライン投稿

class _PostsPage extends StatefulWidget {
  const _PostsPage({required this.c});
  final AppController c;
  @override
  State<_PostsPage> createState() => _PostsPageState();
}

class _PostsPageState extends State<_PostsPage> {
  final body = TextEditingController();
  String? author;
  int art = 1;
  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final t = tenantById(s, c.adminTenant);
    final names = [t.name, ...t.members.map((m) => m.name).where((n) => n != t.name)];
    if (author == null || !names.contains(author)) author = names.length > 1 ? names[1] : names.first;
    final ps = s.posts.where((p) => p.tenantId == t.id).toList()..sort((a, b) => b.at.compareTo(a.at));
    final fans = s.fans.where((f) => f.tenantId == t.id).length;
    return ListView(padding: const EdgeInsets.all(14), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('メンバーとして投稿する', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final n in names) ChoiceChip(label: Text(n), selected: author == n, onSelected: (_) => setState(() => author = n)),
            ]),
            const SizedBox(height: 10),
            TextField(controller: body, maxLines: 4, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: '本文', hintText: 'リハーサルの様子、公演の告知、ファンへのお礼など')),
            const SizedBox(height: 8),
            Row(children: [
              const Text('画像（モックは照明の絵）'),
              const SizedBox(width: 10),
              DropdownButton<int>(
                value: art,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('なし')),
                  DropdownMenuItem(value: 1, child: Text('画像1')),
                  DropdownMenuItem(value: 2, child: Text('画像2')),
                  DropdownMenuItem(value: 3, child: Text('画像3')),
                ],
                onChanged: (v) => setState(() => art = v ?? 0),
              ),
            ]),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: body.text.trim().length < 2
                  ? null
                  : () {
                      c.addPost(t.id, author!, body.text, art);
                      body.clear();
                      setState(() {});
                    },
              icon: const Icon(Icons.send),
              label: Text('投稿する（フォロー中の$fans人に通知）'),
            ),
          ]),
        ),
      ),
      const SectionTitle('これまでの投稿'),
      for (final p in ps)
        Card(
          child: ListTile(
            title: Text(p.body, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('${p.author}　${fmtDateTime(p.at)}'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.favorite, size: 16, color: Color(0xFFFF4F8B)),
              const SizedBox(width: 4),
              Text('${p.likes}', style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
    ]);
  }
}

// ---------------------------------------------------------------- 応援レター

class _LettersPage extends StatefulWidget {
  const _LettersPage({required this.c});
  final AppController c;
  @override
  State<_LettersPage> createState() => _LettersPageState();
}

class _LettersPageState extends State<_LettersPage> {
  bool unreadOnly = true;
  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final tid = c.adminTenant;
    final ls = s.letters.where((l) => l.tenantId == tid && (!unreadOnly || l.heartAt == null)).toList()..sort((a, b) => b.at.compareTo(a.at));
    return ListView(padding: const EdgeInsets.all(14), children: [
      const Text('ファンからのレターを確認して、メンバーに渡します。メンバーが読んだら「ハートを返す」を押すと、ファンのアプリに通知が届きます。', style: TextStyle(fontSize: 13)),
      const SizedBox(height: 8),
      Wrap(spacing: 6, children: [
        ChoiceChip(label: const Text('まだハートを返していない'), selected: unreadOnly, onSelected: (_) => setState(() => unreadOnly = true)),
        ChoiceChip(label: const Text('すべて'), selected: !unreadOnly, onSelected: (_) => setState(() => unreadOnly = false)),
      ]),
      const SizedBox(height: 8),
      if (ls.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('レターはありません'))),
      for (final l in ls)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text('${l.fanName}さん → ${l.to}', style: const TextStyle(fontWeight: FontWeight.w800))),
                if (s.profiles.any((p) => p.id == l.fanId)) Pill(l.fanId == s.me ? 'アプリ操作中' : 'モックユーザー'),
                const SizedBox(width: 6),
                Text(fmtDateTime(l.at), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ]),
              const SizedBox(height: 6),
              Text(l.body),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: l.heartAt != null
                    ? Text('ハート済み（${fmtDate(l.heartAt!)}）', style: const TextStyle(color: Color(0xFFFF4F8B), fontWeight: FontWeight.w700))
                    : FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFF4F8B)),
                        onPressed: () => c.heartLetter(l.id),
                        icon: const Icon(Icons.favorite, size: 18),
                        label: Text('${l.to}からハートを返す'),
                      ),
              ),
            ]),
          ),
        ),
    ]);
  }
}

// ---------------------------------------------------------------- ポイント特典

class _RewardsPage extends StatelessWidget {
  const _RewardsPage({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final rs = s.rewards.where((r) => r.tenantId == c.adminTenant).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      const Text('ファンがためた推しポイントで応募できる特典です。締め切り後に抽選すると、応募者に結果が通知されます。', style: TextStyle(fontSize: 13)),
      const SizedBox(height: 8),
      if (rs.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('特典はまだありません'))),
      for (final r in rs)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w800))),
                Pill(r.instant ? 'すぐもらえる' : (r.drawn ? '抽選済み' : '${fmtDate(r.deadline)}締切'), color: r.drawn ? Colors.grey : null),
              ]),
              Text(r.detail, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Row(children: [
                Text('${r.cost}pt/口', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(width: 12),
                Text(r.instant ? '受け取り ${r.entries}人' : '応募 ${r.entries}口・当選 ${r.winners}名'),
                const Spacer(),
                if (!r.instant && !r.drawn)
                  FilledButton(
                    onPressed: () async {
                      if (await confirm(context, '抽選しますか？', '「${r.title}」の応募を締め切って抽選し、応募者に結果を通知します。', ok: '抽選する')) c.drawReward(r.id);
                    },
                    child: const Text('抽選する'),
                  ),
              ]),
              if (r.wonBy.isNotEmpty)
                Text('モックユーザーの当選：${r.wonBy.map((id) => s.profiles.firstWhere((p) => p.id == id, orElse: () => UserProfile(id: id, name: id, label: '')).name).join('、')}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
          ),
        ),
    ]);
  }
}
