import 'package:flutter/foundation.dart';

import 'engine.dart' as e;
import 'models.dart';
import 'repository.dart';

/// 画面からの操作と状態の管理。業務ロジックは engine.dart に置く
class AppController extends ChangeNotifier {
  AppController(this.repo);
  final StateRepository repo;
  late AppState s;

  /// 画面下に出す短いメッセージ
  final toast = ValueNotifier<String?>(null);

  /// 端末のプッシュ通知（モック：アプリ内のバナーで表示）
  final push = ValueNotifier<Notice?>(null);

  // ファンアプリの表示中タブ（通知のタップで切り替える）
  int fanTab = 0;

  // 管理Webのログイン状態（端末には保存しない）
  Account? admin;
  String adminTenant = 't1';

  Future<void> init() async {
    s = (await repo.load()) ?? e.seedState();
    e.automations(s);
    await repo.save(s);
  }

  void say(String m) => toast.value = m;

  void _commit([List<Notice> ns = const []]) {
    repo.save(s);
    notifyListeners();
    if (ns.isNotEmpty && s.notif && s.loggedIn) {
      push.value = null;
      push.value = ns.last;
    }
  }

  // ------------------------------------------------------------ ファンアプリ
  void agree() {
    s.agreed = true;
    e.log(s, s.myName, '利用規約・プライバシーポリシーに同意');
    _commit();
  }

  void setNotif(bool v) {
    s.notif = v;
    e.log(s, s.myName, v ? '通知を許可' : '通知をオフ');
    _commit();
  }

  /// 会員番号（または F0001）とパスワード 0000 でログイン
  String? login(String id, String pw) {
    final v = id.trim().toUpperCase();
    final ok = v == s.me || s.fans.any((f) => f.id == s.me && f.memberNo == v);
    if (!ok) return '会員番号が見つかりません（モックは ${s.me}）';
    if (pw != '0000') return 'パスワードが違います（モックは 0000）';
    s.loggedIn = true;
    e.log(s, s.myName, 'ファンアプリにログイン');
    _commit();
    return null;
  }

  void logout() {
    s.loggedIn = false;
    fanTab = 0;
    _commit();
  }

  void saveFollows(List<String> ids) {
    e.setFollows(s, ids);
    e.log(s, s.myName, '推しを設定：${ids.map((i) => e.tenantById(s, i).name).join('・')}');
    _commit();
  }

  /// モックのユーザー切替（ファン）
  void switchUser(String id) {
    s.me = id;
    fanTab = 0;
    e.automations(s);
    _commit();
    say('${s.myName}さんに切り替えました');
  }

  /// モックのユーザー切替（管理Web）。ログイン画面を省いて切り替える
  void switchAdmin(String email) {
    adminLogin(email, 'demo1234');
    say('${admin?.name}に切り替えました');
  }

  void openTab(int i) {
    fanTab = i;
    notifyListeners();
  }

  /// プレイガイドで買ったチケットを受付番号で登録（失敗したときは理由の文字列を投げる）
  Ticket registerTicket(String showId, String code) {
    final t = e.registerTicket(s, showId, code);
    final sh = e.showById(s, showId);
    final n = e.notify(s, sh.tenantId, 'チケットを登録しました', '「${sh.title}」${e.fmtDateTime(sh.start)}開演。当日はアプリの電子チケットで入場できます。', kind: 'info');
    _commit([n]);
    return t;
  }

  /// 失敗したときは理由の文字列を投げる
  Order placeOrder(String showId, String slotId, Map<String, int> qty, String? couponId) {
    final o = e.placeOrder(s, showId, slotId, qty, couponId);
    final sl = e.slotById(s, slotId);
    final sh = e.showById(s, showId);
    final n = e.notify(s, sh.tenantId, '取り置き予約を受け付けました', '${e.fmtDate(sl.start)} ${e.fmtTime(sl.start)}〜${e.fmtTime(sl.end)} に受け取れます。お支払いは会場で。準備ができたらお知らせします。',
        kind: 'goods');
    _commit([n]);
    return o;
  }

  void cancelOrder(String id) {
    e.cancelOrder(s, id);
    _commit();
    say('取り置き予約を取り消しました');
  }

  void checkin(String showId) {
    final sh = e.showById(s, showId);
    final why = e.checkinBlock(s, sh);
    if (why != null) {
      say(why);
      return;
    }
    final ns = e.recordAttend(s, s.me, sh, '会場チェックイン');
    _commit(ns);
  }

  bool dailyCheck() {
    final ok = e.dailyCheck(s);
    _commit();
    return ok;
  }

  void like(String postId) {
    e.likePost(s, postId);
    _commit();
  }

  /// 失敗したときは理由の文字列を投げる
  void sendLetter(String tenantId, String to, String body, int paper) {
    e.sendLetter(s, tenantId, to, body, paper);
    _commit();
  }

  void saveMemo(String attendId, int rating, String best, String memo) {
    e.saveMemo(s, attendId, rating, best, memo);
    _commit();
  }

  /// 失敗したときは理由の文字列を投げる
  void enterReward(String rewardId, int n) {
    e.enterReward(s, rewardId, n);
    _commit();
  }

  void cheer(int n) {
    s.cheers += n;
    notifyListeners();
  }

  void saveCheers() => repo.save(s);

  // ---- 利用者の要望から追加
  void addEntry(String showId, int seats) {
    final en = e.addEntry(s, showId, seats);
    _commit();
    say('抽選申込を記録しました。当落発表（${e.fmtDateTime(en.resultAt)}）をお知らせします');
  }

  void markPaid(String entryId) {
    final t = e.markPaid(s, entryId);
    final sh = e.showById(s, t.showId);
    final n = e.notify(s, sh.tenantId, '電子チケットが届きました', '「${sh.title}」${t.seats}枚。同行者への分配もアプリからできます。', kind: 'remind');
    _commit([n]);
  }

  void removeEntry(String entryId) {
    s.entries.removeWhere((x) => x.id == entryId);
    _commit();
  }

  void shareTicket(String ticketId, String name) {
    e.shareTicket(s, ticketId, name);
    _commit();
    say('$nameさんにチケットを送りました');
  }

  void unshareTicket(String ticketId) {
    e.unshareTicket(s, ticketId);
    _commit();
    say('分配を取り消しました');
  }

  void renewMember(String tenantId) {
    e.renewMember(s, tenantId);
    _commit();
    say('更新しました（モック）。本番は公式ファンクラブサイトで手続きします');
  }

  Order addToOrder(String orderId, Map<String, int> qty) {
    final o = e.addToOrder(s, orderId, qty);
    _commit();
    return o;
  }

  void saveTrip(String showId, String go, String stay, String back) {
    final t = e.tripOf(s, showId);
    t.go = go.trim();
    t.stay = stay.trim();
    t.back = back.trim();
    _commit();
    say('遠征メモを保存しました');
  }

  void setBudget(int v) {
    s.budget = v;
    _commit();
  }

  void readNotice(String id) {
    for (final n in s.notices) {
      if (n.id == id) n.read = true;
    }
    _commit();
  }

  void readAll() {
    for (final n in s.notices) {
      n.read = true;
    }
    _commit();
  }

  // ------------------------------------------------------------ 管理Web
  String? adminLogin(String email, String pw) {
    final m = email.trim().toLowerCase();
    Account? a;
    for (final x in s.accounts) {
      if (x.email == m) a = x;
    }
    if (a == null) return 'アカウントが見つかりません';
    if (pw != 'demo1234') return 'パスワードが違います（モックは demo1234）';
    admin = a;
    adminTenant = a.tenantId ?? adminTenant;
    e.log(s, a.name, '管理Webにログイン');
    _commit();
    return null;
  }

  void adminLogout() {
    admin = null;
    notifyListeners();
  }

  void selectTenant(String id) {
    adminTenant = id;
    notifyListeners();
  }

  String get who => admin?.name ?? '管理Web';

  /// 入場QRの読み取り（ファンアプリに表示中のチケット）
  String scanMyTicket(String showId) {
    final sh = e.showById(s, showId);
    final t = e.myTicket(s, showId);
    if (t == null) return 'ファンアプリの本人はこの公演のチケットを持っていません';
    if (t.used) return 'このチケットは入場済みです';
    if (!e.entryOpen(s, sh)) return '入場受付の時間外です（開演3時間前から）';
    final f = e.fanOf(s, s.me, sh.tenantId);
    final ns = e.recordAttend(s, s.me, sh, '入場QR');
    e.log(s, who, '入場QR読み取り ${s.myName}');
    _commit(ns);
    return '${s.myName}さん 入場OK（通算${f?.visits ?? 1}回目・${e.rankOf(f?.visits ?? 1)}）';
  }

  String scanOther(String showId) {
    final r = e.otherEntry(s, e.showById(s, showId));
    _commit();
    return '入場OK：$r';
  }

  void markReady(String showId) {
    final ns = e.markReady(s, showId);
    e.log(s, who, 'グッズ準備完了 ${e.showById(s, showId).title}');
    _commit(ns);
    say('受取可能にしました。注文者に通知しました');
  }

  String pickup(String orderId) {
    try {
      e.pickup(s, orderId, who);
    } catch (x) {
      return x.toString();
    }
    final o = s.orders.firstWhere((x) => x.id == orderId);
    final ns = <Notice>[];
    if (o.fanId == s.me) {
      ns.add(e.notify(s, e.showById(s, o.showId).tenantId, 'グッズをお受け取りいただきました', '取り置き ${o.id}（${o.items}点・${e.yen(o.total)}）の受け取りが完了しました。推しポイント+30', kind: 'goods'));
    }
    _commit(ns);
    return '受け渡し・会計完了（${o.items}点 ${e.yen(o.total)}）';
  }

  int sendCampaign(String tenantId, String seg, String title, String body, int couponPercent) {
    final ns = e.sendCampaign(s, tenantId, seg, title, body, couponPercent, who);
    _commit(ns);
    return s.campaigns.last.reach;
  }

  void heartLetter(String id) {
    final ns = e.heartLetter(s, id, who);
    _commit(ns);
    say('ハートを送りました');
  }

  void addPost(String tenantId, String author, String body, int art) {
    final ns = e.addPost(s, tenantId, author, body, art, who);
    _commit(ns);
    say('タイムラインに投稿しました');
  }

  void drawReward(String id) {
    final ns = e.drawReward(s, id, who);
    _commit(ns);
    say('抽選しました。応募者に結果を通知しました');
  }

  void saveProduct(Product p, int price, int stock) {
    p.price = price;
    p.stock = stock;
    e.log(s, who, 'グッズ更新 ${p.name} ${e.yen(price)} 在庫$stock');
    _commit();
  }

  // ------------------------------------------------------------ 操作パネル（モックのみ）
  void advance(Duration d) {
    s.now = s.now.add(d);
    final ns = e.automations(s);
    _commit(ns);
  }

  /// 公演当日の物販受付開始（開演3時間前）まで進める
  void jumpTo(String showId) {
    final sh = e.showById(s, showId);
    final t = sh.start.subtract(const Duration(hours: 3));
    if (t.isAfter(s.now)) s.now = t;
    final ns = e.automations(s);
    _commit(ns);
  }

  /// 公演の前日21時まで進める（前日リマインドが届く）
  void jumpEve(String showId) {
    final sh = e.showById(s, showId);
    final t = e.dayOf(sh.start).subtract(const Duration(hours: 3));
    if (t.isAfter(s.now)) s.now = t;
    final ns = e.automations(s);
    _commit(ns);
  }

  /// 次の当落発表の時刻まで進める
  void jumpResult() {
    final l = e.myApplies(s).where((x) => x.status == '抽選中').toList();
    if (l.isEmpty) {
      say('抽選中の申込はありません（予定タブで記録できます）');
      return;
    }
    if (l.first.resultAt.isAfter(s.now)) s.now = l.first.resultAt;
    _commit(e.automations(s));
  }

  /// 開演時刻まで進める（応援モードを試せる）
  void jumpStart(String showId) {
    final sh = e.showById(s, showId);
    if (sh.start.isAfter(s.now)) s.now = sh.start;
    final ns = e.automations(s);
    _commit(ns);
  }

  void arrive(String venueId) {
    s.atVenue = venueId;
    final ns = <Notice>[];
    for (final sh in e.upcoming(s, s.follows)) {
      if (sh.venueId == venueId && e.checkinBlock(s, sh) == null) {
        final k = 'arrive:${s.me}:${sh.id}';
        if (!s.sent.contains(k)) {
          s.sent.add(k);
          ns.add(e.notify(s, sh.tenantId, '会場に到着しました', 'アプリを開いてチェックインすると「${sh.title}」の参戦カードがもらえます。', kind: 'attend'));
        }
      }
    }
    _commit(ns);
    say('${e.venueById(s, venueId).name}に到着（位置情報）');
  }

  void leave() {
    s.atVenue = null;
    _commit();
  }

  void rush(String showId) {
    final n = e.simulateRush(s, showId);
    e.log(s, '操作パネル', 'ほかのファンの取り置き予約 $n件');
    _commit();
    say('ほかのファンの取り置き予約が$n件入りました');
  }

  void firstLaunch() {
    s.agreed = false;
    s.notif = false;
    s.loggedIn = false;
    fanTab = 0;
    _commit();
  }

  Future<void> resetAll() async {
    await repo.clear();
    s = e.seedState();
    e.automations(s);
    admin = null;
    fanTab = 0;
    await repo.save(s);
    notifyListeners();
    say('初期状態に戻しました');
  }
}
