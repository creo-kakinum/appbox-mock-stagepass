import 'dart:math' as math;

import 'models.dart';

// 業務ロジック（画面から独立。テストで確かめられるようにする）

const ranks = ['ブロンズ', 'シルバー', 'ゴールド', 'プラチナ'];
const rankFrom = [0, 3, 6, 10]; // 参戦回数のしきい値
const superVisits = 6;
const superSpend = 30000;

const segments = {
  'all': '全ファン',
  'super': 'スーパーファン',
  'ticket': '次の公演のチケット保有者',
  'dormant': '90日以上来場がないファン',
  'new': 'まだ参戦していない新規ファン',
};

int rankIndex(int visits) {
  var r = 0;
  for (var i = 0; i < rankFrom.length; i++) {
    if (visits >= rankFrom[i]) r = i;
  }
  return r;
}

String rankOf(int visits) => ranks[rankIndex(visits)];

/// 次のランクまであと何回か。最上位なら 0
int toNextRank(int visits) {
  final i = rankIndex(visits);
  if (i >= rankFrom.length - 1) return 0;
  return rankFrom[i + 1] - visits;
}

bool isSuper(Fan f) => f.visits >= superVisits || f.spend >= superSpend;

/// ファンの熱量スコア（参戦を重く、購入額も加味）
int heat(Fan f) => f.visits * 10 + f.spend ~/ 1000;

String yen(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}¥$b';
}

const _wd = ['月', '火', '水', '木', '金', '土', '日'];
String two(int v) => v.toString().padLeft(2, '0');
String fmtDate(DateTime d) => '${d.month}/${d.day}(${_wd[d.weekday - 1]})';
String fmtTime(DateTime d) => '${d.hour}:${two(d.minute)}';
String fmtDateTime(DateTime d) => '${fmtDate(d)} ${fmtTime(d)}';
String fmtFull(DateTime d) => '${d.year}/${d.month}/${d.day}(${_wd[d.weekday - 1]}) ${fmtTime(d)}';
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

Tenant tenantById(AppState s, String id) => s.tenants.firstWhere((t) => t.id == id);
Venue venueById(AppState s, String id) => s.venues.firstWhere((v) => v.id == id);
Show showById(AppState s, String id) => s.shows.firstWhere((v) => v.id == id);
Product productById(AppState s, String id) => s.products.firstWhere((v) => v.id == id);
Slot slotById(AppState s, String id) => s.slots.firstWhere((v) => v.id == id);

Fan? fanOf(AppState s, String fanId, String tenantId) {
  for (final f in s.fans) {
    if (f.id == fanId && f.tenantId == tenantId) return f;
  }
  return null;
}

List<Fan> fansOf(AppState s, String tenantId) => s.fans.where((f) => f.tenantId == tenantId).toList();

/// これからの公演（終演前のもの）を開演順に
List<Show> upcoming(AppState s, Iterable<String> tenantIds) {
  final ids = tenantIds.toSet();
  final l = s.shows.where((x) => ids.contains(x.tenantId) && x.end.isAfter(s.now)).toList();
  l.sort((a, b) => a.start.compareTo(b.start));
  return l;
}

Ticket? myTicket(AppState s, String showId) {
  for (final t in s.tickets) {
    if (t.fanId == AppState.me && t.showId == showId) return t;
  }
  return null;
}

List<Attend> myAttends(AppState s, [String? tenantId]) {
  final l = s.attends.where((a) => a.fanId == AppState.me && (tenantId == null || a.tenantId == tenantId)).toList();
  l.sort((a, b) => b.at.compareTo(a.at));
  return l;
}

List<Order> myOrders(AppState s) {
  final l = s.orders.where((o) => o.fanId == AppState.me).toList();
  l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return l;
}

List<Coupon> myCoupons(AppState s, {String? tenantId, bool usableOnly = true}) => s.coupons
    .where((c) =>
        c.fanId == AppState.me &&
        (tenantId == null || c.tenantId == tenantId) &&
        (!usableOnly || (!c.used && c.expires.isAfter(s.now))))
    .toList();

List<Notice> myNotices(AppState s) {
  final l = s.notices.where((n) => n.fanId == AppState.me).toList();
  l.sort((a, b) => b.at.compareTo(a.at));
  return l;
}

List<Slot> slotsOf(AppState s, String showId) {
  final l = s.slots.where((x) => x.showId == showId).toList();
  l.sort((a, b) => a.start.compareTo(b.start));
  return l;
}

/// 受付時間内か（物販の受取開始＝開演3時間前〜終演）
bool entryOpen(AppState s, Show sh) => !s.now.isBefore(sh.start.subtract(const Duration(hours: 3))) && s.now.isBefore(sh.end);

/// 会場でのチェックイン（位置情報）ができるか。理由を返す。null ならできる
String? checkinBlock(AppState s, Show sh) {
  final t = myTicket(s, sh.id);
  if (t == null) return 'この公演のチケットがありません';
  if (s.attends.any((a) => a.fanId == AppState.me && a.showId == sh.id)) return 'この公演はチェックイン済みです';
  if (!entryOpen(s, sh)) return 'チェックインは開演3時間前から終演までです';
  if (s.atVenue != sh.venueId) return '会場に着くとチェックインできます（位置情報）';
  return null;
}

void log(AppState s, String who, String what) {
  s.logs.insert(0, LogEntry(at: s.now, who: who, what: what));
  if (s.logs.length > 300) s.logs.removeRange(300, s.logs.length);
}

Notice notify(AppState s, String? tenantId, String title, String body, {String kind = 'info'}) {
  final n = Notice(id: s.nextId('N'), fanId: AppState.me, tenantId: tenantId, title: title, body: body, at: s.now, kind: kind);
  s.notices.add(n);
  return n;
}

/// 推しをフォローする。初めての団体ならファンクラブ会員として登録する
void setFollows(AppState s, List<String> ids) {
  s.follows = List<String>.from(ids);
  for (final id in ids) {
    if (fanOf(s, AppState.me, id) == null) {
      final t = tenantById(s, id);
      s.fans.add(Fan(
          id: AppState.me,
          name: s.myName,
          tenantId: id,
          memberNo: '${t.fanPrefix}-${(100000 + s.seq * 7 % 899999)}',
          joined: s.now,
          visits: 0,
          spend: 0,
          area: '東京都'));
      s.seq++;
    }
  }
}

/// 参戦を記録する（入場QRの読み取り・会場チェックイン共通）。ランクが上がったら特典クーポンを出す
List<Notice> recordAttend(AppState s, String fanId, Show sh, String how) {
  final out = <Notice>[];
  final f = fanOf(s, fanId, sh.tenantId);
  if (f == null) return out;
  final before = rankIndex(f.visits);
  f.visits++;
  f.last = s.now;
  for (final t in s.tickets) {
    if (t.fanId == fanId && t.showId == sh.id) t.used = true;
  }
  if (fanId != AppState.me) return out;
  final a = Attend(id: s.nextId('A'), fanId: fanId, showId: sh.id, tenantId: sh.tenantId, at: s.now, nth: f.visits, how: how);
  s.attends.add(a);
  final tn = tenantById(s, sh.tenantId);
  out.add(notify(s, sh.tenantId, '参戦カードが届きました', '${tn.name}「${sh.title}」通算${f.visits}回目の参戦です。', kind: 'attend'));
  final after = rankIndex(f.visits);
  if (after > before) {
    final pct = 5 + after * 5;
    s.coupons.add(Coupon(
        id: s.nextId('C'),
        fanId: fanId,
        tenantId: sh.tenantId,
        title: '${ranks[after]}到達記念 グッズ$pct%OFF',
        percent: pct,
        expires: s.now.add(const Duration(days: 60)),
        reason: 'ランクアップ特典'));
    out.add(notify(s, sh.tenantId, '${ranks[after]}ランクになりました', '${tn.name}のファンランクが${ranks[after]}に上がりました。グッズ$pct%OFFクーポンをお届けしました。',
        kind: 'coupon'));
  }
  log(s, fanId == AppState.me ? s.myName : f.name, '参戦記録（$how）${sh.title}');
  return out;
}

/// チケットを購入する（決済はモック）
Ticket buyTicket(AppState s, String showId) {
  final sh = showById(s, showId);
  final ex = myTicket(s, showId);
  if (ex != null) return ex;
  if (sh.sold >= sh.capacity) throw StateError('完売しました');
  sh.sold++;
  final n = sh.sold;
  final seat = sh.capacity >= 1000 ? 'スタンド ${String.fromCharCode(65 + n % 8)}-${n % 40 + 1}' : '整理番号 A-${two(n % 300 + 1).padLeft(3, '0')}';
  final t = Ticket(id: s.nextId('T'), fanId: AppState.me, showId: showId, seat: seat, boughtAt: s.now);
  s.tickets.add(t);
  log(s, s.myName, 'チケット購入 ${sh.title}');
  return t;
}

/// グッズを事前注文する。問題があれば理由の文字列を投げる
Order placeOrder(AppState s, String showId, String slotId, Map<String, int> qty, String? couponId) {
  final sh = showById(s, showId);
  final slot = slotById(s, slotId);
  final lines = <OrderLine>[];
  qty.forEach((pid, q) {
    if (q <= 0) return;
    final p = productById(s, pid);
    if (q > p.limit) throw '${p.name}はお一人さま${p.limit}点までです';
    if (q > p.stock) throw '${p.name}の在庫が足りません（残り${p.stock}点）';
    lines.add(OrderLine(productId: pid, qty: q, price: p.price));
  });
  if (lines.isEmpty) throw '商品を選んでください';
  if (slot.left <= 0) throw 'この受取時間は満員です。ほかの時間を選んでください';
  if (!s.now.isBefore(slot.start)) throw 'この受取時間の注文受付は終了しました';
  final sub = lines.fold<int>(0, (a, l) => a + l.price * l.qty);
  var discount = 0;
  if (couponId != null) {
    final c = s.coupons.firstWhere((x) => x.id == couponId);
    if (c.used || c.tenantId != sh.tenantId) throw 'このクーポンは使えません';
    discount = sub * c.percent ~/ 100;
    c.used = true;
  }
  for (final l in lines) {
    productById(s, l.productId).stock -= l.qty;
  }
  slot.taken++;
  final o = Order(
      id: s.nextId('G'),
      fanId: AppState.me,
      showId: showId,
      slotId: slotId,
      lines: lines,
      total: sub - discount,
      discount: discount,
      status: '準備中',
      createdAt: s.now,
      couponId: couponId);
  s.orders.add(o);
  final f = fanOf(s, AppState.me, sh.tenantId);
  if (f != null) f.spend += o.total;
  log(s, s.myName, 'グッズ事前注文 ${yen(o.total)}（${fmtTime(slot.start)}受取）');
  return o;
}

void cancelOrder(AppState s, String orderId) {
  final o = s.orders.firstWhere((x) => x.id == orderId);
  if (o.status != '準備中') throw '準備が済んだ注文は取り消せません';
  o.status = 'キャンセル';
  for (final l in o.lines) {
    productById(s, l.productId).stock += l.qty;
  }
  slotById(s, o.slotId).taken--;
  if (o.couponId != null) {
    for (final c in s.coupons) {
      if (c.id == o.couponId) c.used = false;
    }
  }
  final f = fanOf(s, o.fanId, showById(s, o.showId).tenantId);
  if (f != null) f.spend -= o.total;
  log(s, s.myName, '事前注文を取消 ${o.id}');
}

/// 公演のグッズを「受取可能」にする（物販スタッフの準備完了）
List<Notice> markReady(AppState s, String showId) {
  final out = <Notice>[];
  final sh = showById(s, showId);
  for (final o in s.orders.where((o) => o.showId == showId && o.status == '準備中')) {
    o.status = '受取可能';
    if (o.fanId == AppState.me) {
      final sl = slotById(s, o.slotId);
      out.add(notify(s, sh.tenantId, 'グッズの準備ができました', '${fmtTime(sl.start)}〜${fmtTime(sl.end)}に物販の「事前注文受取」レーンへ。受取QRを見せるだけで受け取れます。',
          kind: 'goods'));
    }
  }
  return out;
}

void pickup(AppState s, String orderId, String who) {
  final o = s.orders.firstWhere((x) => x.id == orderId);
  if (o.status == '受取済') throw 'すでに受け取り済みです';
  if (o.status == 'キャンセル') throw '取り消された注文です';
  o.status = '受取済';
  o.pickedAt = s.now;
  log(s, who, 'グッズ受け渡し ${o.id}');
}

/// 配信の対象者数と、本人（デモの操作者）が含まれるか
int segmentReach(AppState s, String tenantId, String seg) {
  final fs = fansOf(s, tenantId);
  final next = upcoming(s, [tenantId]);
  var n = 0;
  for (final f in fs) {
    if (inSegment(s, f, seg, next.isEmpty ? null : next.first)) n++;
  }
  return n;
}

bool inSegment(AppState s, Fan f, String seg, Show? next) {
  switch (seg) {
    case 'super':
      return isSuper(f);
    case 'ticket':
      if (next == null) return false;
      if (f.id == AppState.me) return myTicket(s, next.id) != null;
      return (f.memberNo.hashCode % 100) < (next.sold * 100 ~/ math.max(1, next.capacity)) * 0.6;
    case 'dormant':
      final last = f.last ?? f.joined;
      return s.now.difference(last).inDays >= 90 && f.visits > 0;
    case 'new':
      return f.visits == 0;
    default:
      return true;
  }
}

/// プッシュ配信を送る。本人が対象ならアプリに届く
List<Notice> sendCampaign(AppState s, String tenantId, String seg, String title, String body, int couponPercent, String who) {
  final out = <Notice>[];
  final reach = segmentReach(s, tenantId, seg);
  final rnd = math.Random(s.seq);
  final rate = seg == 'super' ? 0.62 : (seg == 'dormant' ? 0.21 : 0.38);
  final c = Campaign(
      id: s.nextId('P'),
      tenantId: tenantId,
      title: title,
      body: body,
      segment: seg,
      reach: reach,
      opened: (reach * (rate + rnd.nextDouble() * 0.08)).round(),
      at: s.now,
      couponPercent: couponPercent);
  s.campaigns.add(c);
  final me = fanOf(s, AppState.me, tenantId);
  final next = upcoming(s, [tenantId]);
  if (me != null && s.follows.contains(tenantId) && inSegment(s, me, seg, next.isEmpty ? null : next.first)) {
    out.add(notify(s, tenantId, title, body, kind: 'campaign'));
    if (couponPercent > 0) {
      s.coupons.add(Coupon(
          id: s.nextId('C'),
          fanId: AppState.me,
          tenantId: tenantId,
          title: '$title グッズ$couponPercent%OFF',
          percent: couponPercent,
          expires: s.now.add(const Duration(days: 30)),
          reason: '配信クーポン'));
    }
  }
  log(s, who, 'プッシュ配信「$title」${segments[seg]} $reach人');
  return out;
}

/// 時間の経過に合わせて自動で動く処理（前日リマインド・当日案内・物販の準備）
List<Notice> automations(AppState s) {
  final out = <Notice>[];
  for (final t in s.tickets.where((t) => t.fanId == AppState.me)) {
    final sh = showById(s, t.showId);
    if (!sh.end.isAfter(s.now)) continue;
    final tn = tenantById(s, sh.tenantId);
    final eve = dayOf(sh.start).subtract(const Duration(days: 1));
    final k1 = 'remind:${sh.id}';
    if (!s.now.isBefore(eve) && dayOf(s.now).isBefore(dayOf(sh.start)) && !s.sent.contains(k1)) {
      s.sent.add(k1);
      final has = s.orders.any((o) => o.fanId == AppState.me && o.showId == sh.id && o.status != 'キャンセル');
      out.add(notify(s, sh.tenantId, '明日は${tn.name}の公演です', '「${sh.title}」${fmtTime(sh.doors)}開場。${has ? '事前注文したグッズは受取QRで受け取れます。' : 'グッズの事前注文は前日まで。並ばずに受け取れます。'}',
          kind: 'remind'));
    }
    final k2 = 'today:${sh.id}';
    if (sameDay(s.now, sh.start) && !s.sent.contains(k2)) {
      s.sent.add(k2);
      out.add(notify(s, sh.tenantId, '本日開催「${sh.title}」', '${venueById(s, sh.venueId).name}で${fmtTime(sh.doors)}開場。会場に着いたらアプリでチェックインして参戦カードを受け取りましょう。',
          kind: 'remind'));
    }
  }
  // 物販は受取開始（開演3時間前）に自動で準備完了にする
  for (final sh in s.shows) {
    final k = 'ready:${sh.id}';
    if (!s.now.isBefore(sh.start.subtract(const Duration(hours: 3))) && s.now.isBefore(sh.end) && !s.sent.contains(k)) {
      s.sent.add(k);
      out.addAll(markReady(s, sh.id));
    }
  }
  return out;
}

/// ほかのファンの事前注文が入る（混雑のシミュレーション）
int simulateRush(AppState s, String showId) {
  final rnd = math.Random(s.seq + showId.hashCode);
  var n = 0;
  for (final sl in slotsOf(s, showId)) {
    final add = math.min(sl.left, 8 + rnd.nextInt(18));
    sl.taken += add;
    n += add;
  }
  final sh = showById(s, showId);
  for (final p in s.products.where((p) => p.tenantId == sh.tenantId)) {
    p.stock = math.max(0, p.stock - rnd.nextInt(n ~/ 3 + 1));
  }
  s.seq++;
  return n;
}

/// ほかの来場者の入場（管理Webで読み取ったときのモック）
String otherEntry(AppState s, Show sh) {
  final fs = fansOf(s, sh.tenantId).where((f) => f.id != AppState.me).toList();
  final f = fs[math.Random(s.seq).nextInt(fs.length)];
  s.seq++;
  f.visits++;
  f.last = s.now;
  log(s, '入場受付', '${f.name}（${f.memberNo}）入場 ${sh.title}');
  return '${f.name}さん 通算${f.visits}回目（${rankOf(f.visits)}）';
}

// ---------------------------------------------------------------- 模擬データ

AppState seedState() {
  final now = DateTime(2026, 12, 12, 10, 0);
  final s = AppState(
    now: now,
    tenants: [
      Tenant(id: 't1', name: 'ルミナス☆ナイン', kind: 'アイドル', color: 0xFFFF4F8B, catchCopy: '9人で照らす、きみの毎日。', plan: 'スタンダード', fanPrefix: 'LN'),
      Tenant(id: 't2', name: '劇団そらまめ座', kind: '劇団', color: 0xFF2FB37A, catchCopy: '笑って、ちょっと泣ける小劇場。', plan: 'ライト', fanPrefix: 'SM'),
      Tenant(id: 't3', name: 'Neon Harbor', kind: 'バンド', color: 0xFF3B9BFF, catchCopy: '港町から鳴らすギターロック。', plan: 'スタンダード', fanPrefix: 'NH'),
      Tenant(id: 't4', name: 'ライブハウス ねじまき', kind: 'ライブハウス', color: 0xFFFFA41B, catchCopy: '下北の小さな大舞台。', plan: 'ライト', fanPrefix: 'NJ'),
    ],
    venues: [
      Venue(id: 'v1', name: 'みなとベイアリーナ', area: '東京都江東区（架空）'),
      Venue(id: 'v2', name: 'あおば市民文化会館', area: '神奈川県あおば市（架空）'),
      Venue(id: 'v3', name: 'ライブハウス ねじまき', area: '東京都世田谷区（架空）'),
      Venue(id: 'v4', name: 'スペース・クローバー', area: '東京都渋谷区（架空）'),
    ],
    shows: [
      Show(id: 's1', tenantId: 't1', title: '冬のワンマン「ひかりの粒」', venueId: 'v1', start: DateTime(2026, 12, 20, 18), price: 6800, capacity: 1800, sold: 1642),
      Show(id: 's2', tenantId: 't1', title: '年末カウントダウン定期公演', venueId: 'v4', start: DateTime(2026, 12, 30, 17), price: 4500, capacity: 400, sold: 214),
      Show(id: 's3', tenantId: 't2', title: '第18回公演「月とそらまめ」', venueId: 'v2', start: DateTime(2026, 12, 19, 14), price: 4000, capacity: 600, sold: 455),
      Show(id: 's4', tenantId: 't2', title: '第18回公演「月とそらまめ」千秋楽', venueId: 'v2', start: DateTime(2026, 12, 21, 13), price: 4000, capacity: 600, sold: 588),
      Show(id: 's5', tenantId: 't3', title: 'TOUR 2026 “LIGHTHOUSE” 東京', venueId: 'v3', start: DateTime(2026, 12, 27, 19), price: 5200, capacity: 350, sold: 331),
      Show(id: 's6', tenantId: 't4', title: '年忘れ対バンナイト', venueId: 'v3', start: DateTime(2026, 12, 29, 18, 30), price: 3000, capacity: 350, sold: 126),
      // 過去の公演（参戦記録用）
      Show(id: 'p1', tenantId: 't1', title: '春の定期公演', venueId: 'v4', start: DateTime(2026, 4, 18, 17), price: 4500, capacity: 400, sold: 400),
      Show(id: 'p2', tenantId: 't1', title: '初夏のフリーライブ', venueId: 'v4', start: DateTime(2026, 6, 7, 15), price: 0, capacity: 400, sold: 380),
      Show(id: 'p3', tenantId: 't1', title: '夏ツアー「SUN RAYS」東京', venueId: 'v1', start: DateTime(2026, 8, 22, 18), price: 6500, capacity: 1800, sold: 1800),
      Show(id: 'p4', tenantId: 't1', title: '秋の定期公演', venueId: 'v4', start: DateTime(2026, 10, 25, 17), price: 4500, capacity: 400, sold: 398),
      Show(id: 'p5', tenantId: 't3', title: 'ワンマン「港の灯」', venueId: 'v3', start: DateTime(2026, 9, 12, 19), price: 4800, capacity: 350, sold: 350),
      Show(id: 'p6', tenantId: 't2', title: '第17回公演「夏の鍵穴」', venueId: 'v2', start: DateTime(2026, 7, 11, 14), price: 3800, capacity: 600, sold: 520),
    ],
    products: [
      Product(id: 'g11', tenantId: 't1', name: 'ツアーTシャツ（ひかりの粒）', price: 4000, stock: 420, icon: 'shirt'),
      Product(id: 'g12', tenantId: 't1', name: 'マフラータオル', price: 2500, stock: 600, icon: 'towel'),
      Product(id: 'g13', tenantId: 't1', name: '公式ペンライト', price: 3500, stock: 180, icon: 'light', limit: 2),
      Product(id: 'g14', tenantId: 't1', name: 'ランダム生写真（5枚入）', price: 1000, stock: 1500, icon: 'photo', limit: 10),
      Product(id: 'g21', tenantId: 't2', name: '公演パンフレット', price: 2000, stock: 300, icon: 'book'),
      Product(id: 'g22', tenantId: 't2', name: '上演台本（サイン入り）', price: 3000, stock: 40, icon: 'book', limit: 1),
      Product(id: 'g23', tenantId: 't2', name: 'そらまめ缶バッジ', price: 500, stock: 400, icon: 'badge', limit: 5),
      Product(id: 'g31', tenantId: 't3', name: 'LIGHTHOUSE ロングT', price: 4500, stock: 160, icon: 'shirt'),
      Product(id: 'g32', tenantId: 't3', name: 'ライブ会場限定CD', price: 1500, stock: 200, icon: 'cd', limit: 2),
      Product(id: 'g33', tenantId: 't3', name: 'トートバッグ', price: 2800, stock: 120, icon: 'bag'),
      Product(id: 'g41', tenantId: 't4', name: 'ねじまきロゴTシャツ', price: 3500, stock: 90, icon: 'shirt'),
      Product(id: 'g42', tenantId: 't4', name: 'ドリンクチケット3枚綴り', price: 1500, stock: 300, icon: 'badge', limit: 2),
    ],
    slots: [],
    orders: [],
    tickets: [],
    attends: [],
    coupons: [],
    notices: [],
    campaigns: [],
    fans: [],
    accounts: [
      Account(email: 'admin@stagepass.example', name: 'STAGEPASS運営', tenantId: null, role: '運営'),
      Account(email: 'staff@luminas.example', name: 'ルミナス☆ナイン 運営', tenantId: 't1', role: '団体管理者'),
      Account(email: 'staff@soramame.example', name: '劇団そらまめ座 制作', tenantId: 't2', role: '団体管理者'),
      Account(email: 'staff@neonharbor.example', name: 'Neon Harbor マネージャー', tenantId: 't3', role: '団体管理者'),
      Account(email: 'staff@nejimaki.example', name: 'ねじまき ブッキング', tenantId: 't4', role: '団体管理者'),
      Account(email: 'goods@luminas.example', name: 'ルミナス☆ナイン 物販', tenantId: 't1', role: '物販スタッフ'),
    ],
    logs: [],
    sent: [],
  );

  final rnd = math.Random(26);
  // 受取時間枠：開演3時間前から30分ごとに4枠
  for (final sh in s.shows.where((x) => x.end.isAfter(now))) {
    final base = sh.start.subtract(const Duration(hours: 3));
    final cap = sh.capacity >= 1000 ? 80 : 40;
    for (var i = 0; i < 4; i++) {
      s.slots.add(Slot(id: '${sh.id}-k$i', showId: sh.id, start: base.add(Duration(minutes: 30 * i)), cap: cap, taken: (cap * (0.25 + rnd.nextDouble() * 0.5)).round()));
    }
  }

  // ファン（架空の名前を組み合わせて作る）
  const fam = ['さとう', 'すずき', 'たかはし', 'たなか', 'いとう', 'わたなべ', 'やまもと', 'なかむら', 'こばやし', 'かとう', 'よしだ', 'やまだ', 'ささき', 'まつもと', 'いのうえ', 'きむら'];
  const giv = ['ゆい', 'はると', 'あおい', 'そうた', 'ひなた', 'りく', 'めい', 'こはる', 'ゆうと', 'さくら', 'れん', 'みお', 'かえで', 'つむぎ', 'あさひ', 'ほのか', 'なぎさ', 'いつき'];
  const areas = ['東京都', '神奈川県', '埼玉県', '千葉県', '大阪府', '愛知県', '静岡県', '宮城県'];
  const counts = {'t1': 240, 't2': 150, 't3': 180, 't4': 110};
  var k = 2;
  counts.forEach((tid, n) {
    final t = s.tenants.firstWhere((x) => x.id == tid);
    for (var i = 0; i < n; i++) {
      final r = rnd.nextDouble();
      final visits = r < 0.18 ? 0 : (r < 0.62 ? 1 + rnd.nextInt(3) : (r < 0.88 ? 3 + rnd.nextInt(5) : 8 + rnd.nextInt(18)));
      final spend = visits == 0 ? 0 : (visits * (1200 + rnd.nextInt(4200)) ~/ 100) * 100;
      final joined = now.subtract(Duration(days: 20 + rnd.nextInt(900)));
      final last = visits == 0 ? null : now.subtract(Duration(days: 3 + rnd.nextInt(visits > 5 ? 60 : 240)));
      s.fans.add(Fan(
          id: 'F${(k++).toString().padLeft(4, '0')}',
          name: '${fam[rnd.nextInt(fam.length)]} ${giv[rnd.nextInt(giv.length)]}',
          tenantId: tid,
          memberNo: '${t.fanPrefix}-${100000 + rnd.nextInt(899999)}',
          joined: joined,
          visits: visits,
          spend: spend,
          last: last,
          area: areas[rnd.nextInt(areas.length)]));
    }
  });

  // デモの本人：ルミナス☆ナイン（参戦4回）と Neon Harbor（参戦1回）のファンクラブ会員
  s.fans.add(Fan(id: AppState.me, name: s.myName, tenantId: 't1', memberNo: 'LN-204817', joined: DateTime(2026, 3, 30), visits: 4, spend: 18500, last: DateTime(2026, 10, 25, 16), area: '東京都'));
  s.fans.add(Fan(id: AppState.me, name: s.myName, tenantId: 't3', memberNo: 'NH-551203', joined: DateTime(2026, 9, 1), visits: 1, spend: 4800, last: DateTime(2026, 9, 12, 18), area: '東京都'));
  var nth = 0;
  for (final pid in ['p1', 'p2', 'p3', 'p4']) {
    nth++;
    final sh = s.shows.firstWhere((x) => x.id == pid);
    s.attends.add(Attend(id: 'A$nth', fanId: AppState.me, showId: pid, tenantId: 't1', at: sh.doors.add(const Duration(minutes: 20)), nth: nth, how: '入場QR'));
  }
  s.attends.add(Attend(id: 'A9', fanId: AppState.me, showId: 'p5', tenantId: 't3', at: DateTime(2026, 9, 12, 18, 25), nth: 1, how: '会場チェックイン'));
  s.tickets.add(Ticket(id: 'T1', fanId: AppState.me, showId: 's1', seat: 'スタンド C-18', boughtAt: DateTime(2026, 11, 2, 21)));
  s.tickets.add(Ticket(id: 'T2', fanId: AppState.me, showId: 's5', seat: '整理番号 A-087', boughtAt: DateTime(2026, 11, 15, 12)));
  s.coupons.add(Coupon(
      id: 'C1',
      fanId: AppState.me,
      tenantId: 't1',
      title: 'シルバー到達記念 グッズ10%OFF',
      percent: 10,
      expires: DateTime(2027, 1, 31),
      reason: 'ランクアップ特典'));
  s.notices.add(Notice(
      id: 'N1',
      fanId: AppState.me,
      tenantId: 't1',
      title: '冬のワンマン グッズ事前注文スタート',
      body: '12/20 みなとベイアリーナ公演のグッズを事前注文できます。受取時間を選んで、当日は並ばずに受け取れます。',
      at: DateTime(2026, 12, 10, 19),
      kind: 'goods'));
  s.campaigns.add(Campaign(
      id: 'P1',
      tenantId: 't1',
      title: '冬のワンマン グッズ事前注文スタート',
      body: '12/20 公演のグッズを事前注文できます。',
      segment: 'ticket',
      reach: 168,
      opened: 97,
      at: DateTime(2026, 12, 10, 19),
      visitsAfter: 0));
  s.campaigns.add(Campaign(
      id: 'P2',
      tenantId: 't1',
      title: 'お久しぶりです！年末定期公演のお知らせ',
      body: '12/30 の定期公演、チケット発売中です。',
      segment: 'dormant',
      reach: 61,
      opened: 14,
      at: DateTime(2026, 12, 5, 12),
      visitsAfter: 0));
  // 本人以外の事前注文（管理Webの受け渡し画面用）
  final others = s.fans.where((f) => f.tenantId == 't1' && f.visits > 2).take(12).toList();
  var gi = 0;
  for (final f in others) {
    gi++;
    final sl = s.slots.firstWhere((x) => x.id == 's1-k${gi % 4}');
    s.orders.add(Order(
        id: 'G$gi',
        fanId: f.id,
        showId: 's1',
        slotId: sl.id,
        lines: [OrderLine(productId: 'g11', qty: 1, price: 4000), OrderLine(productId: 'g14', qty: 1 + gi % 4, price: 1000)],
        total: 4000 + (1 + gi % 4) * 1000,
        discount: 0,
        status: '準備中',
        createdAt: DateTime(2026, 12, 11, 8 + gi)));
  }
  log(s, 'システム', '模擬データを用意しました（架空の団体・ファン）');
  return s;
}
