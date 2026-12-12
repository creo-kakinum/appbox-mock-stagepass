import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../models.dart';
import 'common.dart';

/// シナリオ操作パネル（モックのみ。本番ビルドには含めない）。時間・位置情報・ほかのファンの動きを起こす
class ScenarioPanel extends StatefulWidget {
  const ScenarioPanel({super.key, required this.c, this.onClose});
  final AppController c;
  final VoidCallback? onClose;
  @override
  State<ScenarioPanel> createState() => _ScenarioPanelState();
}

class _ScenarioPanelState extends State<ScenarioPanel> {
  String? showId;
  String? venueId;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final shows = upcoming(s, s.tenants.map((t) => t.id));
        // チケットを持っている公演を先に
        shows.sort((a, b) {
          final x = myTicket(s, a.id) != null ? 0 : 1;
          final y = myTicket(s, b.id) != null ? 0 : 1;
          return x != y ? x - y : a.start.compareTo(b.start);
        });
        if (!shows.any((x) => x.id == showId)) showId = shows.isEmpty ? null : shows.first.id;
        venueId ??= showId == null ? s.venues.first.id : showById(s, showId!).venueId;
        Widget h(String t) => Padding(padding: const EdgeInsets.only(top: 16, bottom: 6), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)));
        Widget pair(Widget a, Widget b) => Row(children: [Expanded(child: a), const SizedBox(width: 8), Expanded(child: b)]);
        const small = TextStyle(fontSize: 12, color: Colors.grey);
        return Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 60), children: [
            Row(children: [
              const Icon(Icons.tune_rounded),
              const SizedBox(width: 8),
              const Expanded(child: Text('シナリオ操作', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
              if (widget.onClose != null) IconButton(onPressed: widget.onClose, icon: const Icon(Icons.close)),
            ]),
            const Text('テスト用の操作です。時間を進めたり、会場に着いたことにしたりして、本番と同じ流れを確かめます。', style: small),
            h('時間を進める（現在 ${fmtDateTime(s.now)}）'),
            pair(OutlinedButton(onPressed: () => c.advance(const Duration(hours: 1)), child: const Text('＋1時間')),
                OutlinedButton(onPressed: () => c.advance(const Duration(days: 1)), child: const Text('＋1日'))),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: c.jumpResult, child: const Text('次の当落発表の時刻へ')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: showId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: '公演'),
              items: [
                for (final sh in shows)
                  DropdownMenuItem(
                    value: sh.id,
                    child: Text('${myTicket(s, sh.id) != null ? '【チケットあり】' : ''}${fmtDate(sh.start)} ${tenantById(s, sh.tenantId).name}「${sh.title}」', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() {
                showId = v;
                if (v != null) venueId = showById(s, v).venueId;
              }),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: showId == null ? null : () => c.jumpEve(showId!),
              child: const Text('公演の前日（21時）へ'),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: showId == null ? null : () => c.jumpTo(showId!), child: const Text('公演当日・物販受付開始（開演3時間前）へ')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: showId == null ? null : () => c.jumpStart(showId!), child: const Text('開演時刻へ（応援モードを試す）')),
            const Text('前日リマインド・本日開催の案内・グッズの準備完了が自動で届きます。開演中はホームに応援モードが出ます（チェックイン後）', style: small),
            h('位置情報（会場に着いた）'),
            DropdownButtonFormField<String>(
              value: venueId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: '会場'),
              items: [for (final v in s.venues) DropdownMenuItem(value: v.id, child: Text(v.name, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => venueId = v),
            ),
            const SizedBox(height: 8),
            pair(
              FilledButton.icon(onPressed: venueId == null ? null : () => c.arrive(venueId!), icon: const Icon(Icons.place, size: 18), label: const Text('到着')),
              OutlinedButton(onPressed: s.atVenue == null ? null : c.leave, child: const Text('会場を離れる')),
            ),
            Text(s.atVenue == null ? 'いまは会場の外です' : 'いまは ${venueById(s, s.atVenue!).name} にいます', style: small),
            h('ほかのファンの動き'),
            OutlinedButton(onPressed: showId == null ? null : () => c.rush(showId!), child: const Text('選んだ公演に取り置き予約が殺到する')),
            const Text('受取枠が埋まり、満員の時間は選べなくなります', style: small),
            h('アプリの状態'),
            pair(
              OutlinedButton(onPressed: c.firstLaunch, child: const Text('初回起動に戻す')),
              OutlinedButton(
                onPressed: () async {
                  if (await confirm(context, 'すべて初期化しますか？', '注文・参戦記録・配信などを模擬データの最初の状態に戻します。', ok: '初期化')) {
                    await c.resetAll();
                  }
                },
                child: const Text('すべて初期化'),
              ),
            ),
            h('おすすめの確認手順'),
            const _Steps(),
            h('テスター向け情報'),
            const Text('ファンアプリ：各ユーザーのID / 0000（入力済み）。ユーザーは上の行で切り替え', style: TextStyle(fontSize: 12)),
            const Text('管理Web：各アカウントのパスワードは demo1234。運営アカウントは全団体を切り替えて見られます', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 6),
            Text('データはこの端末だけに保存されます（${s.fans.where((f) => f.id != s.me).length}人分の架空ファン）', style: small),
          ]),
        );
      },
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();
  static const steps = [
    '上の行の人の形のボタンで「ほしの みく（常連ファン）」を選び、同意 → 通知を許可 → ログイン → 推しを選ぶ',
    'ホームで「推しチェック」→ タイムラインで投稿にいいね → 応援レターを送る（ミッションとポイントが進む）',
    'ホームの半券の「グッズ取り置き」：商品と受取時間を選んで予約（支払いは会場で）',
    'ここで公演（【チケットあり】冬のワンマン）を選び「前日へ」→「物販受付開始へ」→ 受取準備の通知が届く',
    '上の行で「管理」→「グッズ受け渡し」で受取QRを読み取り、受け渡し・会計 → ポイント+30',
    '会場「みなとベイアリーナ」に到着 → アプリのホームでチェックイン → 半券（5回目）→ 裏返して参戦メモ',
    '「開演時刻へ」→ ホームの応援モードでスマホがペンライトに',
    '管理Web「応援レター」でハートを返す／「タイムライン投稿」「ポイント特典」の抽選 → アプリに通知',
    '「予定」タブのカレンダーで、年末公演の当落発表と入金期限を確認 →「次の当落発表の時刻へ」→ 当選通知 → 入金済みにする → 電子チケット',
    '2枚のチケットを同行者に分配／取り置きに追い買い／遠征メモ／マイページで推し活の出費と会員期限の更新',
    'ユーザーを「あおい りん（はじめて）」「くろさき じん（スーパーファン・会員期限が近い）」に切り替えて見え方を比べる',
  ];
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < steps.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Color(0xFF7B5CFF), shape: BoxShape.circle),
              child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(steps[i], style: const TextStyle(fontSize: 12.5))),
          ]),
        ),
    ]);
  }
}
