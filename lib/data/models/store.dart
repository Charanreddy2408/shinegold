/// What staff see and do in the shop: orders for farmers, and the money that
/// comes in for them. The bill itself is the farmer's own [FarmerOrder].
library;

import 'farmer_app.dart';

String _text(Object? raw) => (raw as String?)?.trim() ?? '';
String? _maybe(Object? raw) => _text(raw).isEmpty ? null : _text(raw);

/// An order with whose it is.
class StaffOrder {
  const StaffOrder({
    required this.bill,
    required this.farmId,
    required this.farmName,
    required this.farmerName,
    required this.farmerMobile,
    this.placedBy = '',
  });

  factory StaffOrder.fromJson(Map<String, dynamic> json) => StaffOrder(
        bill: FarmerOrder.fromJson(json),
        farmId: '${json['farm_id']}',
        farmName: _text(json['farm_name']),
        farmerName: _text(json['farmer_name']),
        farmerMobile: _text(json['farmer_mobile_number']),
        placedBy: _text(json['placed_by_name']),
      );

  final FarmerOrder bill;
  final String farmId;
  final String farmName;
  final String farmerName;
  final String farmerMobile;

  /// Who wrote the order down.
  final String placedBy;

  String get id => bill.id;
  bool get toDeliver => bill.status == OrderStatus.placed;
  bool get cancelled => bill.status == OrderStatus.cancelled;

  StaffOrder withStatus(OrderStatus status) => StaffOrder(
        bill: bill.withStatus(status),
        farmId: farmId,
        farmName: farmName,
        farmerName: farmerName,
        farmerMobile: farmerMobile,
        placedBy: placedBy,
      );
}

/// Money a farmer paid, as the office sees it.
class StaffPayment {
  const StaffPayment({
    required this.payment,
    required this.farmerName,
    required this.farmerMobile,
    this.writtenById,
    this.writtenBy,
    this.proofUrl,
    this.rejectReason,
  });

  factory StaffPayment.fromJson(Map<String, dynamic> json) => StaffPayment(
        payment: FarmerPayment.fromJson(json),
        farmerName: _text(json['farmer_name']),
        farmerMobile: _text(json['farmer_mobile_number']),
        writtenById: _maybe(json['recorded_by_id']),
        writtenBy: _maybe(json['recorded_by_name']),
        proofUrl: _maybe(json['proof_url']),
        rejectReason: _maybe(json['reject_reason']),
      );

  final FarmerPayment payment;
  final String farmerName;
  final String farmerMobile;

  /// Who wrote it down. They cannot be the one who checks it.
  final String? writtenById;
  final String? writtenBy;

  /// A photo of the receipt or the phone's screen.
  final String? proofUrl;
  final String? rejectReason;

  String get id => payment.id;
  bool get toCheck => payment.status == PaymentStatus.underReview;

  StaffPayment checked({required bool good, String? reason}) => StaffPayment(
        payment: payment
            .withStatus(good ? PaymentStatus.paid : PaymentStatus.failed),
        farmerName: farmerName,
        farmerMobile: farmerMobile,
        writtenById: writtenById,
        writtenBy: writtenBy,
        proofUrl: proofUrl,
        rejectReason: reason,
      );
}

/// Where a farmer stands: what they still owe, and the points they can use.
class FarmerStanding {
  const FarmerStanding({
    required this.toPay,
    required this.points,
    required this.pointsValue,
  });

  factory FarmerStanding.fromJson(Map<String, dynamic> json) => FarmerStanding(
        toPay: FarmerBalance.fromJson(json).toPay,
        points: (json['points'] as num?)?.round() ?? 0,
        pointsValue: (json['points_value_paise'] as num?)?.round() ?? 0,
      );

  final int toPay;
  final int points;

  /// What all [points] take off an order.
  final int pointsValue;
}

/// A product as it is typed in, before it has an id.
class ProductDraft {
  const ProductDraft({
    required this.name,
    required this.category,
    required this.pack,
    required this.price,
    required this.available,
    this.about,
    this.howToUse,
    this.photoUrl,
  });

  final String name;
  final ProductCategory category;
  final String pack;
  final int price;
  final bool available;
  final String? about;
  final String? howToUse;

  /// A photo that was just sent. Null leaves the old one alone.
  final String? photoUrl;

  Map<String, dynamic> toJson() => {
        'name': name,
        'category': category.api,
        'pack': pack,
        'price_paise': price,
        'about': about,
        'how_to_use': howToUse,
        'is_available': available,
        if (photoUrl != null) 'photo_url': photoUrl,
      };
}

/// What an order comes to before it is sent. The server works it out again.
class OrderDraft {
  const OrderDraft({
    this.counts = const {},
    this.discount = 0,
    this.points = 0,
    this.pointsValue = 0,
  });

  /// How many of each product.
  final Map<Product, int> counts;
  final int discount;
  final int points;
  final int pointsValue;

  bool get isEmpty => counts.isEmpty;
  int get packs => counts.values.fold(0, (sum, n) => sum + n);
  int get subtotal =>
      counts.entries.fold(0, (sum, e) => sum + e.key.price * e.value);
  int get total => subtotal - discount - pointsValue;
}
