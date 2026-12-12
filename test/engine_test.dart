import 'package:flutter_test/flutter_test.dart';
import 'package:stagepass/engine.dart';
import 'package:stagepass/models.dart';

// 業務ロジックのうち、自動で確かめられるもの
void main() {
  more();
  requests();
  test('参戦回数でランクが決まる', () {
    expect(rankOf(0), 'ブロンズ');
    expect(rankOf(3), 'シルバー');
    expect(rankOf(6), 'ゴールド');
    expect(rankOf(12), 'プラチナ');
    expect(toNextRank(4), 2);
    expect(toNextRank(10), 0);
  });

  test('模擬データ：本人は2団体の会員で、チケットを2枚持つ', () {
    final s = seedState();
    expect(s.fans.where((f) => f.id == 'F0001').length, 2);
    expect(s.tickets.where((t) => t.fanId == 'F0001').length, 2);
    expect(fanOf(s, 'F0001', 't1')!.visits, 4);
  });

  test('取り置き予約：在庫と受取枠が減り、満員の枠は選べない', () {
    final s = seedState();
    final sl = slotsOf(s, 's1').first;
    final before = sl.taken;
    final stock = productById(s, 'g11').stock;
    final o = placeOrder(s, 's1', sl.id, {'g11': 1, 'g14': 2}, 'C1');
    expect(o.total, (4000 + 2000) * 90 ~/ 100);
    expect(sl.taken, before + 1);
    expect(productById(s, 'g11').stock, stock - 1);
    expect(s.coupons.firstWhere((c) => c.id == 'C1').used, isTrue);
    sl.taken = sl.cap;
    expect(() => placeOrder(s, 's1', sl.id, {'g12': 1}, null), throwsA(isA<String>()));
    cancelOrder(s, o.id);
    expect(productById(s, 'g11').stock, stock);
    expect(s.coupons.firstWhere((c) => c.id == 'C1').used, isFalse);
  });

  test('上限を超える数は注文できない', () {
    final s = seedState();
    final sl = slotsOf(s, 's1').first;
    expect(() => placeOrder(s, 's1', sl.id, {'g13': 3}, null), throwsA(isA<String>()));
  });

  test('会場チェックインは、チケット・時間・位置がそろったときだけ', () {
    final s = seedState();
    final sh = showById(s, 's1');
    s.setFollowsForTest(['t1', 't3']);
    expect(checkinBlock(s, sh), isNotNull); // 時間外
    s.now = sh.doors;
    expect(checkinBlock(s, sh), isNotNull); // 会場の外
    s.atVenue = sh.venueId;
    expect(checkinBlock(s, sh), isNull);
    recordAttend(s, 'F0001', sh, '会場チェックイン');
    expect(fanOf(s, 'F0001', 't1')!.visits, 5);
    expect(checkinBlock(s, sh), isNotNull); // 二重チェックインはできない
  });

  test('ランクが上がると特典クーポンが届く', () {
    final s = seedState();
    final f = fanOf(s, 'F0001', 't1')!..visits = 5;
    final n = s.coupons.length;
    final ns = recordAttend(s, 'F0001', showById(s, 's1'), '入場QR');
    expect(f.visits, 6);
    expect(s.coupons.length, n + 1);
    expect(ns.any((x) => x.kind == 'coupon'), isTrue);
  });

  test('前日リマインド・当日案内・物販準備は1回だけ自動で届く', () {
    final s = seedState();
    s.follows = ['t1', 't3'];
    final sh = showById(s, 's1');
    placeOrder(s, 's1', slotsOf(s, 's1').last.id, {'g12': 1}, null);
    s.now = dayOf(sh.start).subtract(const Duration(hours: 3));
    final a = automations(s);
    expect(a.where((x) => x.kind == 'remind').length, 1);
    expect(automations(s), isEmpty);
    s.now = sh.start.subtract(const Duration(hours: 3));
    final b = automations(s);
    expect(b.any((x) => x.kind == 'goods'), isTrue);
    expect(s.orders.where((o) => o.fanId == 'F0001').first.status, '受取可能');
  });

  test('配信の対象人数と、本人への到着', () {
    final s = seedState();
    s.follows = ['t1'];
    final all = segmentReach(s, 't1', 'all');
    expect(all, fansOf(s, 't1').length);
    final ns = sendCampaign(s, 't1', 'all', 'テスト', '本文', 10, 'テスト');
    expect(ns.length, 1);
    expect(myCoupons(s, tenantId: 't1').length, 2);
  });
}

void more() {
  test('チケットはアプリで売らず、受付番号で登録する', () {
    final s = seedState();
    expect(() => registerTicket(s, 's2', 'ab'), throwsA(isA<String>()));
    final t = registerTicket(s, 's2', 'pg-1234567');
    expect(t.code, 'PG-1234567');
    expect(myTicket(s, 's2'), isNotNull);
    expect(() => registerTicket(s, 's3', 'PG-1234567'), throwsA(isA<String>()));
  });

  test('取り置きの支払いは会場：受け渡しで購入額とポイントが増える', () {
    final s = seedState();
    final f = fanOf(s, 'F0001', 't1')!;
    final spend = f.spend;
    final pts = myPoints(s);
    final o = placeOrder(s, 's1', slotsOf(s, 's1').last.id, {'g12': 1}, null);
    expect(f.spend, spend);
    o.status = '受取可能';
    pickup(s, o.id, 'テスト');
    expect(f.spend, spend + 2500);
    expect(myPoints(s), pts + 30);
  });

  test('推しチェックは1日1回、いいねのポイントは1日3回まで', () {
    final s = seedState();
    final p0 = myPoints(s);
    expect(dailyCheck(s), isTrue);
    expect(dailyCheck(s), isFalse);
    for (final p in s.posts.take(5)) {
      likePost(s, p.id);
    }
    expect(myPoints(s), p0 + 10 + 6);
    expect(checkStreak(s), 7);
  });

  test('レターにハートが返ると本人に通知が届く', () {
    final s = seedState();
    final l = sendLetter(s, 't1', 'ひより', 'いつも応援しています！', 1);
    final ns = heartLetter(s, l.id, 'テスト');
    expect(ns.single.kind, 'letter');
    expect(() => sendLetter(s, 't1', 'ひより', 'abc', 0), throwsA(isA<String>()));
  });

  test('特典：ポイントが足りないと応募できず、すぐもらえる特典はその場で受け取り', () {
    final s = seedState();
    expect(() => enterReward(s, 'R2', 5), throwsA(isA<String>()));
    enterReward(s, 'R3', 1);
    expect(iWon(s, s.rewards.firstWhere((r) => r.id == 'R3')), isTrue);
    enterReward(s, 'R1', 1);
    final ns = drawReward(s, 'R1', 'テスト');
    expect(ns.length, 1);
  });

  test('ユーザーを切り替えると、見える状態が変わる', () {
    final s = seedState();
    s.me = 'F0003';
    expect(s.loggedIn, isTrue);
    expect(s.follows, ['t3', 't4']);
    expect(fanOf(s, s.me, 't3')!.visits, 11);
    expect(myPoints(s), greaterThan(1000));
    s.me = 'F0002';
    expect(s.agreed, isFalse);
    expect(myAttends(s), isEmpty);
  });
}

void requests() {
  test('抽選申込：当落発表で当選し、入金済みにするとチケットが届く', () {
    final s = seedState();
    s.follows = ['t1', 't3'];
    final e = s.entries.firstWhere((x) => x.id == 'E1');
    s.now = e.resultAt;
    final ns = automations(s);
    expect(e.status, '当選');
    expect(ns.any((n) => n.kind == 'entry'), isTrue);
    final t = markPaid(s, 'E1');
    expect(t.seats, 2);
    expect(myTicket(s, 's2'), isNotNull);
  });

  test('入金期限を過ぎると当選は取り消し', () {
    final s = seedState();
    final e = s.entries.firstWhere((x) => x.id == 'E1');
    s.now = e.payBy.add(const Duration(minutes: 1));
    automations(s);
    expect(e.status, '期限切れ');
  });

  test('同行者への分配：2枚のチケットだけ、入場前なら戻せる', () {
    final s = seedState();
    shareTicket(s, 'T1', 'さとう ゆい');
    expect(myTicket(s, 's1')!.companionState, '送付済');
    expect(() => shareTicket(s, 'T2', 'だれか'), throwsA(isA<String>()));
    unshareTicket(s, 'T1');
    expect(myTicket(s, 's1')!.companion, isNull);
  });

  test('会員期限が近づくと知らせ、更新すると1年延びる', () {
    final s = seedState();
    s.follows = ['t1', 't3'];
    final f = fanOf(s, 'F0001', 't3')!;
    final ns = automations(s);
    expect(ns.any((n) => n.kind == 'member'), isTrue);
    renewMember(s, 't3');
    expect(f.expires, DateTime(2028, 1, 5));
  });

  test('追い買い：受け取り時間の前なら取り置きに追加できる', () {
    final s = seedState();
    final o = placeOrder(s, 's1', slotsOf(s, 's1').last.id, {'g11': 1}, null);
    final n = addToOrder(s, o.id, {'g12': 1});
    expect(n.total, 4000 + 2500);
    expect(() => addToOrder(s, o.id, {'g11': 3}), throwsA(isA<String>()));
    s.now = slotById(s, o.slotId).start;
    expect(() => addToOrder(s, o.id, {'g14': 1}), throwsA(isA<String>()));
  });

  test('セットリストは終演後に公開、出費はチケットと受け取ったグッズを集計', () {
    final s = seedState();
    final sh = showById(s, 's1');
    expect(setlistOpen(s, sh), isFalse);
    s.now = sh.end.add(const Duration(minutes: 1));
    expect(setlistOpen(s, sh), isTrue);
    final sp = spendOf(s, 2026, 11);
    expect(sp.tickets, 6800 * 2 + 5200);
  });
}

extension on AppState {
  void setFollowsForTest(List<String> ids) => follows = ids;
}
