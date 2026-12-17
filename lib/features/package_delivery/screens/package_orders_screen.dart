import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:sarri_ride/core/services/http_service.dart';
import 'package:sarri_ride/features/package_delivery/models/package_order_model.dart';
import 'package:sarri_ride/features/package_delivery/screens/package_order_screen.dart';
import 'package:sarri_ride/features/package_delivery/services/package_delivery_service.dart';
import 'package:sarri_ride/utils/constants/colors.dart';

/// "My Packages": packages sent through the partner network.
class PackageOrdersScreen extends StatefulWidget {
  const PackageOrdersScreen({super.key});

  @override
  State<PackageOrdersScreen> createState() => _PackageOrdersScreenState();
}

class _PackageOrdersScreenState extends State<PackageOrdersScreen> {
  List<PackageOrder>? _orders;
  String? _error;

  PackageDeliveryService get _service =>
      Get.isRegistered<PackageDeliveryService>() ? PackageDeliveryService.instance : Get.put(PackageDeliveryService());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await _service.listNetworkOrders();
      if (mounted) {
        setState(() {
          _orders = list;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load your packages.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _orders;
    return Scaffold(
      appBar: AppBar(title: const Text('My Packages')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: list == null
            ? ListView(children: [
                const SizedBox(height: 120),
                Center(child: _error == null ? const CircularProgressIndicator(color: TColors.primary) : Text(_error!)),
              ])
            : list.isEmpty
                ? ListView(children: const [
                    SizedBox(height: 120),
                    Center(child: Text('Packages you send will show here.')),
                  ])
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final o = list[i];
                      final s = o.displayStatus;
                      final bad = ['failed', 'payment_failed'].contains(s);
                      return ListTile(
                        leading: const Icon(Icons.inventory_2_outlined, color: TColors.primary),
                        title: Text(o.dropoff.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          '${packageStatusLabel(s)}${o.description != null ? ' · ${o.description}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: bad ? TColors.error : null),
                        ),
                        trailing: Text('₦${o.amount.toStringAsFixed(0)}'),
                        onTap: () async {
                          await Get.to(() => PackageOrderScreen(orderId: o.id));
                          _load();
                        },
                      );
                    },
                  ),
      ),
    );
  }
}
