// Account deletion for customers and drivers (Google Play account deletion
// rule). Customers: Settings → Privacy & Security → Delete Account.
// Drivers: Profile → Delete account. The same can be done on the website at
// ApiConfig.deleteAccountWebUrl.

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:sarri_ride/config/api_config.dart';
import 'package:sarri_ride/core/services/http_service.dart';
import 'package:sarri_ride/core/services/websocket_service.dart';
import 'package:sarri_ride/features/authentication/screens/login/login_screen_getx.dart';
import 'package:sarri_ride/utils/constants/colors.dart';
import 'package:sarri_ride/utils/constants/sizes.dart';
import 'package:sarri_ride/utils/helpers/helper_functions.dart';

class AccountDeletion {
  AccountDeletion._();

  static final HttpService _http = HttpService.instance;

  static String _checkUrl(bool isDriver) => isDriver
      ? ApiConfig.driverDeleteAccountCheckEndpoint
      : ApiConfig.clientDeleteAccountCheckEndpoint;

  static String _deleteUrl(bool isDriver) => isDriver
      ? ApiConfig.driverDeleteAccountEndpoint
      : ApiConfig.clientDeleteAccountEndpoint;

  /// Runs the whole flow: checks nothing is still running, explains what
  /// happens, asks the person to type DELETE, deletes, and signs them out.
  static Future<void> start(BuildContext context, {required bool isDriver}) async {
    List<String> blockers;
    int recordsKeptYears = 6;
    try {
      _showLoading();
      final res = _http.handleResponse(await _http.get(_checkUrl(isDriver)));
      final data = (res['data'] as Map?) ?? {};
      blockers = List<String>.from(data['blockers'] ?? const []);
      recordsKeptYears = (data['recordsKeptYears'] as num?)?.toInt() ?? 6;
    } on ApiException catch (e) {
      _hideLoading();
      if (e.statusCode != 401) THelperFunctions.showSnackBar(e.message);
      return;
    } catch (_) {
      _hideLoading();
      THelperFunctions.showSnackBar('Could not reach Sarri Ride. Check your connection and try again.');
      return;
    }
    _hideLoading();
    if (!context.mounted) return;

    if (blockers.isNotEmpty) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("You can't delete your account yet"),
          content: Text(
            'You still have ${blockers.join(', ')}. Once that is sorted, try again.\n\n'
            'Need help? Email support@sarriride.com.ng.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      );
      return;
    }

    final reason = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ConfirmDialog(isDriver: isDriver, recordsKeptYears: recordsKeptYears),
    );
    if (reason == null) return; // cancelled

    try {
      _showLoading();
      _http.handleResponse(await _http.post(
        _deleteUrl(isDriver),
        body: {if (reason.isNotEmpty) 'reason': reason},
      ));
    } on ApiException catch (e) {
      _hideLoading();
      if (e.statusCode != 401) THelperFunctions.showSnackBar(e.message);
      return;
    } catch (_) {
      _hideLoading();
      THelperFunctions.showSnackBar('Could not reach Sarri Ride. Your account was not deleted. Try again.');
      return;
    }
    _hideLoading();
    await _signOutLocally();
    THelperFunctions.showSnackBar('Your Sarri Ride account has been deleted.');
  }

  static Future<void> _signOutLocally() async {
    try {
      WebSocketService.instance.disconnect();
    } catch (_) {}
    await _http.clearTokens();
    final storage = GetStorage();
    storage.remove('user_role');
    storage.remove('current_user_data');
    Get.offAll(() => const LoginScreenGetX());
  }

  static void _showLoading() {
    Get.dialog(
      const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
      barrierDismissible: false,
    );
  }

  static void _hideLoading() {
    if (Get.isDialogOpen ?? false) Get.back();
  }
}

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({required this.isDriver, required this.recordsKeptYears});

  final bool isDriver;
  final int recordsKeptYears;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  final _typed = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    _reason.dispose();
    super.dispose();
  }

  bool get _ready => _typed.text.trim().toUpperCase() == 'DELETE';

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: dark ? TColors.lightGrey : TColors.darkGrey,
        );
    final removed = widget.isDriver
        ? 'your name, email, phone number, photo, licence and vehicle documents, '
            'addresses, emergency contact and bank details'
        : 'your name, email, phone number, photo, saved places and saved cards';
    final kept = widget.isDriver
        ? 'Records of past trips, deliveries, earnings and payouts'
        : 'Records of past trips, deliveries and payments';

    return AlertDialog(
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This deletes your Sarri Ride account straight away. It can’t be undone.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: TSizes.spaceBtwItems),
            Text('We delete $removed.', style: muted),
            const SizedBox(height: TSizes.sm),
            Text(
              '$kept are kept for up to ${widget.recordsKeptYears} years for tax, accounting, '
              'fraud prevention and safety, no longer linked to your name, email or phone number.',
              style: muted,
            ),
            const SizedBox(height: TSizes.spaceBtwItems),
            TextField(
              controller: _reason,
              maxLength: 500,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Why are you leaving? (optional)',
              ),
            ),
            const SizedBox(height: TSizes.sm),
            TextField(
              controller: _typed,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _ready ? () => Navigator.pop(context, _reason.text.trim()) : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: TColors.error,
            foregroundColor: TColors.white,
          ),
          child: const Text('Delete account'),
        ),
      ],
    );
  }
}
