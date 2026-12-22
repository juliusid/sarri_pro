import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sarri_ride/core/services/http_service.dart';
import 'package:sarri_ride/features/package_delivery/models/package_order_model.dart';
import 'package:sarri_ride/features/package_delivery/services/package_delivery_service.dart';
import 'package:sarri_ride/utils/constants/colors.dart';
import 'package:sarri_ride/utils/helpers/helper_functions.dart';

/// One package sent through the partner network: progress, rider, map
/// (when the partner's riders are tracked live), refunds and cancelling.
class PackageOrderScreen extends StatefulWidget {
  final String orderId;
  const PackageOrderScreen({super.key, required this.orderId});

  @override
  State<PackageOrderScreen> createState() => _PackageOrderScreenState();
}

class _PackageOrderScreenState extends State<PackageOrderScreen> {
  PackageOrder? _order;
  String? _error;
  bool _cancelling = false;
  Timer? _timer;

  static const _steps = ['pending_allocation', 'partner_assigned', 'rider_assigned', 'picked_up', 'in_transit', 'delivered'];

  PackageDeliveryService get _service =>
      Get.isRegistered<PackageDeliveryService>() ? PackageDeliveryService.instance : Get.put(PackageDeliveryService());

  @override
  void initState() {
    super.initState();
    _load();
    // Follow along while the package is on its way.
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_order != null && !_order!.isFinished) _load();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final o = await _service.getNetworkOrder(widget.orderId);
      if (mounted) {
        setState(() {
          _order = o;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load your package. Pull down to try again.');
    }
  }

  Future<void> _cancel() async {
    final ok = await Get.dialog<bool>(AlertDialog(
      title: const Text('Cancel this delivery?'),
      content: Text(_order!.status == 'booked'
          ? 'You get your ₦${_order!.amount.toStringAsFixed(0)} back to the card or account you paid with.'
          : 'Your package will not be sent.'),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('Keep it')),
        TextButton(onPressed: () => Get.back(result: true), child: const Text('Cancel delivery', style: TextStyle(color: TColors.error))),
      ],
    ));
    if (ok != true) return;
    setState(() => _cancelling = true);
    try {
      final o = await _service.cancelNetworkOrder(widget.orderId, reason: 'Cancelled in the app');
      setState(() => _order = o);
      THelperFunctions.showSnackBar(o.refundedAmount > 0 ? 'Cancelled. ₦${o.refundedAmount.toStringAsFixed(0)} is on its way back to you.' : 'Cancelled.');
    } on ApiException catch (e) {
      THelperFunctions.showErrorSnackBar('Not cancelled', e.message);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    return Scaffold(
      appBar: AppBar(title: Text(o?.delivery?.reference ?? 'Your package')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: o == null
            ? ListView(children: [
                const SizedBox(height: 120),
                Center(child: _error == null ? const CircularProgressIndicator(color: TColors.primary) : Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center))),
              ])
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _statusCard(o),
                  if (o.delivery?.rider != null) ...[const SizedBox(height: 12), _riderCard(o.delivery!.rider!)],
                  if (o.delivery != null && ['picked_up', 'in_transit'].contains(o.delivery!.status)) ...[const SizedBox(height: 12), _mapOrNote(o.delivery!)],
                  if (o.status == 'booked' && o.delivery != null) ...[const SizedBox(height: 12), _timeline(o.delivery!)],
                  const SizedBox(height: 12),
                  _detailsCard(o),
                  if (o.refunds.isNotEmpty) ...[const SizedBox(height: 12), _refundsCard(o)],
                  if (o.cancellable) ...[
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: _cancelling ? null : _cancel,
                      style: OutlinedButton.styleFrom(foregroundColor: TColors.error, padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: Text(_cancelling ? 'Cancelling…' : 'Cancel delivery'),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
      ),
    );
  }

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Get.isDarkMode ? TColors.cardBackgroundDark : TColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Get.isDarkMode ? TColors.darkerGrey : TColors.borderSecondary),
        ),
        child: child,
      );

  Widget _statusCard(PackageOrder o) {
    final s = o.displayStatus;
    final bad = ['failed', 'payment_failed'].contains(s);
    final d = o.delivery;
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(packageStatusLabel(s), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: bad ? TColors.error : TColors.primary)),
      const SizedBox(height: 6),
      if (d?.dueAt != null && !o.isFinished) Text('Expected by ${_when(d!.dueAt!)}'),
      if (d?.receivedBy != null) Text('Received by ${d!.receivedBy}'),
      if (o.bookingError != null) Text(o.bookingError!),
      if (s == 'failed') const Text('The partner couldn’t complete it. Sarri Ride support will contact you about your package.'),
      if (s == 'pending_allocation') const Text('We’re matching your package with a delivery partner. This usually takes a few minutes.'),
    ]));
  }

  Widget _riderCard(PackageOrderRider r) => _card(Row(children: [
        const CircleAvatar(backgroundColor: TColors.primaryBackground, child: Icon(Icons.delivery_dining, color: TColors.primary)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (r.vehicle.isNotEmpty) Text(r.vehicle, style: const TextStyle(color: TColors.darkGrey, fontSize: 13)),
          ]),
        ),
        if (r.phone != null && r.phone!.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.call, color: TColors.primary),
            onPressed: () => launchUrl(Uri.parse('tel:${r.phone}')),
          ),
      ]));

  Widget _mapOrNote(PackageOrderDelivery d) {
    if (d.liveTracking == false || !d.hasLocation) {
      return _card(const Text('A live map isn’t available for this delivery. This page updates at each step.', style: TextStyle(color: TColors.darkGrey)));
    }
    final at = LatLng(d.lat!, d.lng!);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 220,
        child: GoogleMap(
          key: ValueKey('${d.lat},${d.lng}'),
          initialCameraPosition: CameraPosition(target: at, zoom: 15),
          markers: {Marker(markerId: const MarkerId('rider'), position: at, infoWindow: InfoWindow(title: 'Rider', snippet: d.locationAt != null ? 'Updated ${_when(d.locationAt!)}' : null))},
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
        ),
      ),
    );
  }

  Widget _timeline(PackageOrderDelivery d) {
    final at = {for (final h in d.history) h.status: h.at};
    final ended = ['failed', 'cancelled'].contains(d.status);
    final reached = _steps.indexOf(d.status);
    return _card(Column(
      children: _steps.map((step) {
        final i = _steps.indexOf(step);
        final done = at[step] != null || (!ended && i <= reached);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? TColors.primary : TColors.darkGrey, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(packageStatusLabel(step), style: TextStyle(fontWeight: done ? FontWeight.w600 : FontWeight.normal, color: done ? null : TColors.darkGrey)),
                if (at[step] != null) Text(_when(at[step]!), style: const TextStyle(fontSize: 12, color: TColors.darkGrey)),
              ]),
            ),
          ]),
        );
      }).toList(),
    ));
  }

  Widget _detailsCard(PackageOrder o) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _row('From', o.pickup.label),
        _row('To', o.dropoff.label),
        if (o.dropoff.contactName != null) _row('Receiver', '${o.dropoff.contactName} · ${o.dropoff.contactPhone ?? ''}'),
        if (o.description != null) _row('Package', o.description!),
        if (packageSpeedLabel(o.serviceLevel).isNotEmpty)
          _row('Speed', o.serviceLevel == 'economy' ? 'Economy (slower, cheaper)' : packageSpeedLabel(o.serviceLevel)),
        if (o.declaredValue != null) _row('Value', '₦${o.declaredValue!.toStringAsFixed(0)}'),
        _row(o.status == 'booked' ? 'Paid' : 'Price', '₦${o.amount.toStringAsFixed(0)}'),
      ]));

  Widget _refundsCard(PackageOrder o) => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Refunds', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        ...o.refunds.map((r) => Text('₦${r.amount.toStringAsFixed(0)}${r.reason != null ? ' · ${r.reason}' : ''}')),
        const SizedBox(height: 4),
        const Text('Refunds reach your card or account within a few working days.', style: TextStyle(fontSize: 12, color: TColors.darkGrey)),
      ]));

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: TColors.darkGrey))),
          Expanded(child: Text(value)),
        ]),
      );

  String _when(DateTime t) {
    final now = DateTime.now();
    final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (t.year == now.year && t.month == now.month && t.day == now.day) return 'today $hm';
    return '${t.day}/${t.month} $hm';
  }
}
