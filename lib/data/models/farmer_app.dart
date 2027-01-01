/// What the signed-in farmer sees: orders, money, buyback, points, reports.
///
/// Money is whole paise everywhere (₹1 = 100), as Razorpay counts it, so sums
/// are always exact.
library;

import '../../shared/utils/land_shape.dart';

DateTime _date(Object? raw) => DateTime.parse(raw! as String).toLocal();
DateTime? _maybeDate(Object? raw) => raw is String ? _date(raw) : null;
int _int(Object? raw) => (raw as num?)?.round() ?? 0;
double _double(Object? raw) => (raw as num?)?.toDouble() ?? 0;
String _text(Object? raw) => (raw as String?)?.trim() ?? '';
String? _maybeText(Object? raw) => _text(raw).isEmpty ? null : _text(raw);
List<T> _list<T>(Object? raw, T Function(Map<String, dynamic> json) read) => [
      for (final item in raw as List? ?? const [])
        read(Map<String, dynamic>.from(item as Map)),
    ];
T _oneOf<T extends Enum>(List<T> values, Object? raw, T other) =>
    values.asNameMap()[_camel(_text(raw))] ?? other;
String _camel(String snake) => snake.replaceAllMapped(
      RegExp('_([a-z])'),
      (m) => m[1]!.toUpperCase(),
    );

/// Someone at Shine Gold the farmer can call.
class ContactPerson {
  const ContactPerson({required this.name, required this.mobile});

  factory ContactPerson.fromJson(Map<String, dynamic> json) => ContactPerson(
        name: _text(json['name']),
        mobile: _text(json['mobile_number']),
      );

  final String name;
  final String mobile;
}

class FarmerFarm {
  const FarmerFarm({
    required this.id,
    required this.name,
    required this.crop,
    required this.acres,
    this.place,
    this.harvestDate,
    this.photoUrl,
    this.boundary = const [],
  });

  factory FarmerFarm.fromJson(Map<String, dynamic> json) => FarmerFarm(
        id: '${json['id']}',
        name: _text(json['name']),
        crop: _text(json['crop']),
        acres: _double(json['total_acres']),
        place: _maybeText(json['place']),
        harvestDate: _maybeDate(json['harvest_date']),
        photoUrl: _maybeText(json['photo_url']),
        boundary: boundaryFromGeoJson(json['boundary_geojson']),
      );

  final String id;
  final String name;
  final String crop;
  final double acres;
  final String? place;
  final DateTime? harvestDate;
  final String? photoUrl;

  /// Corners as (latitude, longitude).
  final List<(double, double)> boundary;
}

class FarmerAccount {
  const FarmerAccount({
    required this.farms,
    this.executive,
    this.officeMobile,
  });

  factory FarmerAccount.fromJson(Map<String, dynamic> json) => FarmerAccount(
        farms: _list(json['farms'], FarmerFarm.fromJson),
        executive: json['executive'] == null
            ? null
            : ContactPerson.fromJson(
                Map<String, dynamic>.from(json['executive'] as Map),
              ),
        officeMobile: _maybeText(json['office_mobile_number']),
      );

  final List<FarmerFarm> farms;
  final ContactPerson? executive;
  final String? officeMobile;

  /// Who takes an order on WhatsApp.
  String? get orderMobile {
    final own = executive?.mobile ?? '';
    return own.isNotEmpty ? own : officeMobile;
  }
}

/// Where the farmer stands with bills.
class FarmerBalance {
  const FarmerBalance({
    required this.billed,
    required this.paid,
    this.checking = 0,
  });

  factory FarmerBalance.fromJson(Map<String, dynamic> json) => FarmerBalance(
        billed: _int(json['billed_paise']),
        paid: _int(json['paid_paise']),
        checking: _int(json['under_review_paise']),
      );

  final int billed;
  final int paid;

  /// Sent by bank or UPI, waiting for the office to approve it.
  final int checking;

  /// Money already sent is left out, so nobody pays it twice.
  int get toPay => (billed - paid - checking).clamp(0, billed);
}

enum ProductCategory {
  fertilizer('fertilizer'),
  bioPesticide('bio_pesticide'),
  other('other');

  const ProductCategory(this.api);

  /// How the server writes it.
  final String api;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.pack,
    required this.price,
    this.photoUrl,
    this.about,
    this.howToUse,
    this.available = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: '${json['id']}',
        name: _text(json['name']),
        category: _oneOf(
          ProductCategory.values,
          json['category'],
          ProductCategory.other,
        ),
        pack: _text(json['pack']),
        price: _int(json['price_paise']),
        photoUrl: _maybeText(json['photo_url']),
        about: _maybeText(json['about']),
        howToUse: _maybeText(json['how_to_use']),
        available: json['is_available'] as bool? ?? true,
      );

  final String id;
  final String name;
  final ProductCategory category;

  /// As printed on it: `1 litre`, `50 kg bag`.
  final String pack;
  final int price;
  final String? photoUrl;
  final String? about;
  final String? howToUse;
  final bool available;

  /// The same product after the server was sent [fields].
  Product withFields(Map<String, dynamic> fields) => Product.fromJson({
        'id': id,
        'name': name,
        'category': category.api,
        'pack': pack,
        'price_paise': price,
        'photo_url': photoUrl,
        'about': about,
        'how_to_use': howToUse,
        'is_available': available,
        ...fields,
      });
}

enum OrderStatus { placed, delivered, cancelled }

class OrderItem {
  const OrderItem({
    required this.name,
    required this.pack,
    required this.count,
    required this.total,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        name: _text(json['product_name']),
        pack: _text(json['pack']),
        count: _int(json['quantity']),
        total: _int(json['total_paise']),
      );

  final String name;
  final String pack;
  final int count;
  final int total;
}

/// An order and its bill, which are one thing to a farmer.
class FarmerOrder {
  const FarmerOrder({
    required this.id,
    required this.number,
    required this.placedAt,
    required this.status,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.pointsUsed,
    required this.pointsValue,
    required this.total,
    required this.paid,
    this.billUrl,
  });

  factory FarmerOrder.fromJson(Map<String, dynamic> json) => FarmerOrder(
        id: '${json['id']}',
        number: _text(json['number']),
        placedAt: _date(json['placed_at']),
        status: _oneOf(OrderStatus.values, json['status'], OrderStatus.placed),
        items: _list(json['items'], OrderItem.fromJson),
        subtotal: _int(json['subtotal_paise']),
        discount: _int(json['discount_paise']),
        pointsUsed: _int(json['points_used']),
        pointsValue: _int(json['points_value_paise']),
        total: _int(json['total_paise']),
        paid: _int(json['paid_paise']),
        billUrl: _maybeText(json['invoice_pdf_url']),
      );

  final String id;
  final String number;
  final DateTime placedAt;
  final OrderStatus status;
  final List<OrderItem> items;
  final int subtotal;
  final int discount;
  final int pointsUsed;
  final int pointsValue;
  final int total;
  final int paid;
  final String? billUrl;

  FarmerOrder withStatus(OrderStatus status) => FarmerOrder(
        id: id,
        number: number,
        placedAt: placedAt,
        status: status,
        items: items,
        subtotal: subtotal,
        discount: discount,
        pointsUsed: pointsUsed,
        pointsValue: pointsValue,
        total: total,
        paid: paid,
        billUrl: billUrl,
      );

  int get due =>
      status == OrderStatus.cancelled ? 0 : (total - paid).clamp(0, total);
}

enum PaymentStatus { created, underReview, paid, failed }

enum PaymentMethod { online, bankDeposit, upi, other }

class FarmerPayment {
  const FarmerPayment({
    required this.id,
    required this.amount,
    required this.status,
    required this.method,
    required this.at,
    this.reference,
    this.checkoutUrl,
  });

  factory FarmerPayment.fromJson(Map<String, dynamic> json) => FarmerPayment(
        id: '${json['id']}',
        amount: _int(json['amount_paise']),
        status: _oneOf(
          PaymentStatus.values,
          json['status'],
          PaymentStatus.created,
        ),
        method: _oneOf(
          PaymentMethod.values,
          json['method'],
          PaymentMethod.other,
        ),
        at: _maybeDate(json['paid_at']) ?? _date(json['created_at']),
        reference: _maybeText(json['reference']),
        checkoutUrl: _maybeText(json['checkout_url']),
      );

  final String id;
  final int amount;
  final PaymentStatus status;
  final PaymentMethod method;
  final DateTime at;

  /// The number to quote on the phone: Razorpay id or UTR.
  final String? reference;

  /// Razorpay's own page for this payment.
  final String? checkoutUrl;

  FarmerPayment withStatus(PaymentStatus status) => FarmerPayment(
        id: id,
        amount: amount,
        status: status,
        method: method,
        at: at,
        reference: reference,
        checkoutUrl: checkoutUrl,
      );
}

/// Produce Shine Gold bought back.
class BuybackSale {
  const BuybackSale({
    required this.id,
    required this.soldOn,
    required this.crop,
    required this.kg,
    required this.rate,
    required this.amount,
    required this.paid,
    this.pickupId,
  });

  factory BuybackSale.fromJson(Map<String, dynamic> json) => BuybackSale(
        id: '${json['id']}',
        soldOn: _date(json['sold_on']),
        crop: _text(json['crop']),
        kg: _double(json['quantity_kg']),
        rate: _int(json['rate_per_kg_paise']),
        amount: _int(json['amount_paise']),
        paid: json['is_paid'] as bool? ?? false,
        pickupId: json['pickup_id'] as String?,
      );

  final String id;
  final DateTime soldOn;
  final String crop;
  final double kg;
  final int rate;
  final int amount;
  final bool paid;

  /// The pickup it was weighed on, with its slip. Older sales have none.
  final String? pickupId;

  BuybackSale asPaid() => BuybackSale(
        id: id,
        soldOn: soldOn,
        crop: crop,
        kg: kg,
        rate: rate,
        amount: amount,
        paid: true,
        pickupId: pickupId,
      );
}

/// Money Shine Gold sent to the farmer.
class BuybackPayout {
  const BuybackPayout({
    required this.id,
    required this.amount,
    required this.paidAt,
    this.reference,
  });

  factory BuybackPayout.fromJson(Map<String, dynamic> json) => BuybackPayout(
        id: '${json['id']}',
        amount: _int(json['amount_paise']),
        paidAt: _date(json['paid_at']),
        reference: _maybeText(json['reference']),
      );

  final String id;
  final int amount;
  final DateTime paidAt;
  final String? reference;
}

class Buyback {
  const Buyback({
    required this.rate,
    required this.soldKg,
    required this.earned,
    required this.paid,
    this.sales = const [],
    this.payouts = const [],
  });

  factory Buyback.fromJson(Map<String, dynamic> json) => Buyback(
        rate: _int(json['rate_per_kg_paise']),
        soldKg: _double(json['sold_kg']),
        earned: _int(json['earned_paise']),
        paid: _int(json['paid_paise']),
        sales: _list(json['sales'], BuybackSale.fromJson),
        payouts: _list(json['payouts'], BuybackPayout.fromJson),
      );

  /// Today's fixed rate for each kg. Zero while the office has not set one.
  final int rate;
  final double soldKg;
  final int earned;
  final int paid;
  final List<BuybackSale> sales;
  final List<BuybackPayout> payouts;

  int get toCome => (earned - paid).clamp(0, earned);

  /// After Shine Gold paid for [saleIds] with [payout].
  Buyback withPaid(Set<String> saleIds, BuybackPayout payout) => Buyback(
        rate: rate,
        soldKg: soldKg,
        earned: earned,
        paid: paid + payout.amount,
        payouts: [payout, ...payouts],
        sales: [
          for (final sale in sales)
            saleIds.contains(sale.id) ? sale.asPaid() : sale,
        ],
      );

  /// The weight [toCome] is for.
  double get unpaidKg =>
      sales.where((sale) => !sale.paid).fold(0, (kg, sale) => kg + sale.kg);
}

enum PointReason { referral, usedOnOrder, adjusted }

class PointEntry {
  const PointEntry({
    required this.id,
    required this.at,
    required this.points,
    required this.reason,
    this.detail,
  });

  factory PointEntry.fromJson(Map<String, dynamic> json) => PointEntry(
        id: '${json['id']}',
        at: _date(json['created_at']),
        points: _int(json['points']),
        reason: _oneOf(
          PointReason.values,
          json['reason'],
          PointReason.adjusted,
        ),
        detail: _maybeText(json['detail']),
      );

  final String id;
  final DateTime at;

  /// Below zero when they were spent.
  final int points;
  final PointReason reason;

  /// The farmer who joined, or the order number.
  final String? detail;
}

class PointsWallet {
  const PointsWallet({
    required this.balance,
    required this.value,
    this.entries = const [],
  });

  factory PointsWallet.fromJson(Map<String, dynamic> json) => PointsWallet(
        balance: _int(json['balance']),
        value: _int(json['value_paise']),
        entries: _list(json['entries'], PointEntry.fromJson),
      );

  final int balance;

  /// What the balance takes off an order.
  final int value;
  final List<PointEntry> entries;
}

enum ReportKind { soil, water }

class ReportFile {
  const ReportFile({required this.url, required this.isPdf});

  factory ReportFile.fromJson(Map<String, dynamic> json) => ReportFile(
        url: _text(json['url']),
        isPdf: json['kind'] == 'pdf',
      );

  final String url;
  final bool isPdf;
}

class FarmReport {
  const FarmReport({
    required this.id,
    required this.kind,
    required this.takenOn,
    required this.farmName,
    this.note,
    this.files = const [],
  });

  factory FarmReport.fromJson(Map<String, dynamic> json) => FarmReport(
        id: '${json['id']}',
        kind: _oneOf(ReportKind.values, json['kind'], ReportKind.soil),
        takenOn: _date(json['taken_on']),
        farmName: _text(json['farm_name']),
        note: _maybeText(json['note']),
        files: _list(json['files'], ReportFile.fromJson),
      );

  final String id;
  final ReportKind kind;
  final DateTime takenOn;
  final String farmName;

  /// What the executive says it means, in plain words.
  final String? note;
  final List<ReportFile> files;
}

class MediaItem {
  const MediaItem({
    required this.id,
    required this.isVideo,
    required this.url,
    required this.title,
    required this.postedAt,
    this.previewUrl,
  });

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: '${json['id']}',
        isVideo: json['kind'] == 'video',
        url: _text(json['url']),
        title: _text(json['title']),
        postedAt: _date(json['posted_at']),
        previewUrl: _maybeText(json['preview_url']),
      );

  final String id;
  final bool isVideo;

  /// The photo, or the video's YouTube page.
  final String url;
  final String title;
  final DateTime postedAt;

  /// Small still picture for lists.
  final String? previewUrl;
}
