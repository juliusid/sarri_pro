import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  // Base URLs for different environments
  static String get apiKey =>
      dotenv.env['API_KEY'] ?? "the_sarriride_2025@development_Backend";
  static String get _devBaseUrl =>
      dotenv.env['DEV_BASE_URL'] ??
      (throw StateError('DEV_BASE_URL is not set in .env'));
  static String get _stagingBaseUrl =>
      dotenv.env['STAGING_BASE_URL'] ??
      (throw StateError('STAGING_BASE_URL is not set in .env'));
  static String get _prodBaseUrl =>
      dotenv.env['PROD_BASE_URL'] ??
      (throw StateError('PROD_BASE_URL is not set in .env'));

  // Timeouts
  static const Duration _connectionTimeout = Duration(seconds: 30);
  static const Duration _receiveTimeout = Duration(seconds: 30);

  // Headers
  static final Map<String, String> _defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'User-Agent': 'SarriRide/1.0.0',
    'x-api-key': apiKey,
  };

  // Get base URL based on environment
  static String get baseUrl {
    // TODO: Replace this with proper environment detection
    // For now, using dev. You can use build flavors or environment variables
    const bool isProduction = bool.fromEnvironment('dart.vm.product');
    const bool isStaging = bool.fromEnvironment('dart.vm.staging');

    if (isProduction) {
      return _prodBaseUrl;
    } else if (isStaging) {
      return _stagingBaseUrl;
    } else {
      return _devBaseUrl;
    }
  }

  static String get isProductionUrl {
    if (baseUrl == 'https://apiv1.sarriride.com' ||
        baseUrl == 'http://143.198.181.152') {
      print(
        "___________________________________________ PRODUCTION __________________________________________________________",
      );
    } else if (baseUrl == 'https://sarriride.onrender.com') {
      print(
        "___________________________________________ STAGING __________________________________________________________",
      );
    } else {
      print(
        "___________________________________________ DEVELOPMENT __________________________________________________________",
      );
    }
    return baseUrl;
  }

  // Get connection timeout
  static Duration get connectionTimeout => _connectionTimeout;

  // Get receive timeout
  static Duration get receiveTimeout => _receiveTimeout;

  // Get default headers
  static Map<String, String> get defaultHeaders => Map.from(_defaultHeaders);

  /// Returns the base URL for the WebSocket connection.
  static String get webSocketUrl => baseUrl;

  // Auth endpoints
  static String get loginEndpoint => '$baseUrl/auth/client/login';
  static String get signupEndpoint => '$baseUrl/auth/client/register';
  // Removed verifyEndpoint as verifyOtpEndpoint covers it
  static String get googleAuthEndpoint =>
      '$baseUrl/client/google'; // Assuming correct path
  static String get appleAuthEndpoint => '$baseUrl/auth/client/apple';
  static String get socialLoginEndpoint => '$baseUrl/auth/social/login';
  static String get logoutEndpoint =>
      '$baseUrl/auth/logout'; // Assuming correct path

  // -- UNIFIED REGISTRATION ENDPOINTS --
  static String get verifyUserEmailEndpoint =>
      '$baseUrl/auth/user/verifyUserEmail';
  static String get verifyOtpEndpoint => '$baseUrl/auth/user/verify-otp';
  static String get reconnectEndpoint => '$baseUrl/reconnect/reconnectToTrip';
  static String get getActiveTripEndpoint => '$baseUrl/reconnect/activeTrip';
  static String get sendPhoneOtpEndpoint =>
      '$baseUrl/phonenumber/send-OTP-phonenumber';
  static String get verifyPhoneOtpEndpoint =>
      '$baseUrl/phonenumber/verify-OTP-phonenumber';
  static String get resendPhoneOtpEndpoint =>
      '$baseUrl/phonenumber/resend-OTP-phonenumber';
  static String getChatMessagesEndpoint(String chatId) =>
      '$baseUrl/chatRoutes/chat/$chatId/messages';
  static String get sendChatEndpoint => '$baseUrl/chatRoutes/chat/message';

  static String sendMessageEndpoint(String emergencyId) =>
      '$baseUrl/emergency/$emergencyId/messages';
  // Call Endpoints
  static String get initiateCallEndpoint => '$baseUrl/call/initiate';
  static String get acceptCallEndpoint => '$baseUrl/call/answer';
  static String get rejectCallEndpoint => '$baseUrl/call/reject';
  static String get endCallEndpoint => '$baseUrl/call/end';
  static String getCallHistoryEndpoint(String tripId) =>
      '$baseUrl/call/history/$tripId'; // Added
  static String get createEmergency => '$baseUrl/emergency/create-emergency';
  static String getEmergencyDetailsEndpoint(String emergencyId) =>
      '$baseUrl/emergency/$emergencyId';
  static String get publicSettingsEndpoint => '$baseUrl/super-setting/public';

  // --- REFRESH TOKEN ENDPOINTS (FROM USER) ---
  static String get clientRefreshEndpoint =>
      '$baseUrl/auth/client/refresh-Token'; // Corrected path
  static String get driverRefreshEndpoint =>
      '$baseUrl/driverAuth/driver/refresh-token'; // Corrected path
  // --- END REFRESH ENDPOINTS ---

  // Driver Endpoints
  static String get driverRegisterEndpoint =>
      '$baseUrl/driverAuth/driver/register';
  static String get driverEmailSignupEndpoint =>
      '$baseUrl/driverAuth/driver/signup-email';
  static String get driverLoginEndpoint => '$baseUrl/driverAuth/driver/login';
  static String get driverGoogleAuthEndpoint =>
      '$baseUrl/driverAuth/driver/google';
  static String get driverSavePhoneEndpoint =>
      '$baseUrl/driverAuth/driver/save-phone';
  static String get driverProfileEndpoint =>
      '$baseUrl/driverRides/driver/profile'; // Added profile endpoint
  static String get driverStatusEndpoint => '$baseUrl/driverRides/getStatus';
  static String get startBreakEndpoint => '$baseUrl/driverRides/break/start';
  static String get endBreakEndpoint => '$baseUrl/driverRides/break/end';
  static String get acceptRideEndpoint => '$baseUrl/driverRides/acceptRide';
  static String get startTripEndpoint => '$baseUrl/driverRides/startTrip';
  static String get endTripEndpoint => '$baseUrl/driverRides/endTrip';
  static String get driverUpdateBankEndpoint =>
      '$baseUrl/driverAuth/driver/updateBankdetails';
  static String get driverBankListEndpoint =>
      '$baseUrl/driverAuth/driver/banklist';
  static String get driverResolveBankEndpoint =>
      '$baseUrl/driverAuth/driver/resolve-bank';
  static String get driverTripHistoryEndpoint =>
      '$baseUrl/driverRides/driverTripHistory';
  // Driver Payment & Wallet Endpoints
  static String get cashPaymentConfirmEndpoint =>
      '$baseUrl/payment/cash/confirm';
  static String get initiateCashPaymentEndpoint =>
      '$baseUrl/payment/trip/cash/initialize';
  static String get driverDebtStatusEndpoint => '$baseUrl/payment/debt/status';
  static String get driverPayDebtEndpoint => '$baseUrl/payment/debt/pay';
  static String get driverWalletBalanceEndpoint =>
      '$baseUrl/payment/wallet/balance';
  static String get driverWalletTransactionsEndpoint =>
      '$baseUrl/payment/wallet/transactions';
  static String get driverWalletWithdrawEndpoint =>
      '$baseUrl/payment/wallet/withdraw';
  static String get driverWalletPendingEarningsEndpoint =>
      '$baseUrl/payment/wallet/pending-earnings';
  static String get driverWalletStatisticsEndpoint =>
      '$baseUrl/payment/wallet/statistics';
  static String get driverWalletVerifyBankEndpoint =>
      '$baseUrl/payment/wallet/verify-bank';
  static String get driverWalletWithdrawalsEndpoint =>
      '$baseUrl/payment/wallet/withdrawals';
  // static String get driverUploadImagesEndpoint => '$baseUrl/driverAuth/driver/upload-images'; // Confirm path
  static String get driverUploadImagesEndpoint =>
      '$baseUrl/driverAuth/driver/upload-images';

  // Password Reset Endpoints
  static String get forgotPasswordEndpoint =>
      '$baseUrl/auth/user/forgot-password';
  static String get resetPasswordEndpoint =>
      '$baseUrl/auth/user/reset-password';

  // Client Ride Endpoints
  static String get calculatePriceEndpoint =>
      '$baseUrl/clientRide/calculate-price';
  static String get bookRideEndpoint => '$baseUrl/clientRide/bookRide';
  static String get checkAvailableDriversEndpoint =>
      '$baseUrl/clientRide/checkingAvailableDrivers';
  static String get cancelRideEndpoint => '$baseUrl/clientRide/cancel-ride';
  static String get checkRideStatusEndpoint =>
      '$baseUrl/clientRide/checkRideStatus';
  static String get validatePromoCodeEndpoint =>
      '$baseUrl/clientRide/promo/validate';
  static String get activeEventsEndpoint =>
      '$baseUrl/clientRide/events/active';

  // Client endpoints
  static String get clientProfileEndpoint => '$baseUrl/auth/client/profile';

  // Account deletion (Google Play rule). Customers and drivers.
  static String get clientDeleteAccountEndpoint =>
      '$baseUrl/auth/client/delete-account';
  static String get clientDeleteAccountCheckEndpoint =>
      '$baseUrl/auth/client/delete-account/check';
  static String get driverDeleteAccountEndpoint =>
      '$baseUrl/driverAuth/driver/delete-account';
  static String get driverDeleteAccountCheckEndpoint =>
      '$baseUrl/driverAuth/driver/delete-account/check';
  static const String deleteAccountWebUrl =
      'https://sarriride.com/delete-account';
  static const String privacyPolicyUrl = 'https://sarriride.com/privacy-policy';
  // Live trip sharing page (sarri-landing /share). Opens the app if installed.
  static const String shareWebBaseUrl = 'https://sarriride.com/share';
  static String get updateProfilePictureEndpoint =>
      '$baseUrl/auth/client/update-profilePicture';
  static String get clientTripHistoryEndpoint =>
      '$baseUrl/clientRide/client/triphistory';
  static String get savePlaceEndpoint => '$baseUrl/saved/save-place';
  static String get getPlacesEndpoint => '$baseUrl/saved/get-place';
  static String updatePlaceEndpoint(String id) => '$baseUrl/saved/$id';
  static String deletePlaceEndpoint(String id) => '$baseUrl/saved/$id';

  static String get shareLink => '$baseUrl/sharelocation/createSharelink';

  // Payment Endpoints
  static String get addPaymentCardEndpoint => '$baseUrl/payment/card/add';
  static String get listPaymentCardsEndpoint => '$baseUrl/payment/cards';
  static String get initiateTripPaymentEndpoint => '$baseUrl/payment/trip/init';
  static String get tripPaymentStatusEndpoint => '$baseUrl/payment/trip-status';
  static String get switchPaymentMethodEndpoint =>
      '$baseUrl/payment/switch-method';
  // Note: The callback endpoints are for backend/webview use, not direct app calls.

  // Rating Endpoints
  static String get rateDriverEndpoint => '$baseUrl/rating/rate-driver';
  static String updateRatingEndpoint(String ratingId) =>
      '$baseUrl/rating/update-rating/$ratingId';
  static String getTripRatingEndpoint(String tripId) =>
      '$baseUrl/rating/trip/$tripId';
  static String get clientRatingsEndpoint =>
      '$baseUrl/rating/my-ratings'; // Assuming "fair" was a typo for "rating" or "for"
  static String deleteRatingEndpoint(String ratingId) =>
      '$baseUrl/rating/$ratingId';
  static String get driverRatingsEndpoint =>
      '$baseUrl/rating/my-driver-ratings';

  // Package Delivery Endpoints
  static String get packageDeliveryUpdateLocationEndpoint =>
      '$baseUrl/package_delivery/update-location';
  static String get packageDeliveryCancelEndpoint =>
      '$baseUrl/package_delivery/cancel-delivery-request';
  static String get packageDeliveryBookEndpoint =>
      '$baseUrl/package_delivery/book-package-delivery';
  static String get packageDeliveryAcceptEndpoint =>
      '$baseUrl/package_delivery/accept-delivery-request';
  static String get packageDeliveryRejectEndpoint =>
      '$baseUrl/package_delivery/reject-delivery-request';
  static String get packageDeliveryStartTripEndpoint =>
      '$baseUrl/package_delivery/start-delivery-trip';
  static String get packageDeliveryArriveAtDropoffEndpoint =>
      '$baseUrl/package_delivery/arrive-at-dropoff';
  static String get packageDeliveryConfirmPickupEndpoint =>
      '$baseUrl/package_delivery/confirm-pickup';
  static String get packageDeliveryConfirmDeliveryWithCodeEndpoint =>
      '$baseUrl/package_delivery/confirm-deliveryWithCode';
  static String get packageDeliveryConfirmDeliveryBySenderEndpoint =>
      '$baseUrl/package_delivery/confirm-delivery-by-sender';
  static String get packageDeliveryRaiseDisputeEndpoint =>
      '$baseUrl/package_delivery/raise-dispute';
  static String get packageDeliveryResolveDisputeEndpoint =>
      '$baseUrl/package_delivery/resolve-dispute';

  // Package Payment Endpoints
  static String get packagePaymentInitEndpoint =>
      '$baseUrl/package_payment/Package_trip/init';
  static String get packagePaymentSwitchMethodEndpoint =>
      '$baseUrl/package_payment/Package_trip/switch-method';
  static String get packagePaymentCashConfirmEndpoint =>
      '$baseUrl/package_payment/Package_cash/confirm';
  static String get packagePaymentDebtStatusEndpoint =>
      '$baseUrl/package_payment/Package_debt/status';
  static String get packagePaymentPayDebtEndpoint =>
      '$baseUrl/package_payment/Package_debt/pay';
  static String get packagePaymentPreviewEndpoint =>
      '$baseUrl/package_payment/Package_payment/preview';

  // Package Delivery Price Check
  static String get packageDeliveryPriceCheckEndpoint =>
      '$baseUrl/package_delivery/PackageDelivery-price-check';

  // Packages through the logistics partner network (pay when booking)
  static String get packageNetworkQuotesEndpoint =>
      '$baseUrl/package_delivery/network/quotes';
  static String get packageNetworkOrdersEndpoint =>
      '$baseUrl/package_delivery/network/orders';
  static String packageNetworkOrderEndpoint(String orderId) =>
      '$baseUrl/package_delivery/network/orders/$orderId';
  static String packageNetworkVerifyPaymentEndpoint(String orderId) =>
      '$baseUrl/package_delivery/network/orders/$orderId/verify-payment';
  static String packageNetworkCancelEndpoint(String orderId) =>
      '$baseUrl/package_delivery/network/orders/$orderId/cancel';

  // ── Referral Endpoints ────────────────────────────────────────────────────
  /// Get or create the logged-in user's referral profile
  static String get referralProfileEndpoint => '$baseUrl/referral/profile';

  /// Get full referral stats (points, history, tier)
  static String get referralStatsEndpoint => '$baseUrl/referral/stats';

  /// Apply a referral code after signup
  static String get referralApplyEndpoint => '$baseUrl/referral/apply';

  /// Validate a referral code (public — no auth needed)
  static String get referralValidateEndpoint => '$baseUrl/referral/validate';

  /// Calculate how much of a trip price can be covered by points
  static String get referralCalculateDiscountEndpoint =>
      '$baseUrl/referral/calculate-discount';
}

