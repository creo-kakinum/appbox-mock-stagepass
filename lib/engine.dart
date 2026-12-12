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
    if (t.fanId == s.me && t.showId == showId) return t;
  }
  return null;
}

List<Attend> myAttends(AppState s, [String? tenantId]) {
  final l = s.attends.where((a) => a.fanId == s.me && (tenantId == null || a.tenantId == tenantId)).toList();
  l.sort((a, b) => b.at.compareTo(a.at));
  return l;
}

List<Order> myOrders(AppState s) {
  final l = s.orders.where((o) => o.fanId == s.me).toList();
  l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return l;
}

List<Coupon> myCoupons(AppState s, {String? tenantId, bool usableOnly = true}) => s.coupons
    .where((c) =>
        c.fanId == s.me &&
        (tenantId == null || c.tenantId == tenantId) &&
        (!usableOnly || (!c.used && c.expires.isAfter(s.now))))
    .toList();

List<Notice> myNotices(AppState s) {
  final l = s.notices.where((n) => n.fanId == s.me).toList();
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
  if (s.attends.any((a) => a.fanId == s.me && a.showId == sh.id)) return 'この公演はチェックイン済みです';
  if (!entryOpen(s, sh)) return 'チェックインは開演3時間前から終演までです';
  if (s.atVenue != sh.venueId) return '会場に着くとチェックインできます（位置情報）';
  return null;
}

void log(AppState s, String who, String what) {
  s.logs.insert(0, LogEntry(at: s.now, who: who, what: what));
  if (s.logs.length > 300) s.logs.removeRange(300, s.logs.length);
}

Notice notify(AppState s, String? tenantId, String title, String body, {String kind = 'info'}) {
  final n = Notice(id: s.nextId('N'), fanId: s.me, tenantId: tenantId, title: title, body: body, at: s.now, kind: kind);
  s.notices.add(n);
  return n;
}

/// 推しをフォローする。初めての団体ならファンクラブ会員として登録する
void setFollows(AppState s, List<String> ids) {
  s.follows = List<String>.from(ids);
  for (final id in ids) {
    if (fanOf(s, s.me, id) == null) {
      final t = tenantById(s, id);
      s.fans.add(Fan(
          id: s.me,
          name: s.myName,
          tenantId: id,
          memberNo: '${t.fanPrefix}-${(100000 + s.seq * 7 % 899999)}',
          joined: s.now,
          visits: 0,
          spend: 0,
          area: '東京都',
          expires: s.now.add(const Duration(days: 365))));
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
  if (fanId != s.me) return out;
  final a = Attend(id: s.nextId('A'), fanId: fanId, showId: sh.id, tenantId: sh.tenantId, at: s.now, nth: f.visits, how: how);
  s.attends.add(a);
  addPoints(s, 100, '参戦（${sh.title}）');
  final tn = tenantById(s, sh.tenantId);
  out.add(notify(s, sh.tenantId, '参戦カードが届きました', '${tn.name}「${sh.title}」通算${f.visits}回目の参戦です。推しポイント+100', kind: 'attend'));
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
  log(s, fanId == s.me ? s.myName : f.name, '参戦記録（$how）${sh.title}');
  return out;
}

/// 公式プレイガイド（外部）で買ったチケットを、受付番号で登録する。アプリ内では販売・決済しない
Ticket registerTicket(AppState s, String showId, String code) {
  final sh = showById(s, showId);
  final ex = myTicket(s, showId);
  if (ex != null) return ex;
  final c = code.trim().toUpperCase();
  if (!RegExp(r'^[A-Z0-9-]{6,}$').hasMatch(c)) throw '受付番号は英数字6文字以上で入力してください（チケットの購入完了メールに記載）';
  if (s.tickets.any((t) => t.code == c)) throw 'この受付番号はすでに登録されています';
  final n = sh.sold;
  final seat = sh.capacity >= 1000 ? 'スタンド ${String.fromCharCode(65 + n % 8)}-${n % 40 + 1}' : '整理番号 A-${(n % 300 + 1).toString().padLeft(3, '0')}';
  final t = Ticket(id: s.nextId('T'), fanId: s.me, showId: showId, seat: seat, boughtAt: s.now, code: c);
  s.tickets.add(t);
  log(s, s.myName, 'チケット登録 ${sh.title}（$c）');
  return t;
}

/// グッズを取り置き予約する（支払いは会場の受取時）。問題があれば理由の文字列を投げる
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
      fanId: s.me,
      showId: showId,
      slotId: slotId,
      lines: lines,
      total: sub - discount,
      discount: discount,
      status: '準備中',
      createdAt: s.now,
      couponId: couponId);
  s.orders.add(o);
  log(s, s.myName, 'グッズ取り置き予約 ${yen(o.total)}（${fmtTime(slot.start)}受取・会場払い）');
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
  log(s, s.myName, '取り置き予約を取消 ${o.id}');
}

/// 公演のグッズを「受取可能」にする（物販スタッフの準備完了）
List<Notice> markReady(AppState s, String showId) {
  final out = <Notice>[];
  final sh = showById(s, showId);
  for (final o in s.orders.where((o) => o.showId == showId && o.status == '準備中')) {
    o.status = '受取可能';
    if (o.fanId == s.me) {
      final sl = slotById(s, o.slotId);
      out.add(notify(s, sh.tenantId, 'グッズの準備ができました', '${fmtTime(sl.start)}〜${fmtTime(sl.end)}に物販の「取り置き受取」レーンへ。受取QRを見せて、お支払い（${yen(o.total)}）と受け取りができます。',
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
  final f = fanOf(s, o.fanId, showById(s, o.showId).tenantId);
  if (f != null) f.spend += o.total;
  if (o.fanId == s.me) addPoints(s, 30, 'グッズを受け取った');
  log(s, who, 'グッズ受け渡し・会計 ${o.id} ${yen(o.total)}');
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
      if (s.profiles.any((p) => p.id == f.id)) return s.tickets.any((t) => t.fanId == f.id && t.showId == next.id);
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
  final me = fanOf(s, s.me, tenantId);
  final next = upcoming(s, [tenantId]);
  if (me != null && s.follows.contains(tenantId) && inSegment(s, me, seg, next.isEmpty ? null : next.first)) {
    out.add(notify(s, tenantId, title, body, kind: 'campaign'));
    if (couponPercent > 0) {
      s.coupons.add(Coupon(
          id: s.nextId('C'),
          fanId: s.me,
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
  for (final t in s.tickets.where((t) => t.fanId == s.me)) {
    final sh = showById(s, t.showId);
    if (!sh.end.isAfter(s.now)) continue;
    final tn = tenantById(s, sh.tenantId);
    final eve = dayOf(sh.start).subtract(const Duration(days: 1));
    final k1 = 'remind:${s.me}:${sh.id}';
    if (!s.now.isBefore(eve) && dayOf(s.now).isBefore(dayOf(sh.start)) && !s.sent.contains(k1)) {
      s.sent.add(k1);
      final has = s.orders.any((o) => o.fanId == s.me && o.showId == sh.id && o.status != 'キャンセル');
      Trip? tr;
      for (final x in s.trips) {
        if (x.fanId == s.me && x.showId == sh.id && x.go.isNotEmpty) tr = x;
      }
      out.add(notify(s, sh.tenantId, '明日は${tn.name}の公演です${tr == null ? '' : '（行き：${tr.go}）'}', '「${sh.title}」${fmtTime(sh.doors)}開場。${has ? '取り置きしたグッズは受取QRで受け取れます。' : 'グッズの取り置き予約は前日まで。並ばずに受け取れます。'}',
          kind: 'remind'));
    }
    final k2 = 'today:${s.me}:${sh.id}';
    if (sameDay(s.now, sh.start) && !s.sent.contains(k2)) {
      s.sent.add(k2);
      out.add(notify(s, sh.tenantId, '本日開催「${sh.title}」', '${venueById(s, sh.venueId).name}で${fmtTime(sh.doors)}開場。会場に着いたらアプリでチェックインして参戦カードを受け取りましょう。',
          kind: 'remind'));
    }
  }
  out.addAll(requestAutomations(s));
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

/// ほかのファンの取り置き予約が入る（混雑のシミュレーション）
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
  final fs = fansOf(s, sh.tenantId).where((f) => f.id != s.me).toList();
  final f = fs[math.Random(s.seq).nextInt(fs.length)];
  s.seq++;
  f.visits++;
  f.last = s.now;
  log(s, '入場受付', '${f.name}（${f.memberNo}）入場 ${sh.title}');
  return '${f.name}さん 通算${f.visits}回目（${rankOf(f.visits)}）';
}


// ---------------------------------------------------------------- 推しポイント・ミッション

String dayKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

int myPoints(AppState s) => s.points.where((p) => p.fanId == s.me).fold<int>(0, (a, p) => a + p.pts);

List<PointTx> myPointTx(AppState s) {
  final l = s.points.where((p) => p.fanId == s.me).toList();
  l.sort((a, b) => b.at.compareTo(a.at));
  return l;
}

void addPoints(AppState s, int pts, String why) {
  s.points.add(PointTx(fanId: s.me, at: s.now, pts: pts, why: why));
}

void addPointsAt(AppState s, String fanId, DateTime at, int pts, String why) {
  s.points.add(PointTx(fanId: fanId, at: at, pts: pts, why: why));
}

int _todayCount(AppState s, String prefix) => s.points.where((p) => p.fanId == s.me && sameDay(p.at, s.now) && p.why.startsWith(prefix) && p.pts > 0).length;

/// 毎日の推しチェック。今日すでにしていれば false
bool dailyCheck(AppState s) {
  final k = dayKey(s.now);
  if (s.lastCheck == k) return false;
  s.lastCheck = k;
  addPoints(s, 10, '推しチェック');
  return true;
}

bool checkedToday(AppState s) => s.lastCheck == dayKey(s.now);

/// 連続で推しチェックした日数（今日を含む。今日まだなら昨日まで）
int checkStreak(AppState s) {
  final days = s.points.where((p) => p.fanId == s.me && p.why == '推しチェック').map((p) => dayKey(p.at)).toSet();
  var d = dayOf(s.now);
  if (!days.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(dayKey(d))) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}

class Mission {
  Mission(this.title, this.pts, this.done, this.goal, this.tab);
  final String title;
  final int pts;
  final int done;
  final int goal;
  final int tab; // 押したときに開くタブ
  bool get complete => done >= goal;
}

/// 今日と今月のミッション（達成すると、それぞれの操作でポイントが入る）
List<Mission> missions(AppState s) {
  final monthLetters = s.letters.where((l) => l.fanId == s.me && l.at.year == s.now.year && l.at.month == s.now.month).length;
  final monthAttends = myAttends(s).where((a) => a.at.year == s.now.year && a.at.month == s.now.month).length;
  final orders = s.orders.where((o) => o.fanId == s.me && o.status != 'キャンセル' && o.createdAt.month == s.now.month).length;
  return [
    Mission('推しチェック', 10, checkedToday(s) ? 1 : 0, 1, 0),
    Mission('タイムラインにいいね', 2, _todayCount(s, 'いいね'), 3, 1),
    Mission('今月 応援レターを送る', 20, monthLetters, 1, 1),
    Mission('今月 グッズを取り置き予約', 0, orders, 1, 2),
    Mission('今月 現場に参戦する', 100, monthAttends, 1, 3),
  ];
}

// ---------------------------------------------------------------- タイムライン・レター

List<Post> feed(AppState s, Iterable<String> tenantIds) {
  final ids = tenantIds.toSet();
  final l = s.posts.where((p) => ids.contains(p.tenantId) && !p.at.isAfter(s.now)).toList();
  l.sort((a, b) => b.at.compareTo(a.at));
  return l;
}

/// いいね（もう一度押すと取り消し）。1日3回までポイントが入る
void likePost(AppState s, String postId) {
  final p = s.posts.firstWhere((x) => x.id == postId);
  final on = !p.likedBy.contains(s.me);
  if (on) {
    p.likedBy.add(s.me);
  } else {
    p.likedBy.remove(s.me);
  }
  p.likes += on ? 1 : -1;
  if (on && _todayCount(s, 'いいね') < 3) addPoints(s, 2, 'いいね');
}

/// 応援レターを送る。1日1回までポイントが入る
Letter sendLetter(AppState s, String tenantId, String to, String body, int paper) {
  final b = body.trim();
  if (b.length < 5) throw 'レターは5文字以上で書いてください';
  if (b.length > 400) throw 'レターは400文字までです';
  final l = Letter(id: s.nextId('L'), fanId: s.me, fanName: s.myName, tenantId: tenantId, to: to, body: b, paper: paper, at: s.now);
  s.letters.add(l);
  if (_todayCount(s, '応援レター') == 0) addPoints(s, 20, '応援レター');
  log(s, s.myName, '応援レター → $to');
  return l;
}

/// メンバーが「読んだよ」のハートを返す（管理Web）
List<Notice> heartLetter(AppState s, String letterId, String who) {
  final l = s.letters.firstWhere((x) => x.id == letterId);
  if (l.heartAt != null) return const [];
  l.heartAt = s.now;
  log(s, who, '応援レターにハート（${l.fanName}さん → ${l.to}）');
  if (l.fanId != s.me) return const [];
  return [notify(s, l.tenantId, '${l.to}があなたのレターを読みました', '「${l.body.length > 24 ? '${l.body.substring(0, 24)}…' : l.body}」にハートが届きました。', kind: 'letter')];
}

/// タイムラインに投稿する（管理Web）。フォロー中のファンに通知
List<Notice> addPost(AppState s, String tenantId, String author, String body, int art, String who) {
  final p = Post(id: s.nextId('S'), tenantId: tenantId, author: author, body: body.trim(), at: s.now, likes: 0, art: art);
  s.posts.add(p);
  log(s, who, 'タイムライン投稿（$author）');
  if (!s.follows.contains(tenantId)) return const [];
  return [notify(s, tenantId, '$authorが投稿しました', p.body.length > 40 ? '${p.body.substring(0, 40)}…' : p.body, kind: 'post')];
}

// ---------------------------------------------------------------- 特典

int myEntries(AppState s, Reward r) => r.entriesBy[s.me] ?? 0;
bool iWon(AppState s, Reward r) => r.wonBy.contains(s.me);
bool isLiked(AppState s, Post p) => p.likedBy.contains(s.me);

/// 特典に応募する（ポイントを使う）。すぐもらえる特典はその場で受け取り
void enterReward(AppState s, String rewardId, int n) {
  final r = s.rewards.firstWhere((x) => x.id == rewardId);
  if (r.drawn) throw '抽選は終わりました';
  if (!s.now.isBefore(r.deadline)) throw '応募の受付は終わりました';
  if (r.instant && myEntries(s, r) > 0) throw 'すでに受け取っています';
  final cost = r.cost * n;
  if (myPoints(s) < cost) throw 'ポイントが足りません（あと${cost - myPoints(s)}pt）';
  addPoints(s, -cost, '特典に応募：${r.title}');
  r.entriesBy[s.me] = myEntries(s, r) + n;
  r.entries += n;
  if (r.instant) r.wonBy.add(s.me);
  log(s, s.myName, '特典 ${r.title} ×$n（${cost}pt）');
}

/// 抽選する（管理Web）。応募口数に応じて当選しやすくなる
List<Notice> drawReward(AppState s, String rewardId, String who) {
  final r = s.rewards.firstWhere((x) => x.id == rewardId);
  if (r.drawn || r.instant) return const [];
  r.drawn = true;
  final out = <Notice>[];
  // 応募したモックユーザーそれぞれに結果を出す（通知は操作中のユーザーにだけ届く）
  final rnd = math.Random(s.seq);
  r.entriesBy.forEach((fanId, n) {
    final chance = math.min(1.0, n * r.winners * 4 / math.max(1, r.entries));
    final won = rnd.nextDouble() < chance;
    if (won) r.wonBy.add(fanId);
    if (fanId == s.me) {
      out.add(notify(s, r.tenantId, won ? '当選しました！「${r.title}」' : '抽選結果のお知らせ「${r.title}」',
          won ? 'おめでとうございます。受け取り方法はマイページの「特典」で確認できます。' : '今回は落選となりました。次の特典もお楽しみに。',
          kind: won ? 'coupon' : 'info'));
    }
  });
  log(s, who, '特典の抽選 ${r.title}（応募${r.entries}口・当選${r.winners}名）');
  return out;
}

// ---------------------------------------------------------------- 参戦メモ・応援モード

void saveMemo(AppState s, String attendId, int rating, String best, String memo) {
  final a = s.attends.firstWhere((x) => x.id == attendId);
  final first = a.rating == 0 && a.best.isEmpty && a.memo.isEmpty;
  a.rating = rating;
  a.best = best.trim();
  a.memo = memo.trim();
  if (first && (rating > 0 || a.best.isNotEmpty || a.memo.isNotEmpty)) addPoints(s, 15, '参戦メモ');
}

/// いま応援モードを使える公演（チェックイン済みで終演前）
Show? liveShow(AppState s) {
  for (final a in myAttends(s)) {
    final sh = showById(s, a.showId);
    if (!s.now.isBefore(sh.doors) && s.now.isBefore(sh.end)) return sh;
  }
  return null;
}

/// 会場全体の応援の数（ほかのファンの分は来場者数から模擬）
int venueCheers(AppState s, Show sh) {
  final mins = math.max(0, s.now.difference(sh.doors).inMinutes);
  return sh.sold * (12 + mins ~/ 4) + s.cheers;
}


// ---------------------------------------------------------------- 利用者の要望から（申込・分配・会員期限・追い買い・出費・遠征）

List<Entry> myApplies(AppState s) {
  final l = s.entries.where((e) => e.fanId == s.me).toList();
  l.sort((a, b) => a.resultAt.compareTo(b.resultAt));
  return l;
}

/// プレイガイドで抽選に申し込んだことを記録する（当落発表と入金期限をアプリが知らせる）
Entry addEntry(AppState s, String showId, int seats) {
  if (s.entries.any((e) => e.fanId == s.me && e.showId == showId && e.status != '落選')) throw 'この公演はすでに記録しています';
  final r = dayOf(s.now).add(const Duration(days: 3, hours: 12));
  final e = Entry(id: s.nextId('E'), fanId: s.me, showId: showId, seats: seats, resultAt: r, payBy: r.add(const Duration(days: 3, hours: 11, minutes: 59)), guide: 'ステージぴあっと（架空）');
  s.entries.add(e);
  log(s, s.myName, '抽選申込を記録 ${showById(s, showId).title}');
  return e;
}

/// 入金したら記録する（支払いはプレイガイドで行う）。チケットが自動で登録される
Ticket markPaid(AppState s, String entryId) {
  final e = s.entries.firstWhere((x) => x.id == entryId);
  if (e.status != '当選') throw '当選したチケットだけ入金済みにできます';
  e.status = '入金済';
  final sh = showById(s, e.showId);
  final n = sh.sold;
  final seat = sh.capacity >= 1000 ? 'スタンド ${String.fromCharCode(65 + n % 8)}-${n % 40 + 1}' : '整理番号 A-${(n % 300 + 1).toString().padLeft(3, '0')}';
  final t = Ticket(id: s.nextId('T'), fanId: s.me, showId: e.showId, seat: seat, boughtAt: s.now, code: 'PG-${8000000 + s.seq}', seats: e.seats);
  s.tickets.add(t);
  log(s, s.myName, '入金済みにして電子チケットを受け取り ${sh.title}');
  return t;
}

/// 同行者にチケットを分配する
void shareTicket(AppState s, String ticketId, String name) {
  final t = s.tickets.firstWhere((x) => x.id == ticketId);
  if (t.seats < 2) throw '1枚のチケットは分配できません';
  if (t.used) throw '入場済みのチケットは分配できません';
  final n = name.trim();
  if (n.isEmpty) throw '同行者のSTAGEPASS IDか名前を入れてください';
  t.companion = n;
  t.companionState = '送付済';
  log(s, s.myName, 'チケットを同行者に分配（$n）');
}

void unshareTicket(AppState s, String ticketId) {
  final t = s.tickets.firstWhere((x) => x.id == ticketId);
  if (t.used) throw '入場済みのため戻せません';
  t.companion = null;
  t.companionState = '';
}

/// ファンクラブの残り日数（期限なしは null）
int? daysLeft(AppState s, Fan f) => f.expires == null ? null : dayOf(f.expires!).difference(dayOf(s.now)).inDays;

/// 会員の更新（手続きと支払いは公式ファンクラブサイトで行う）
void renewMember(AppState s, String tenantId) {
  final f = fanOf(s, s.me, tenantId);
  if (f == null) return;
  final base = f.expires == null || f.expires!.isBefore(s.now) ? s.now : f.expires!;
  f.expires = DateTime(base.year + 1, base.month, base.day);
  log(s, s.myName, 'ファンクラブを更新 ${tenantById(s, tenantId).name}');
}

/// 取り置きに追加する（追い買い）。受け取り時間の前まで
Order addToOrder(AppState s, String orderId, Map<String, int> qty) {
  final o = s.orders.firstWhere((x) => x.id == orderId);
  final sl = slotById(s, o.slotId);
  if (o.status == '受取済' || o.status == 'キャンセル') throw 'この取り置きには追加できません';
  if (!s.now.isBefore(sl.start)) throw '受け取り時間を過ぎたため追加できません';
  final lines = List<OrderLine>.from(o.lines);
  var add = 0;
  qty.forEach((pid, q) {
    if (q <= 0) return;
    final p = productById(s, pid);
    final have = lines.where((l) => l.productId == pid).fold<int>(0, (a, l) => a + l.qty);
    if (have + q > p.limit) throw '${p.name}はおひとり${p.limit}点までです';
    if (q > p.stock) throw '${p.name}の在庫が足りません';
    lines.add(OrderLine(productId: pid, qty: q, price: p.price));
    add += p.price * q;
  });
  if (add == 0) throw '追加するグッズを選んでください';
  var pct = 0;
  for (final c in s.coupons) {
    if (c.id == o.couponId) pct = c.percent;
  }
  qty.forEach((pid, q) {
    if (q > 0) productById(s, pid).stock -= q;
  });
  final sub = lines.fold<int>(0, (a, l) => a + l.price * l.qty);
  final n = Order(
      id: o.id,
      fanId: o.fanId,
      showId: o.showId,
      slotId: o.slotId,
      lines: lines,
      total: sub - sub * pct ~/ 100,
      discount: sub * pct ~/ 100,
      status: o.status,
      createdAt: o.createdAt,
      couponId: o.couponId);
  s.orders[s.orders.indexOf(o)] = n;
  log(s, s.myName, '取り置きに追加（追い買い）${yen(add)}');
  return n;
}

/// 会場物販の待ち時間（分）の目安。取り置きレーンはほぼ待たない
int goodsWait(AppState s, Show sh) {
  final h = s.now.difference(sh.start.subtract(const Duration(hours: 3))).inMinutes;
  if (h < 0 || s.now.isAfter(sh.end)) return 0;
  final base = (sh.sold / 20).round();
  return math.max(5, base - h ~/ 3);
}

bool setlistOpen(AppState s, Show sh) => !sh.end.isAfter(s.now) && sh.setlist.isNotEmpty;

class Spend {
  Spend(this.tickets, this.goods, this.planned, this.items);
  final int tickets;
  final int goods;
  final int planned; // 取り置き中（会場で支払う予定）
  final List<MapEntry<String, int>> items;
  int get total => tickets + goods;
}

/// その月の推し活の出費（チケット＋受け取ったグッズ）と、これから払う予定
Spend spendOf(AppState s, int year, int month) {
  var tk = 0, gd = 0, pl = 0;
  final items = <MapEntry<String, int>>[];
  for (final t in s.tickets.where((t) => t.fanId == s.me && t.boughtAt.year == year && t.boughtAt.month == month)) {
    final sh = showById(s, t.showId);
    tk += sh.price * t.seats;
    items.add(MapEntry('チケット ${sh.title}（${t.seats}枚）', sh.price * t.seats));
  }
  for (final o in s.orders.where((o) => o.fanId == s.me)) {
    if (o.status == '受取済' && o.pickedAt != null && o.pickedAt!.year == year && o.pickedAt!.month == month) {
      gd += o.total;
      items.add(MapEntry('グッズ ${showById(s, o.showId).title}', o.total));
    } else if (o.status == '準備中' || o.status == '受取可能') {
      pl += o.total;
    }
  }
  return Spend(tk, gd, pl, items);
}

Trip tripOf(AppState s, String showId) {
  for (final t in s.trips) {
    if (t.fanId == s.me && t.showId == showId) return t;
  }
  final t = Trip(fanId: s.me, showId: showId);
  s.trips.add(t);
  return t;
}

class CalEvent {
  CalEvent(this.day, this.kind, this.title, this.color, {this.showId, this.entryId});
  final DateTime day;
  final String kind; // 公演 / 当落発表 / 入金期限 / 会員期限 / 受け取り
  final String title;
  final int color;
  final String? showId;
  final String? entryId;
}

/// 予定カレンダーに出すできごと
List<CalEvent> calendar(AppState s, DateTime from, DateTime to) {
  final out = <CalEvent>[];
  bool inRange(DateTime d) => !d.isBefore(dayOf(from)) && d.isBefore(to);
  for (final sh in s.shows.where((x) => s.follows.contains(x.tenantId))) {
    if (inRange(sh.start)) {
      final mine = myTicket(s, sh.id) != null;
      out.add(CalEvent(sh.start, '公演', '${mine ? '参戦 ' : ''}${sh.title}', tenantById(s, sh.tenantId).color, showId: sh.id));
    }
  }
  for (final e in myApplies(s)) {
    final sh = showById(s, e.showId);
    if (e.status == '抽選中' && inRange(e.resultAt)) out.add(CalEvent(e.resultAt, '当落発表', sh.title, 0xFFFFC14D, showId: sh.id, entryId: e.id));
    if ((e.status == '抽選中' || e.status == '当選') && inRange(e.payBy)) out.add(CalEvent(e.payBy, '入金期限', sh.title, 0xFFFF8A5B, showId: sh.id, entryId: e.id));
  }
  for (final f in s.fans.where((f) => f.id == s.me && s.follows.contains(f.tenantId))) {
    if (f.expires != null && inRange(f.expires!)) out.add(CalEvent(f.expires!, '会員期限', '${tenantById(s, f.tenantId).name} ファンクラブ', 0xFFB8C4FF));
  }
  for (final o in myOrders(s).where((o) => o.status == '準備中' || o.status == '受取可能')) {
    final sl = slotById(s, o.slotId);
    if (inRange(sl.start)) out.add(CalEvent(sl.start, '受け取り', 'グッズ ${fmtTime(sl.start)}〜', 0xFF5BD69A, showId: o.showId));
  }
  out.sort((a, b) => a.day.compareTo(b.day));
  return out;
}

/// 申込・分配・会員期限の自動のお知らせ（時間が進んだとき）
List<Notice> requestAutomations(AppState s) {
  final out = <Notice>[];
  for (final e in myApplies(s)) {
    final sh = showById(s, e.showId);
    if (e.status == '抽選中' && !s.now.isBefore(e.resultAt)) {
      e.status = '当選';
      out.add(notify(s, sh.tenantId, '当選しました！「${sh.title}」', '${e.seats}枚 当選です。入金期限は${fmtDateTime(e.payBy)}。${e.guide}で入金したら、アプリで「入金済み」にしてください。', kind: 'entry'));
    }
    final k = 'pay:${s.me}:${e.id}';
    if (e.status == '当選' && !s.now.isBefore(e.payBy.subtract(const Duration(days: 1))) && s.now.isBefore(e.payBy) && !s.sent.contains(k)) {
      s.sent.add(k);
      out.add(notify(s, sh.tenantId, '入金期限は明日までです', '「${sh.title}」の入金期限は${fmtDateTime(e.payBy)}。期限を過ぎると当選が取り消されます。', kind: 'entry'));
    }
    if (e.status == '当選' && !s.now.isBefore(e.payBy)) {
      e.status = '期限切れ';
      out.add(notify(s, sh.tenantId, '入金期限を過ぎました', '「${sh.title}」の当選は取り消されました。', kind: 'entry'));
    }
  }
  for (final t in s.tickets.where((t) => t.fanId == s.me && t.companionState == '送付済')) {
    t.companionState = '受取済';
    out.add(notify(s, showById(s, t.showId).tenantId, '${t.companion}さんがチケットを受け取りました', '「${showById(s, t.showId).title}」当日はそれぞれのスマホで入場できます。', kind: 'remind'));
  }
  for (final f in s.fans.where((f) => f.id == s.me && s.follows.contains(f.tenantId))) {
    final d = daysLeft(s, f);
    if (d == null) continue;
    if (d < 0) continue;
    // いちばん近い区切り（60・30・7・1日前）で1回だけ知らせる
    int? th;
    for (final x in [1, 7, 30, 60]) {
      if (d <= x) {
        th = x;
        break;
      }
    }
    if (th == null) continue;
    final k = 'fc:${s.me}:${f.tenantId}:$th:${f.expires!.year}';
    if (!s.sent.contains(k)) {
      for (final x in [1, 7, 30, 60]) {
        if (x >= th) s.sent.add('fc:${s.me}:${f.tenantId}:$x:${f.expires!.year}');
      }
      out.add(notify(s, f.tenantId, 'ファンクラブの有効期限まであと$d日', '${tenantById(s, f.tenantId).name}の会員期限は${fmtDate(f.expires!)}。更新を忘れると、先行抽選に申し込めなくなります。', kind: 'member'));
    }
  }
  return out;
}

// ---------------------------------------------------------------- 模擬データ

AppState seedState() {
  final now = DateTime(2026, 12, 12, 10, 0);
  final s = AppState(
    now: now,
    tenants: [
      Tenant(id: 't1', name: 'ルミナス☆ナイン', kind: 'アイドル', color: 0xFFFF4F8B, catchCopy: '9人で照らす、きみの毎日。', plan: 'スタンダード', fanPrefix: 'LN', members: const [
        Member(name: 'ひより', color: 0xFFFF4F8B, part: 'リーダー'),
        Member(name: 'あかり', color: 0xFFFF6B3D),
        Member(name: 'つむぎ', color: 0xFFFFC23D),
        Member(name: 'みどり', color: 0xFF4FD67A),
        Member(name: 'そら', color: 0xFF3DB6FF),
        Member(name: 'るな', color: 0xFF6B6BFF),
        Member(name: 'すみれ', color: 0xFFB45CFF),
        Member(name: 'ゆき', color: 0xFFF2F2F2),
        Member(name: 'もも', color: 0xFFFF9EC8),
      ]),
      Tenant(id: 't2', name: '劇団そらまめ座', kind: '劇団', color: 0xFF2FB37A, catchCopy: '笑って、ちょっと泣ける小劇場。', plan: 'ライト', fanPrefix: 'SM', members: const [
        Member(name: '豆田 一平', color: 0xFF2FB37A, part: '座長'),
        Member(name: '月岡 さや', color: 0xFFE8D25A, part: '看板女優'),
      ]),
      Tenant(id: 't3', name: 'Neon Harbor', kind: 'バンド', color: 0xFF3B9BFF, catchCopy: '港町から鳴らすギターロック。', plan: 'スタンダード', fanPrefix: 'NH', members: const [
        Member(name: 'カイト', color: 0xFF3B9BFF, part: 'Vo/Gt'),
        Member(name: 'ミナト', color: 0xFF5EE6E6, part: 'Ba'),
        Member(name: 'リョウ', color: 0xFFB8C4FF, part: 'Dr'),
      ]),
      Tenant(id: 't4', name: 'ライブハウス ねじまき', kind: 'ライブハウス', color: 0xFFFFA41B, catchCopy: '下北の小さな大舞台。', plan: 'ライト', fanPrefix: 'NJ', members: const [
        Member(name: 'ねじまき店長', color: 0xFFFFA41B),
      ]),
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
      Show(id: 'p7', tenantId: 't3', title: '春の対バン「潮騒」', venueId: 'v3', start: DateTime(2026, 3, 21, 19), price: 3800, capacity: 350, sold: 340),
      Show(id: 'p8', tenantId: 't3', title: 'ワンマン「夜明けの埠頭」', venueId: 'v4', start: DateTime(2026, 6, 20, 18, 30), price: 4500, capacity: 400, sold: 400),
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
    posts: [],
    letters: [],
    points: [],
    rewards: [],
    entries: [],
    trips: [],
    profiles: [
      UserProfile(id: 'F0001', name: 'ほしの みく', label: '常連ファン（アイドル・バンド）'),
      UserProfile(id: 'F0002', name: 'あおい りん', label: 'はじめてのファン'),
      UserProfile(id: 'F0003', name: 'くろさき じん', label: 'スーパーファン（バンド）', follows: ['t3', 't4'], agreed: true, notif: true, loggedIn: true),
    ],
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
  s.fans.add(Fan(id: s.me, name: s.myName, tenantId: 't1', memberNo: 'LN-204817', joined: DateTime(2026, 3, 30), visits: 4, spend: 18500, last: DateTime(2026, 10, 25, 16), area: '東京都', expires: DateTime(2027, 3, 29)));
  s.fans.add(Fan(id: s.me, name: s.myName, tenantId: 't3', memberNo: 'NH-551203', joined: DateTime(2026, 9, 1), visits: 1, spend: 4800, last: DateTime(2026, 9, 12, 18), area: '東京都', expires: DateTime(2027, 1, 5)));
  var nth = 0;
  for (final pid in ['p1', 'p2', 'p3', 'p4']) {
    nth++;
    final sh = s.shows.firstWhere((x) => x.id == pid);
    s.attends.add(Attend(id: 'A$nth', fanId: s.me, showId: pid, tenantId: 't1', at: sh.doors.add(const Duration(minutes: 20)), nth: nth, how: '入場QR'));
  }
  s.attends.add(Attend(id: 'A9', fanId: s.me, showId: 'p5', tenantId: 't3', at: DateTime(2026, 9, 12, 18, 25), nth: 1, how: '会場チェックイン'));
  s.tickets.add(Ticket(id: 'T1', fanId: s.me, showId: 's1', seat: 'スタンド C-18', boughtAt: DateTime(2026, 11, 2, 21), code: 'PG-7730214', seats: 2));
  s.tickets.add(Ticket(id: 'T2', fanId: s.me, showId: 's5', seat: '整理番号 A-087', boughtAt: DateTime(2026, 11, 15, 12), code: 'PG-8102655'));
  s.coupons.add(Coupon(
      id: 'C1',
      fanId: s.me,
      tenantId: 't1',
      title: 'シルバー到達記念 グッズ10%OFF',
      percent: 10,
      expires: DateTime(2027, 1, 31),
      reason: 'ランクアップ特典'));
  s.notices.add(Notice(
      id: 'N1',
      fanId: s.me,
      tenantId: 't1',
      title: '冬のワンマン グッズ取り置き予約スタート',
      body: '12/20 みなとベイアリーナ公演のグッズを取り置き予約できます。受取時間を選べば当日は並ばずに受け取れて、支払いは会場でOKです。',
      at: DateTime(2026, 12, 10, 19),
      kind: 'goods'));
  s.campaigns.add(Campaign(
      id: 'P1',
      tenantId: 't1',
      title: '冬のワンマン グッズ取り置き予約スタート',
      body: '12/20 公演のグッズを取り置き予約できます。',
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
  // 本人以外の取り置き予約（管理Webの受け渡し画面用）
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


  // スーパーファン（くろさき じん）：Neon Harbor に通算11回。アプリ導入前の参戦は会員記録から移行済み
  s.fans.add(Fan(id: 'F0003', name: 'くろさき じん', tenantId: 't3', memberNo: 'NH-100042', joined: DateTime(2024, 5, 3), visits: 11, spend: 52800, last: DateTime(2026, 9, 12, 18), area: '神奈川県', expires: DateTime(2027, 5, 2)));
  s.fans.add(Fan(id: 'F0003', name: 'くろさき じん', tenantId: 't4', memberNo: 'NJ-300118', joined: DateTime(2025, 1, 10), visits: 6, spend: 9000, last: DateTime(2026, 11, 28, 19), area: '神奈川県', expires: DateTime(2026, 12, 31)));
  var jn = 8;
  for (final pid in ['p7', 'p8', 'p5']) {
    jn++;
    final sh = s.shows.firstWhere((x) => x.id == pid);
    s.attends.add(Attend(id: 'AJ$jn', fanId: 'F0003', showId: pid, tenantId: 't3', at: sh.doors.add(const Duration(minutes: 5)), nth: jn, how: '入場QR', rating: 5, best: jn == 11 ? 'アンコールの「灯台」' : '', memo: jn == 11 ? '最前で浴びた。ミナトのベースが過去最高。' : ''));
    addPointsAt(s, 'F0003', sh.doors, 100, '参戦（${sh.title}）');
  }
  addPointsAt(s, 'F0003', DateTime(2026, 9, 1), 900, '会員記録の移行ボーナス');
  s.tickets.add(Ticket(id: 'T3', fanId: 'F0003', showId: 's5', seat: '整理番号 A-002', boughtAt: DateTime(2026, 11, 10, 10), code: 'PG-5019938'));
  s.tickets.add(Ticket(id: 'T4', fanId: 'F0003', showId: 's6', seat: '整理番号 A-031', boughtAt: DateTime(2026, 12, 1, 22), code: 'PG-6620417'));
  s.coupons.add(Coupon(id: 'C2', fanId: 'F0003', tenantId: 't3', title: 'プラチナ到達記念 グッズ20%OFF', percent: 20, expires: DateTime(2027, 2, 28), reason: 'ランクアップ特典'));


  // セットリスト（終演後にアプリで公開。架空の曲名）
  const setlists = {
    'p1': ['ひかりの粒', 'スニーカー・サマー', '九つの星座', 'ないしょのミルクティー', '最終列車でまたね'],
    'p2': ['九つの星座', '晴れのち、きみ', 'スニーカー・サマー', 'ありがとうの代わりに'],
    'p3': ['SUN RAYS', '晴れのち、きみ', 'ひかりの粒', '真夏のプリズム', 'アンコール：九つの星座'],
    'p4': ['秋桜メモリーズ', 'ないしょのミルクティー', '最終列車でまたね', 'アンコール：ひかりの粒'],
    'p5': ['港の灯', '錆びた錨', 'ブルーアワー', '夜明けの埠頭', 'アンコール：灯台'],
    'p7': ['潮騒', 'ブルーアワー', '錆びた錨'],
    'p8': ['夜明けの埠頭', '港の灯', '北緯35度', 'アンコール：灯台'],
    's1': ['ひかりの粒', '冬のプラネタリウム', '九つの星座', 'スノードーム', '晴れのち、きみ', 'アンコール：ありがとうの代わりに'],
    's5': ['LIGHTHOUSE', '港の灯', '北緯35度', 'ブルーアワー', 'アンコール：灯台'],
  };
  setlists.forEach((id, songs) => showById(s, id).setlist.addAll(songs));

  // チケットの抽選申込（プレイガイドで申し込んだものを記録）
  s.entries.add(Entry(
      id: 'E1',
      fanId: 'F0001',
      showId: 's2',
      seats: 2,
      resultAt: DateTime(2026, 12, 15, 12),
      payBy: DateTime(2026, 12, 18, 23, 59),
      guide: 'ステージぴあっと（架空）'));

  // タイムライン（架空のメンバーの投稿）
  void post(String id, String tid, String author, String body, DateTime at, int likes, int art) =>
      s.posts.add(Post(id: id, tenantId: tid, author: author, body: body, at: at, likes: likes, art: art));
  post('S1', 't1', 'ひより', '冬ワンマンまであと少し！今日は通しリハでした。新しい衣装、ちょっとだけ見せちゃいます。', DateTime(2026, 12, 12, 8, 40), 1284, 1);
  post('S2', 't3', 'カイト', 'LIGHTHOUSE ツアー、東京は ねじまき。あの近さで鳴らすのが一番好きかもしれない。', DateTime(2026, 12, 11, 23, 5), 412, 2);
  post('S3', 't1', 'つむぎ', 'ペンライトの色、つむぎは黄色だよ〜！当日は会場をひまわり畑にしてください。', DateTime(2026, 12, 11, 20, 12), 986, 0);
  post('S4', 't2', '豆田 一平', '「月とそらまめ」稽古場より。今回の月は、ちょっと欠けています。理由は劇場で。', DateTime(2026, 12, 11, 18, 30), 233, 3);
  post('S5', 't4', 'ねじまき店長', '年忘れ対バンナイト、出演4組が決定。ドリンクチケットの取り置き予約もできます。', DateTime(2026, 12, 10, 21, 0), 97, 0);
  post('S6', 't1', 'そら', 'ファンのみんなからのレター、全部読んでます。返事のかわりにハートを送るね。', DateTime(2026, 12, 10, 12, 0), 1530, 0);
  post('S7', 't3', 'ミナト', 'ツアーTの色、迷った末にこれ。夜の港の色。', DateTime(2026, 12, 9, 19, 45), 288, 4);

  // 応援レター（管理Webの受信箱用。本人の過去のレターにはハートが届いている）
  s.letters.add(Letter(id: 'L1', fanId: s.me, fanName: s.myName, tenantId: 't1', to: 'ひより', body: '秋の定期公演、最後の曲で泣きました。冬のワンマンも絶対行きます！', paper: 0, at: DateTime(2026, 10, 26, 22), heartAt: DateTime(2026, 10, 28, 12)));
  final others2 = s.fans.where((f) => f.tenantId == 't1' && f.id != s.me).take(5).toList();
  const bodies = ['いつも元気をもらっています。受験がんばれたのはひよりちゃんのおかげ！', 'はじめてライブに行きました。そらちゃんのダンスに一目ぼれです。', '遠征組です。冬ワンマンのために新幹線取りました！', 'つむぎちゃんの黄色、会場いっぱいにします！', '定期公演のMCがいつも楽しみです。'];
  const tos = ['ひより', 'そら', 'ルミナス☆ナイン', 'つむぎ', 'あかり'];
  for (var i = 0; i < others2.length; i++) {
    s.letters.add(Letter(id: 'L${i + 2}', fanId: others2[i].id, fanName: others2[i].name, tenantId: 't1', to: tos[i], body: bodies[i], paper: i % 4, at: DateTime(2026, 12, 11 - i, 21 - i)));
  }

  // 推しポイントの履歴（これまでの参戦・推しチェックなど）
  addPointsAt(s, 'F0001', DateTime(2026, 4, 18, 16, 30), 100, '参戦（春の定期公演）');
  addPointsAt(s, 'F0001', DateTime(2026, 6, 7, 14, 40), 100, '参戦（初夏のフリーライブ）');
  addPointsAt(s, 'F0001', DateTime(2026, 8, 22, 17, 20), 100, '参戦（夏ツアー「SUN RAYS」東京）');
  addPointsAt(s, 'F0001', DateTime(2026, 9, 12, 18, 25), 100, '参戦（ワンマン「港の灯」）');
  addPointsAt(s, 'F0001', DateTime(2026, 10, 25, 16, 20), 100, '参戦（秋の定期公演）');
  addPointsAt(s, 'F0001', DateTime(2026, 10, 26, 22), 20, '応援レター');
  addPointsAt(s, 'F0001', DateTime(2026, 11, 20, 12), -300, '特典に応募：限定ボイス「おやすみ」');
  for (var d = 6; d >= 1; d--) {
    addPointsAt(s, 'F0001', DateTime(2026, 12, 12 - d, 8), 10, '推しチェック');
  }

  // ポイントで応募できる特典
  s.rewards.addAll([
    Reward(id: 'R1', tenantId: 't1', title: '冬ワンマン 終演後のお見送り会', detail: 'メンバー全員が出口でお見送り。当選50名', cost: 100, instant: false, winners: 50, entries: 2140, deadline: DateTime(2026, 12, 18, 23, 59), icon: 'wave'),
    Reward(id: 'R2', tenantId: 't1', title: 'メンバー直筆サイン入りポスター', detail: 'ひより〜ももの9人のサイン入り。当選9名', cost: 200, instant: false, winners: 9, entries: 860, deadline: DateTime(2026, 12, 25, 23, 59), icon: 'sign'),
    Reward(id: 'R3', tenantId: 't1', title: '限定スマホ壁紙（冬衣装）', detail: 'すぐにダウンロードできます', cost: 50, instant: true, winners: 0, entries: 1532, deadline: DateTime(2027, 1, 31), icon: 'wall'),
    Reward(id: 'R4', tenantId: 't3', title: 'リハーサル見学ご招待', detail: 'ツアー東京公演のリハーサルを見学。当選5組10名', cost: 150, instant: false, winners: 5, entries: 318, deadline: DateTime(2026, 12, 24, 23, 59), icon: 'stage'),
    Reward(id: 'R5', tenantId: 't3', title: 'ツアーセットリスト（手書き）', detail: '終演後にステージで使ったもの。当選3名', cost: 100, instant: false, winners: 3, entries: 204, deadline: DateTime(2026, 12, 27, 23, 59), icon: 'sign'),
    Reward(id: 'R6', tenantId: 't2', title: '稽古場見学ご招待', detail: '本番前の稽古場へ。当選4名', cost: 120, instant: false, winners: 4, entries: 77, deadline: DateTime(2026, 12, 16, 23, 59), icon: 'stage'),
    Reward(id: 'R7', tenantId: 't4', title: 'ドリンク1杯無料', detail: 'すぐに使えるクーポンとして受け取れます', cost: 80, instant: true, winners: 0, entries: 41, deadline: DateTime(2027, 1, 31), icon: 'drink'),
  ]);
  log(s, 'システム', '模擬データを用意しました（架空の団体・ファン）');
  return s;
}
