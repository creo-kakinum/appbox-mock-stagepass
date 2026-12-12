// STAGEPASS のデータ定義（モック・本番共通）。
// モックでは架空の模擬データだけを扱う。実在の団体名・個人情報は使わない。

DateTime _d(dynamic v) => DateTime.parse(v as String);
DateTime? _dn(dynamic v) => v == null ? null : DateTime.parse(v as String);
List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) f) =>
    ((v as List?) ?? const []).map((e) => f(e as Map<String, dynamic>)).toList();

/// 参加団体（テナント）。1つのアプリを複数の事務所・劇団・ライブハウスで共有する
class Tenant {
  Tenant({required this.id, required this.name, required this.kind, required this.color, required this.catchCopy, required this.plan, this.fanPrefix = 'F'});
  final String id;
  String name;
  final String kind; // アイドル / 劇団 / バンド / ライブハウス
  final int color;
  String catchCopy;
  String plan; // ライト / スタンダード
  final String fanPrefix;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'kind': kind, 'color': color, 'catchCopy': catchCopy, 'plan': plan, 'fanPrefix': fanPrefix};
  factory Tenant.fromJson(Map<String, dynamic> j) => Tenant(
      id: j['id'] as String,
      name: j['name'] as String,
      kind: j['kind'] as String,
      color: j['color'] as int,
      catchCopy: j['catchCopy'] as String,
      plan: j['plan'] as String,
      fanPrefix: (j['fanPrefix'] as String?) ?? 'F');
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
  });
  final String id;
  final String tenantId;
  String title;
  final String venueId;
  DateTime start; // 開演
  int price;
  int capacity;
  int sold;

  DateTime get doors => start.subtract(const Duration(hours: 1)); // 開場
  DateTime get end => start.add(const Duration(hours: 2, minutes: 30));

  Map<String, dynamic> toJson() =>
      {'id': id, 'tenantId': tenantId, 'title': title, 'venueId': venueId, 'start': start.toIso8601String(), 'price': price, 'capacity': capacity, 'sold': sold};
  factory Show.fromJson(Map<String, dynamic> j) => Show(
      id: j['id'] as String,
      tenantId: j['tenantId'] as String,
      title: j['title'] as String,
      venueId: j['venueId'] as String,
      start: _d(j['start']),
      price: j['price'] as int,
      capacity: j['capacity'] as int,
      sold: j['sold'] as int);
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

/// グッズの事前注文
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

/// 電子チケット
class Ticket {
  Ticket({required this.id, required this.fanId, required this.showId, required this.seat, required this.boughtAt, this.used = false});
  final String id;
  final String fanId;
  final String showId;
  final String seat;
  final DateTime boughtAt;
  bool used;
  Map<String, dynamic> toJson() => {'id': id, 'fanId': fanId, 'showId': showId, 'seat': seat, 'boughtAt': boughtAt.toIso8601String(), 'used': used};
  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      showId: j['showId'] as String,
      seat: j['seat'] as String,
      boughtAt: _d(j['boughtAt']),
      used: (j['used'] as bool?) ?? false);
}

/// 参戦記録（デジタル参戦カード）
class Attend {
  Attend({required this.id, required this.fanId, required this.showId, required this.tenantId, required this.at, required this.nth, required this.how});
  final String id;
  final String fanId;
  final String showId;
  final String tenantId;
  final DateTime at;
  final int nth; // その団体で通算何回目か
  final String how; // 入場QR / 会場チェックイン / 過去の記録
  Map<String, dynamic> toJson() =>
      {'id': id, 'fanId': fanId, 'showId': showId, 'tenantId': tenantId, 'at': at.toIso8601String(), 'nth': nth, 'how': how};
  factory Attend.fromJson(Map<String, dynamic> j) => Attend(
      id: j['id'] as String,
      fanId: j['fanId'] as String,
      showId: j['showId'] as String,
      tenantId: j['tenantId'] as String,
      at: _d(j['at']),
      nth: j['nth'] as int,
      how: j['how'] as String);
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

  Map<String, dynamic> toJson() => {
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
      area: (j['area'] as String?) ?? '');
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
    this.myName = 'ほしの みく',
    this.follows = const [],
    this.agreed = false,
    this.notif = false,
    this.loggedIn = false,
    this.atVenue,
    this.seq = 1000,
  });

  static const version = 1;
  static const me = 'F0001';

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

  // ファンアプリを操作している本人
  String myName;
  List<String> follows; // 推し（フォロー中の団体）
  bool agreed;
  bool notif;
  bool loggedIn;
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
        'myName': myName,
        'follows': follows,
        'agreed': agreed,
        'notif': notif,
        'loggedIn': loggedIn,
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
        myName: (j['myName'] as String?) ?? 'ほしの みく',
        follows: ((j['follows'] as List?) ?? const []).map((e) => e as String).toList(),
        agreed: (j['agreed'] as bool?) ?? false,
        notif: (j['notif'] as bool?) ?? false,
        loggedIn: (j['loggedIn'] as bool?) ?? false,
        atVenue: j['atVenue'] as String?,
        seq: (j['seq'] as int?) ?? 1000,
      );
}
