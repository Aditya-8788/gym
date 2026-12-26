/// App-wide configuration values.
///
/// Replace [razorpayKey] with your own Razorpay *test* key from
/// https://dashboard.razorpay.com/app/keys before trying a payment.
class AppConfig {
  AppConfig._();

  static const String appName = 'Gym Guide';
  static const String razorpayKey = 'rzp_test_YOUR_KEY';

  static bool get isRazorpayConfigured => !razorpayKey.contains('YOUR_KEY');

  /// Coupon codes accepted on the payment summary page (code -> % off).
  static const Map<String, int> coupons = {
    'FIT10': 10,
    'NEWUSER20': 20,
  };

  static const int defaultWeeklyGoal = 4;
}
