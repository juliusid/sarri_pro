// Packages sent through the Sarri Ride logistics partner network
// (backend: /package_delivery/network). The customer pays when booking.

double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// One vehicle option from POST /network/quotes.
class PackageNetworkOption {
  final String vehicleCategory; // bike | car | van
  final String appCategory; // bike_courier | car_delivery | Van_delivery
  /// standard (the partner's normal service), economy (slower, cheaper) or express (faster).
  final String serviceLevel;
  final bool available;
  final String? quoteReference;
  final double price;
  final double? estimatedHours;
  final DateTime? expiresAt;
  final String? message;

  PackageNetworkOption({
    required this.vehicleCategory,
    required this.appCategory,
    this.serviceLevel = 'standard',
    required this.available,
    this.quoteReference,
    this.price = 0,
    this.estimatedHours,
    this.expiresAt,
    this.message,
  });

  factory PackageNetworkOption.fromJson(Map<String, dynamic> j) => PackageNetworkOption(
        vehicleCategory: '${j['vehicleCategory'] ?? ''}',
        appCategory: '${j['appCategory'] ?? ''}',
        serviceLevel: '${j['serviceLevel'] ?? 'standard'}',
        available: j['available'] == true,
        quoteReference: j['quoteReference'] as String?,
        price: _num(j['price']),
        estimatedHours: j['estimatedHours'] == null ? null : _num(j['estimatedHours']),
        expiresAt: _date(j['expiresAt']),
        message: j['message'] as String?,
      );

  /// e.g. "Within 4 hrs", "Within 2 days".
  String get etaText {
    final h = estimatedHours;
    if (h == null || h <= 0) return 'Today';
    if (h < 1) return 'Within ${(h * 60).round()} min';
    if (h <= 24) return 'Within ${h % 1 == 0 ? h.toInt() : h} hr${h == 1 ? '' : 's'}';
    final days = (h / 24).ceil();
    return 'Within $days day${days == 1 ? '' : 's'}';
  }
}

/// Words for a delivery speed, e.g. "Economy". Empty for standard.
String packageSpeedLabel(String serviceLevel) => const {'economy': 'Economy', 'express': 'Express'}[serviceLevel] ?? '';

/// Result of POST /network/quotes.
class PackageNetworkQuotes {
  /// 'partner_network' or 'sarri_drivers' (use the original driver flow).
  final String route;
  /// One per vehicle at the normal (standard) speed.
  final List<PackageNetworkOption> options;
  /// Other speeds offered on this route: economy (slower, cheaper) and
  /// express (faster). Only priced options are sent.
  final List<PackageNetworkOption> moreOptions;

  PackageNetworkQuotes({required this.route, required this.options, this.moreOptions = const []});

  bool get useSarriDrivers => route == 'sarri_drivers';

  factory PackageNetworkQuotes.fromJson(Map<String, dynamic> j) => PackageNetworkQuotes(
        route: '${j['route'] ?? 'partner_network'}',
        options: (j['options'] as List? ?? []).map((o) => PackageNetworkOption.fromJson(_map(o))).toList(),
        moreOptions: (j['moreOptions'] as List? ?? []).map((o) => PackageNetworkOption.fromJson(_map(o))).toList(),
      );
}

class PackageOrderPlace {
  final String? name;
  final String? address;
  final String? contactName;
  final String? contactPhone;
  final String? instructions;

  PackageOrderPlace({this.name, this.address, this.contactName, this.contactPhone, this.instructions});

  factory PackageOrderPlace.fromJson(Map<String, dynamic> j) => PackageOrderPlace(
        name: j['name'] as String?,
        address: j['address'] as String?,
        contactName: j['contactName'] as String?,
        contactPhone: j['contactPhone'] as String?,
        instructions: j['instructions'] as String?,
      );

  String get label => (name != null && name!.isNotEmpty) ? name! : (address ?? '');
}

class PackageOrderRider {
  final String name;
  final String? phone;
  final String vehicle;

  PackageOrderRider({required this.name, this.phone, required this.vehicle});

  factory PackageOrderRider.fromJson(Map<String, dynamic> j) {
    final v = _map(j['vehicle']);
    final parts = [v['colour'], v['make'], v['model']].where((x) => x != null && '$x'.isNotEmpty).join(' ');
    final plate = v['plateNumber'] != null ? ' · ${v['plateNumber']}' : '';
    return PackageOrderRider(name: '${j['name'] ?? 'Rider'}', phone: j['phone'] as String?, vehicle: '$parts$plate'.trim());
  }
}

class PackageStatusStep {
  final String status;
  final DateTime? at;
  PackageStatusStep(this.status, this.at);
}

/// The network delivery behind a booked order.
class PackageOrderDelivery {
  final String reference;
  final String status;
  final List<PackageStatusStep> history;
  final PackageOrderRider? rider;
  final bool? liveTracking;
  final String? trackingUrl;
  final double? lat;
  final double? lng;
  final DateTime? locationAt;
  final DateTime? dueAt;
  final String? receivedBy;
  final String? failureReason;
  final bool cancellable;

  PackageOrderDelivery({
    required this.reference,
    required this.status,
    required this.history,
    this.rider,
    this.liveTracking,
    this.trackingUrl,
    this.lat,
    this.lng,
    this.locationAt,
    this.dueAt,
    this.receivedBy,
    this.failureReason,
    this.cancellable = false,
  });

  factory PackageOrderDelivery.fromJson(Map<String, dynamic> j) {
    final tracking = _map(j['tracking']);
    final pod = _map(j['proofOfDelivery']);
    final failure = _map(j['failure']);
    return PackageOrderDelivery(
      reference: '${j['reference'] ?? ''}',
      status: '${j['status'] ?? ''}',
      history: (j['statusHistory'] as List? ?? []).map((h) {
        final m = _map(h);
        return PackageStatusStep('${m['status']}', _date(m['at']));
      }).toList(),
      rider: j['rider'] is Map ? PackageOrderRider.fromJson(_map(j['rider'])) : null,
      liveTracking: j['liveTracking'] as bool?,
      trackingUrl: j['trackingUrl'] as String?,
      lat: tracking.isEmpty ? null : _num(tracking['lat']),
      lng: tracking.isEmpty ? null : _num(tracking['lng']),
      locationAt: _date(tracking['at']),
      dueAt: _date(_map(j['milestones'])['dueAt']),
      receivedBy: pod['recipientName'] as String?,
      failureReason: failure['reason'] as String?,
      cancellable: j['cancellable'] == true,
    );
  }

  bool get hasLocation => lat != null && lng != null;
}

class PackageOrderRefund {
  final double amount;
  final String? reason;
  final DateTime? at;
  PackageOrderRefund({required this.amount, this.reason, this.at});
}

/// GET /network/orders/:id
class PackageOrder {
  final String id;
  final String status; // awaiting_payment | booked | payment_failed | cancelled
  final double amount;
  final String vehicleCategory;
  final String appCategory;
  final String serviceLevel;
  final double? estimatedHours;
  final PackageOrderPlace pickup;
  final PackageOrderPlace dropoff;
  final String? description;
  final double? declaredValue;
  final String? paymentFailure;
  final List<PackageOrderRefund> refunds;
  final double refundedAmount;
  final String? bookingError;
  final bool cancellable;
  final DateTime? createdAt;
  final PackageOrderDelivery? delivery;

  PackageOrder({
    required this.id,
    required this.status,
    required this.amount,
    required this.vehicleCategory,
    required this.appCategory,
    this.serviceLevel = 'standard',
    this.estimatedHours,
    required this.pickup,
    required this.dropoff,
    this.description,
    this.declaredValue,
    this.paymentFailure,
    this.refunds = const [],
    this.refundedAmount = 0,
    this.bookingError,
    this.cancellable = false,
    this.createdAt,
    this.delivery,
  });

  factory PackageOrder.fromJson(Map<String, dynamic> j) {
    final pkg = _map(j['package']);
    final payment = _map(j['payment']);
    return PackageOrder(
      id: '${j['_id']}',
      status: '${j['status'] ?? ''}',
      amount: _num(j['amount']),
      vehicleCategory: '${j['vehicleCategory'] ?? ''}',
      appCategory: '${j['appCategory'] ?? ''}',
      serviceLevel: '${j['serviceLevel'] ?? 'standard'}',
      estimatedHours: j['estimatedHours'] == null ? null : _num(j['estimatedHours']),
      pickup: PackageOrderPlace.fromJson(_map(j['pickup'])),
      dropoff: PackageOrderPlace.fromJson(_map(j['dropoff'])),
      description: pkg['description'] as String?,
      declaredValue: pkg['declaredValue'] == null ? null : _num(pkg['declaredValue']),
      paymentFailure: payment['failureReason'] as String?,
      refunds: (j['refunds'] as List? ?? []).map((r) {
        final m = _map(r);
        return PackageOrderRefund(amount: _num(m['amount']), reason: m['reason'] as String?, at: _date(m['at']));
      }).toList(),
      refundedAmount: _num(j['refundedAmount']),
      bookingError: j['bookingError'] as String?,
      cancellable: j['cancellable'] == true,
      createdAt: _date(j['createdAt']),
      delivery: j['delivery'] is Map ? PackageOrderDelivery.fromJson(_map(j['delivery'])) : null,
    );
  }

  /// One status for the customer, combining payment and delivery.
  String get displayStatus {
    if (status == 'booked' && delivery != null) return delivery!.status;
    return status;
  }

  bool get isFinished => ['delivered', 'failed', 'cancelled', 'payment_failed'].contains(displayStatus);
}

/// Result of POST /network/orders.
class PackageOrderCreated {
  final PackageOrder order;
  final bool paid;
  final String? authorizationUrl;

  PackageOrderCreated({required this.order, required this.paid, this.authorizationUrl});

  factory PackageOrderCreated.fromJson(Map<String, dynamic> j) => PackageOrderCreated(
        order: PackageOrder.fromJson(_map(j['order'])),
        paid: j['paid'] == true,
        authorizationUrl: j['authorization_url'] as String?,
      );
}

/// Customer wording for each status.
const Map<String, String> packageStatusLabels = {
  'awaiting_payment': 'Waiting for payment',
  'payment_failed': 'Payment failed',
  'pending_allocation': 'Finding a delivery partner',
  'partner_assigned': 'Delivery partner confirmed',
  'rider_assigned': 'Rider assigned',
  'picked_up': 'Picked up',
  'in_transit': 'On the way',
  'delivered': 'Delivered',
  'failed': 'Delivery unsuccessful',
  'cancelled': 'Cancelled',
};

String packageStatusLabel(String s) => packageStatusLabels[s] ?? s.replaceAll('_', ' ');
