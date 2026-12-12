// STAGEPASS のデータ定義（モック・本番共通）。
// モックでは架空の模擬データだけを扱う。実在の団体名・個人情報は使わない。

DateTime _d(dynamic v) => DateTime.parse(v as String);
DateTime? _dn(dynamic v) => v == null ? null : DateTime.parse(v as String);
List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
    ((v as List?) ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

/// 参加団体（テナント）。1つのアプリを複数の事務所・劇団・ライブハウスで共有する
class Tenant {
  Tenant({
    required this.id,
    required this.name,
    required this.kind,
    required this.color,
    required this.catchCopy,
    required this.plan,
    this.fanPrefix = 'F',
    this.members = const [],
  });
  final String id;
  String name;
  final String kind; // アイドル / 劇団 / バンド / ライブハウス
  final int color;
  String catchCopy;
  String plan; // ライト / スタンダード
  final String fanPrefix;
  final List<Member> members; // 投稿者・ペンライトの色

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind,
        'color': color,
        'catchCopy': catchCopy,
        'plan': plan,
        'fanPrefix': fanPrefix,
        'members': members.map((m) => m.toJson()).toList(),
      };
  factory Tenant.fromJson(Map<String, dynamic> j) => Tenant(
      id: j['id'] as String,
      name: j['name'] as String,
      kind: j['kind'] as String,
      color: j['color'] as int,
      catchCopy: j['catchCopy'] as String,
      plan: j['plan'] as String,
      fanPrefix: (j['fanPrefix'] as String?) ?? 'F',
      members: _list(j['members'], Member.fromJson));
}

/// メンバー（架空）
class Member {
  const Member({required this.name, required this.color, this.part = ''});
  final String name;
  final int color;
  final String part; // 担当（ボーカル・座長など）
  Map<String, dynamic> toJson() => {'name': name, 'color': color, 'part': part};
  factory Member.fromJson(Map<String, dynamic> j) => Member(name: j['name'] as String, color: j['color'] as int, part: (j['part'] as String?) ?? '');
}

class Venue {
  Venue({required this.id, required this.name, required this.area});
  final String id;
  final String name;
  final String area;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'area': area};
  factory Venue.fromJson(Map<String, dynamic> j) => Venue(id: j['id'] as String, name: j['name'] as String, area: j['area'] as String);
}

/// 公演
class Show {
  Show({
    required this.id,
    required this.tenantId,
    required this.title,
    required this.venueId,
    required this.start,
    required this.price,
    required this.capacity,
    required this.sold,
    List<String>? setlist,
  }) : setlist = setlist ?? [];
  final String id;
  final String tenantId;
  String title;
  final List<String> setlist; // セットリスト（終演後に公開）
  final String venueId;
  DateTime start; // 開演
  int price;
  int capacity;
  int sold;

  DateTime get doors => start.subtract(const Duration(hours: 1)); // 開場
  DateTime get end => start.add(const Duration(hours: 2, minutes: 30));

  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'title': title,
        'venueId': venueId,
        'start': start.toIso8601String(),
        'price': price,
        'capacity': capacity,
        'sold': sold,
        'setlist': setlist
      };
  factory Show.fromJson(Map<String, dynamic> j) => Show(
      id: j['id'] as String,
      tenantId: j['tenantId'] as String,
      title: j['title'] as String,
      venueId: j['venueId'] as String,
      start: _d(j['start']),
      price: j['price'] as int,
      capacity: j['capacity'] as int,
      sold: j['sold'] as int,
      setlist: ((j['setlist'] as List?) ?? const []).map((e) => e as String).toList());
}

/// グッズ
class Product {
  Product({required this.id, required this.tenantId, required this.name, required this.price, required this.stock, required this.icon, this.limit = 3});
  final String id;
  final String tenantId;
  String name;
  int price;
  int stock;
  final String icon; // shirt / towel / light / photo / bag / book / badge / cd
  int limit; // 1人あたりの上限

  Map<String, dynamic> toJson() => {'id': id, 'tenantId': tenantId, 'name': name, 'price': price, 'stock': stock, 'icon': icon, 'limit': limit};
  factory Product.fromJson(Map<String, dynamic> j) => Product(
      id: j['id'] as String,
      tenantId: j['tenantId'] as String,
      name: j['name'] as String,
      price: j['price'] as int,
      stock: j['stock'] as int,
      icon: j['icon'] as String,
      limit: (j['limit'] as int?) ?? 3);
}

/// グッズの受取時間枠（混雑を分散するため、時間ごとに定員を持つ）
class Slot {
  Slot({required this.id, required this.showId, required this.start, required this.cap, required this.taken});
  final String id;
  final String showId;
  final DateTime start;
  int cap;
  int taken;
  DateTime get end => start.add(const Duration(minutes: 30));
  int get left => cap - taken < 0 ? 0 : cap - taken;

  Map<String, dynamic> toJson() => {'id': id, 'showId': showId, 'start': start.toIso8601String(), 'cap': cap, 'taken': taken};
  factory Slot.fromJson(Map<String, dynamic> j) =>
      Slot(id: j['id'] as String, showId: j['showId'] as String, start: _d(j['start']), cap: j['cap'] as int, taken: j['taken'] as int);
}

class OrderLine {
  OrderLine({required this.productId, required this.qty, required this.price});
  final String productId;
  final int qty;
  final int price;
  Map<String, dynamic> toJson() => {'productId': productId, 'qty': qty, 'price': price};
  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(productId: j['productId'] as String, qty: j['qty'] as int, price: j['price'] as int);
}

/// グッズの取り置き予約（支払いは会場の受取時）
class Order {
  Order({
    required this.id,
    required this.fanId,
    required this.showId,
    required this.slotId,
    required this.lines,
    required this.total,
    required this.discount,
    required this.status,
    required this.createdAt,
    this.couponId,
    this.pickedAt,
  });
  final String id;
  final String fanId;
  final String showId;
  final String slotId;
  final List<OrderLine> lines;
  final int total; // 割引後
  final int discount;
  String status; // 準備中 / 受取可能 / 受取済 / キャンセル
  final DateTime createdAt;
  final String? couponId;
  DateTime? pickedAt;

  int get items => lines.fold(0, (a, l) => a + l.qty);

  Map<String, dynamic> toJson() => {
        'id': id,
        'fanId': fanId,
        'showId': showId,
        'slotId': slotId,
        'lines': lines.map((l) => l.toJson()).toList(),
        'total': total,
        'discount': discount,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'couponId': couponId,
        'pickedAt': pickedAt?.toIso8601String(),
      };
  factory Order.fromJson(Map<String, dynamic> j) => Order(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      showId: j['showId'] as String,
      slotId: j['slotId'] as String,
      lines: _list(j['lines'], OrderLine.fromJson),
      total: j['total'] as int,
      discount: j['discount'] as int,
      status: j['status'] as String,
      createdAt: _d(j['createdAt']),
      couponId: j['couponId'] as String?,
      pickedAt: _dn(j['pickedAt']));
}

/// 電子チケット（購入は公式プレイガイド。アプリには受付番号で登録する）
class Ticket {
  Ticket({required this.id, required this.fanId, required this.showId, required this.seat, required this.boughtAt, this.used = false, this.code = '', this.seats = 1, this.companion, this.companionState = ''});
  final String id;
  final String fanId;
  final String showId;
  final String seat;
  final DateTime boughtAt; // アプリに登録した日時
  bool used;
  final String code; // プレイガイドの受付番号
  final int seats; // 枚数
  String? companion; // 分配した同行者
  String companionState; // '' / 送付済 / 受取済
  Map<String, dynamic> toJson() => {
        'id': id,
        'fanId': fanId,
        'showId': showId,
        'seat': seat,
        'boughtAt': boughtAt.toIso8601String(),
        'used': used,
        'code': code,
        'seats': seats,
        'companion': companion,
        'companionState': companionState
      };
  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      showId: j['showId'] as String,
      seat: j['seat'] as String,
      boughtAt: _d(j['boughtAt']),
      used: (j['used'] as bool?) ?? false,
      code: (j['code'] as String?) ?? '',
      seats: (j['seats'] as int?) ?? 1,
      companion: j['companion'] as String?,
      companionState: (j['companionState'] as String?) ?? '');
}

/// 参戦記録（デジタル参戦カード）
class Attend {
  Attend({
    required this.id,
    required this.fanId,
    required this.showId,
    required this.tenantId,
    required this.at,
    required this.nth,
    required this.how,
    this.rating = 0,
    this.best = '',
    this.memo = '',
  });
  final String id;
  final String fanId;
  final String showId;
  final String tenantId;
  final DateTime at;
  final int nth; // その団体で通算何回目か
  final String how; // 入場QR / 会場チェックイン
  int rating; // 参戦メモ：満足度 0〜5
  String best; // いちばん良かった曲・場面
  String memo;
  Map<String, dynamic> toJson() => {
        'id': id,
        'fanId': fanId,
        'showId': showId,
        'tenantId': tenantId,
        'at': at.toIso8601String(),
        'nth': nth,
        'how': how,
        'rating': rating,
        'best': best,
        'memo': memo
      };
  factory Attend.fromJson(Map<String, dynamic> j) => Attend(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      showId: j['showId'] as String,
      tenantId: j['tenantId'] as String,
      at: _d(j['at']),
      nth: j['nth'] as int,
      how: j['how'] as String,
      rating: (j['rating'] as int?) ?? 0,
      best: (j['best'] as String?) ?? '',
      memo: (j['memo'] as String?) ?? '');
}

class Coupon {
  Coupon({
    required this.id,
    required this.fanId,
    required this.tenantId,
    required this.title,
    required this.percent,
    required this.expires,
    required this.reason,
    this.used = false,
  });
  final String id;
  final String fanId;
  final String tenantId;
  final String title;
  final int percent; // グッズの割引率
  final DateTime expires;
  final String reason;
  bool used;
  Map<String, dynamic> toJson() => {
        'id': id,
        'fanId': fanId,
        'tenantId': tenantId,
        'title': title,
        'percent': percent,
        'expires': expires.toIso8601String(),
        'reason': reason,
        'used': used
      };
  factory Coupon.fromJson(Map<String, dynamic> j) => Coupon(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      tenantId: j['tenantId'] as String,
      title: j['title'] as String,
      percent: j['percent'] as int,
      expires: _d(j['expires']),
      reason: j['reason'] as String,
      used: (j['used'] as bool?) ?? false);
}

/// アプリのお知らせ（プッシュ通知の履歴）
class Notice {
  Notice({required this.id, required this.fanId, required this.tenantId, required this.title, required this.body, required this.at, this.read = false, this.kind = 'info'});
  final String id;
  final String fanId;
  final String? tenantId;
  final String title;
  final String body;
  final DateTime at;
  bool read;
  final String kind; // info / remind / goods / attend / coupon / campaign
  Map<String, dynamic> toJson() =>
      {'id': id, 'fanId': fanId, 'tenantId': tenantId, 'title': title, 'body': body, 'at': at.toIso8601String(), 'read': read, 'kind': kind};
  factory Notice.fromJson(Map<String, dynamic> j) => Notice(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      tenantId: j['tenantId'] as String?,
      title: j['title'] as String,
      body: j['body'] as String,
      at: _d(j['at']),
      read: (j['read'] as bool?) ?? false,
      kind: (j['kind'] as String?) ?? 'info');
}

/// 管理Webから送ったプッシュ配信
class Campaign {
  Campaign({
    required this.id,
    required this.tenantId,
    required this.title,
    required this.body,
    required this.segment,
    required this.reach,
    required this.opened,
    required this.at,
    this.couponPercent = 0,
    this.visitsAfter = 0,
  });
  final String id;
  final String tenantId;
  final String title;
  final String body;
  final String segment;
  final int reach;
  int opened;
  final DateTime at;
  final int couponPercent;
  int visitsAfter; // 配信後に来場した人数（効果測定）
  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'title': title,
        'body': body,
        'segment': segment,
        'reach': reach,
        'opened': opened,
        'at': at.toIso8601String(),
        'couponPercent': couponPercent,
        'visitsAfter': visitsAfter
      };
  factory Campaign.fromJson(Map<String, dynamic> j) => Campaign(
      id: j['id'] as String,
      tenantId: j['tenantId'] as String,
      title: j['title'] as String,
      body: j['body'] as String,
      segment: j['segment'] as String,
      reach: j['reach'] as int,
      opened: j['opened'] as int,
      at: _d(j['at']),
      couponPercent: (j['couponPercent'] as int?) ?? 0,
      visitsAfter: (j['visitsAfter'] as int?) ?? 0);
}

/// ファン（団体ごとのファンクラブ会員）。デモで操作する本人もここに含まれる
class Fan {
  Fan({
    required this.id,
    required this.name,
    required this.tenantId,
    required this.memberNo,
    required this.joined,
    required this.visits,
    required this.spend,
    this.last,
    this.area = '',
    this.expires,
  });
  final String id; // 本人は F0001
  final String name;
  final String tenantId;
  final String memberNo;
  final DateTime joined;
  int visits; // 参戦回数
  int spend; // グッズ購入額（円）
  DateTime? last;
  final String area;
  DateTime? expires; // ファンクラブの有効期限

  Map<String, dynamic> toJson() => {
        'expires': expires?.toIso8601String(),
        'id': id,
        'name': name,
        'tenantId': tenantId,
        'memberNo': memberNo,
        'joined': joined.toIso8601String(),
        'visits': visits,
        'spend': spend,
        'last': last?.toIso8601String(),
        'area': area
      };
  factory Fan.fromJson(Map<String, dynamic> j) => Fan(
      id: j['id'] as String,
      name: j['name'] as String,
      tenantId: j['tenantId'] as String,
      memberNo: j['memberNo'] as String,
      joined: _d(j['joined']),
      visits: j['visits'] as int,
      spend: j['spend'] as int,
      last: _dn(j['last']),
      area: (j['area'] as String?) ?? '',
      expires: _dn(j['expires']));
}

/// 管理Webのアカウント。tenantId が null は運営（全団体を見られる）
class Account {
  Account({required this.email, required this.name, required this.tenantId, required this.role});
  final String email;
  final String name;
  final String? tenantId;
  final String role; // 運営 / 団体管理者 / 物販スタッフ
  Map<String, dynamic> toJson() => {'email': email, 'name': name, 'tenantId': tenantId, 'role': role};
  factory Account.fromJson(Map<String, dynamic> j) =>
      Account(email: j['email'] as String, name: j['name'] as String, tenantId: j['tenantId'] as String?, role: j['role'] as String);
}

class LogEntry {
  LogEntry({required this.at, required this.who, required this.what});
  final DateTime at;
  final String who;
  final String what;
  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'who': who, 'what': what};
  factory LogEntry.fromJson(Map<String, dynamic> j) => LogEntry(at: _d(j['at']), who: j['who'] as String, what: j['what'] as String);
}

/// 推しのタイムライン投稿（団体・メンバーが投稿）
class Post {
  Post({required this.id, required this.tenantId, required this.author, required this.body, required this.at, required this.likes, List<String>? likedBy, this.art = 0})
      : likedBy = likedBy ?? [];
  final String id;
  final String tenantId;
  final String author;
  final String body;
  final DateTime at;
  int likes;
  final List<String> likedBy; // いいねしたモックユーザー
  final int art; // 画像の代わりに出す図柄の番号（0は文字だけ）
  Map<String, dynamic> toJson() =>
      {'id': id, 'tenantId': tenantId, 'author': author, 'body': body, 'at': at.toIso8601String(), 'likes': likes, 'likedBy': likedBy, 'art': art};
  factory Post.fromJson(Map<String, dynamic> j) => Post(
      id: j['id'] as String,
      tenantId: j['tenantId'] as String,
      author: j['author'] as String,
      body: j['body'] as String,
      at: _d(j['at']),
      likes: j['likes'] as int,
      likedBy: ((j['likedBy'] as List?) ?? const []).map((e) => e as String).toList(),
      art: (j['art'] as int?) ?? 0);
}

/// 応援レター（ファン → メンバー）
class Letter {
  Letter({
    required this.id,
    required this.fanId,
    required this.fanName,
    required this.tenantId,
    required this.to,
    required this.body,
    required this.paper,
    required this.at,
    this.heartAt,
  });
  final String id;
  final String fanId;
  final String fanName;
  final String tenantId;
  final String to; // 宛先のメンバー名（団体全体なら団体名）
  final String body;
  final int paper; // 便せんの色の番号
  final DateTime at;
  DateTime? heartAt; // メンバーが「読んだよ」を返した日時
  Map<String, dynamic> toJson() => {
        'id': id,
        'fanId': fanId,
        'fanName': fanName,
        'tenantId': tenantId,
        'to': to,
        'body': body,
        'paper': paper,
        'at': at.toIso8601String(),
        'heartAt': heartAt?.toIso8601String()
      };
  factory Letter.fromJson(Map<String, dynamic> j) => Letter(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      fanName: j['fanName'] as String,
      tenantId: j['tenantId'] as String,
      to: j['to'] as String,
      body: j['body'] as String,
      paper: j['paper'] as int,
      at: _d(j['at']),
      heartAt: _dn(j['heartAt']));
}

/// 推しポイントの増減
class PointTx {
  PointTx({required this.fanId, required this.at, required this.pts, required this.why});
  final String fanId;
  final DateTime at;
  final int pts;
  final String why;
  Map<String, dynamic> toJson() => {'fanId': fanId, 'at': at.toIso8601String(), 'pts': pts, 'why': why};
  factory PointTx.fromJson(Map<String, dynamic> j) =>
      PointTx(fanId: j['fanId'] as String, at: _d(j['at']), pts: j['pts'] as int, why: j['why'] as String);
}

/// ポイントで応募できる特典
class Reward {
  Reward({
    required this.id,
    required this.tenantId,
    required this.title,
    required this.detail,
    required this.cost,
    required this.instant,
    required this.winners,
    required this.entries,
    required this.deadline,
    Map<String, int>? entriesBy,
    List<String>? wonBy,
    this.drawn = false,
    this.icon = 'gift',
  })  : entriesBy = entriesBy ?? {},
        wonBy = wonBy ?? [];
  final String id;
  final String tenantId;
  final String title;
  final String detail;
  final int cost; // 1口あたりのポイント
  final bool instant; // true：すぐもらえる（壁紙など） false：抽選
  final int winners;
  int entries; // ほかのファンを含めた応募口数
  final DateTime deadline;
  final Map<String, int> entriesBy; // モックユーザーごとの応募口数
  final List<String> wonBy; // 当選（受け取り）したモックユーザー
  bool drawn;
  final String icon;
  Map<String, dynamic> toJson() => {
        'id': id,
        'tenantId': tenantId,
        'title': title,
        'detail': detail,
        'cost': cost,
        'instant': instant,
        'winners': winners,
        'entries': entries,
        'deadline': deadline.toIso8601String(),
        'entriesBy': entriesBy,
        'wonBy': wonBy,
        'drawn': drawn,
        'icon': icon
      };
  factory Reward.fromJson(Map<String, dynamic> j) => Reward(
      id: j['id'] as String,
      tenantId: j['tenantId'] as String,
      title: j['title'] as String,
      detail: j['detail'] as String,
      cost: j['cost'] as int,
      instant: j['instant'] as bool,
      winners: j['winners'] as int,
      entries: j['entries'] as int,
      deadline: _d(j['deadline']),
      entriesBy: ((j['entriesBy'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, v as int)),
      wonBy: ((j['wonBy'] as List?) ?? const []).map((e) => e as String).toList(),
      drawn: (j['drawn'] as bool?) ?? false,
      icon: (j['icon'] as String?) ?? 'gift');
}

/// チケットの抽選申込（申込・入金はプレイガイドで行い、アプリは状況と期限を管理する）
class Entry {
  Entry({
    required this.id,
    required this.fanId,
    required this.showId,
    required this.seats,
    required this.resultAt,
    required this.payBy,
    required this.guide,
    this.status = '抽選中',
  });
  final String id;
  final String fanId;
  final String showId;
  final int seats;
  final DateTime resultAt; // 当落発表
  final DateTime payBy; // 入金期限
  final String guide; // プレイガイド名（架空）
  String status; // 抽選中 / 当選 / 落選 / 入金済
  Map<String, dynamic> toJson() => {
        'id': id,
        'fanId': fanId,
        'showId': showId,
        'seats': seats,
        'resultAt': resultAt.toIso8601String(),
        'payBy': payBy.toIso8601String(),
        'guide': guide,
        'status': status
      };
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      showId: j['showId'] as String,
      seats: j['seats'] as int,
      resultAt: _d(j['resultAt']),
      payBy: _d(j['payBy']),
      guide: j['guide'] as String,
      status: j['status'] as String);
}

/// 遠征メモ（行き・宿・帰り）
class Trip {
  Trip({required this.fanId, required this.showId, this.go = '', this.stay = '', this.back = ''});
  final String fanId;
  final String showId;
  String go;
  String stay;
  String back;
  Map<String, dynamic> toJson() => {'fanId': fanId, 'showId': showId, 'go': go, 'stay': stay, 'back': back};
  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
      fanId: j['fanId'] as String,
      showId: j['showId'] as String,
      go: (j['go'] as String?) ?? '',
      stay: (j['stay'] as String?) ?? '',
      back: (j['back'] as String?) ?? '');
}

/// モックで切り替えられるファンユーザー（端末ごとの状態もここに持つ）
class UserProfile {
  UserProfile({
    required this.id,
    required this.name,
    required this.label,
    List<String>? follows,
    this.agreed = false,
    this.notif = false,
    this.loggedIn = false,
    this.lastCheck,
    this.cheers = 0,
    this.budget = 30000,
  }) : follows = follows ?? [];
  final String id;
  final String name;
  final String label; // 常連ファン など
  List<String> follows;
  bool agreed;
  bool notif;
  bool loggedIn;
  String? lastCheck;
  int cheers;
  int budget; // 推し活の月の予算
  Map<String, dynamic> toJson() => {
        'budget': budget,
        'id': id,
        'name': name,
        'label': label,
        'follows': follows,
        'agreed': agreed,
        'notif': notif,
        'loggedIn': loggedIn,
        'lastCheck': lastCheck,
        'cheers': cheers
      };
  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
      id: j['id'] as String,
      name: j['name'] as String,
      label: j['label'] as String,
      follows: ((j['follows'] as List?) ?? const []).map((e) => e as String).toList(),
      agreed: (j['agreed'] as bool?) ?? false,
      notif: (j['notif'] as bool?) ?? false,
      loggedIn: (j['loggedIn'] as bool?) ?? false,
      lastCheck: j['lastCheck'] as String?,
      cheers: (j['cheers'] as int?) ?? 0,
      budget: (j['budget'] as int?) ?? 30000);
}

/// アプリ全体の状態
class AppState {
  AppState({
    required this.now,
    required this.tenants,
    required this.venues,
    required this.shows,
    required this.products,
    required this.slots,
    required this.orders,
    required this.tickets,
    required this.attends,
    required this.coupons,
    required this.notices,
    required this.campaigns,
    required this.fans,
    required this.accounts,
    required this.logs,
    required this.sent,
    required this.posts,
    required this.letters,
    required this.points,
    required this.rewards,
    required this.profiles,
    required this.entries,
    required this.trips,
    this.me = 'F0001',
    this.atVenue,
    this.seq = 1000,
  });

  static const version = 4;

  DateTime now;
  final List<Tenant> tenants;
  final List<Venue> venues;
  final List<Show> shows;
  final List<Product> products;
  final List<Slot> slots;
  final List<Order> orders;
  final List<Ticket> tickets;
  final List<Attend> attends;
  final List<Coupon> coupons;
  final List<Notice> notices;
  final List<Campaign> campaigns;
  final List<Fan> fans;
  final List<Account> accounts;
  final List<LogEntry> logs;
  final List<String> sent; // 自動通知を二重に送らないための記録
  final List<Post> posts;
  final List<Letter> letters;
  final List<PointTx> points;
  final List<Reward> rewards;
  final List<UserProfile> profiles;
  final List<Entry> entries;
  final List<Trip> trips;

  // ファンアプリを操作している本人（モックのユーザー切替で変わる）
  String me;
  UserProfile get cur => profiles.firstWhere((p) => p.id == me);
  String get myName => cur.name;
  List<String> get follows => cur.follows; // 推し（フォロー中の団体）
  set follows(List<String> v) => cur.follows = v;
  bool get agreed => cur.agreed;
  set agreed(bool v) => cur.agreed = v;
  bool get notif => cur.notif;
  set notif(bool v) => cur.notif = v;
  bool get loggedIn => cur.loggedIn;
  set loggedIn(bool v) => cur.loggedIn = v;
  String? get lastCheck => cur.lastCheck; // 毎日の推しチェックをした日（yyyy-mm-dd）
  set lastCheck(String? v) => cur.lastCheck = v;
  int get budget => cur.budget;
  set budget(int v) => cur.budget = v;
  int get cheers => cur.cheers; // 応援モードで送った応援の回数
  set cheers(int v) => cur.cheers = v;
  String? atVenue; // 会場にいる（位置情報のモック）。会場IDか null
  int seq;

  String nextId(String p) {
    seq++;
    return '$p$seq';
  }

  Map<String, dynamic> toJson() => {
        'v': version,
        'now': now.toIso8601String(),
        'tenants': tenants.map((e) => e.toJson()).toList(),
        'venues': venues.map((e) => e.toJson()).toList(),
        'shows': shows.map((e) => e.toJson()).toList(),
        'products': products.map((e) => e.toJson()).toList(),
        'slots': slots.map((e) => e.toJson()).toList(),
        'orders': orders.map((e) => e.toJson()).toList(),
        'tickets': tickets.map((e) => e.toJson()).toList(),
        'attends': attends.map((e) => e.toJson()).toList(),
        'coupons': coupons.map((e) => e.toJson()).toList(),
        'notices': notices.map((e) => e.toJson()).toList(),
        'campaigns': campaigns.map((e) => e.toJson()).toList(),
        'fans': fans.map((e) => e.toJson()).toList(),
        'accounts': accounts.map((e) => e.toJson()).toList(),
        'logs': logs.map((e) => e.toJson()).toList(),
        'sent': sent,
        'posts': posts.map((e) => e.toJson()).toList(),
        'letters': letters.map((e) => e.toJson()).toList(),
        'points': points.map((e) => e.toJson()).toList(),
        'rewards': rewards.map((e) => e.toJson()).toList(),
        'profiles': profiles.map((e) => e.toJson()).toList(),
        'entries': entries.map((e) => e.toJson()).toList(),
        'trips': trips.map((e) => e.toJson()).toList(),
        'me': me,
        'atVenue': atVenue,
        'seq': seq,
      };

  factory AppState.fromJson(Map<String, dynamic> j) => AppState(
        now: _d(j['now']),
        tenants: _list(j['tenants'], Tenant.fromJson),
        venues: _list(j['venues'], Venue.fromJson),
        shows: _list(j['shows'], Show.fromJson),
        products: _list(j['products'], Product.fromJson),
        slots: _list(j['slots'], Slot.fromJson),
        orders: _list(j['orders'], Order.fromJson),
        tickets: _list(j['tickets'], Ticket.fromJson),
        attends: _list(j['attends'], Attend.fromJson),
        coupons: _list(j['coupons'], Coupon.fromJson),
        notices: _list(j['notices'], Notice.fromJson),
        campaigns: _list(j['campaigns'], Campaign.fromJson),
        fans: _list(j['fans'], Fan.fromJson),
        accounts: _list(j['accounts'], Account.fromJson),
        logs: _list(j['logs'], LogEntry.fromJson),
        sent: ((j['sent'] as List?) ?? const []).map((e) => e as String).toList(),
        posts: _list(j['posts'], Post.fromJson),
        letters: _list(j['letters'], Letter.fromJson),
        points: _list(j['points'], PointTx.fromJson),
        rewards: _list(j['rewards'], Reward.fromJson),
        profiles: _list(j['profiles'], UserProfile.fromJson),
        entries: _list(j['entries'], Entry.fromJson),
        trips: _list(j['trips'], Trip.fromJson),
        me: (j['me'] as String?) ?? 'F0001',
        atVenue: j['atVenue'] as String?,
        seq: (j['seq'] as int?) ?? 1000,
      );
}
