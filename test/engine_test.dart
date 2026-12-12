import 'package:flutter_test/flutter_test.dart';
import 'package:stagepass/engine.dart';
import 'package:stagepass/models.dart';

// 業務ロジックのうち、自動で確かめられるもの
void main() {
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
    expect(s.fans.where((f) => f.id == AppState.me).length, 2);
    expect(s.tickets.where((t) => t.fanId == AppState.me).length, 2);
    expect(fanOf(s, AppState.me, 't1')!.visits, 4);
  });

  test('事前注文：在庫と受取枠が減り、満員の枠は選べない', () {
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
    recordAttend(s, AppState.me, sh, '会場チェックイン');
    expect(fanOf(s, AppState.me, 't1')!.visits, 5);
    expect(checkinBlock(s, sh), isNotNull); // 二重チェックインはできない
  });

  test('ランクが上がると特典クーポンが届く', () {
    final s = seedState();
    final f = fanOf(s, AppState.me, 't1')!..visits = 5;
    final n = s.coupons.length;
    final ns = recordAttend(s, AppState.me, showById(s, 's1'), '入場QR');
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
    expect(s.orders.where((o) => o.fanId == AppState.me).first.status, '受取可能');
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

extension on AppState {
  void setFollowsForTest(List<String> ids) => follows = ids;
}
