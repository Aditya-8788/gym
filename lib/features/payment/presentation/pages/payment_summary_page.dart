import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:gym/core/config/app_config.dart';
import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/features/membership/presentation/bloc/active_membership_cubit.dart';
import 'package:gym/features/payment/data/services/rezorpay_service.dart';

import '../../../membership/domain/entities/membership_plan.dart';
import '../bloc/payment_bloc.dart';
import '../bloc/payment_event.dart';
import '../bloc/payment_state.dart';

class PaymentSummaryPage extends StatefulWidget {
  final MembershipPlan plan;

  const PaymentSummaryPage({
    super.key,
    required this.plan,
  });

  @override
  State<PaymentSummaryPage> createState() => _PaymentSummaryPageState();
}

class _PaymentSummaryPageState extends State<PaymentSummaryPage> {
  final RazorpayService _razorpay = RazorpayService();
  final TextEditingController _couponController = TextEditingController();

  bool agree = false;
  String? _appliedCoupon;
  int _discountPercent = 0;
  String? _couponError;

  int get _discount => (widget.plan.price * _discountPercent / 100).round();
  int get _total => widget.plan.price - _discount;

  @override
  void initState() {
    super.initState();
    context.read<PaymentBloc>().add(PaymentReset());
    _razorpay.initialize(
      onSuccess: (response) {
        final user = FirebaseAuth.instance.currentUser;
        context.read<PaymentBloc>().add(
              PaymentSucceeded(
                paymentId: response.paymentId ?? 'unknown',
                userId: user?.uid ?? '',
                planId: widget.plan.id,
                planName: widget.plan.name,
                amount: _total,
                durationDays: widget.plan.duration,
              ),
            );
      },
      onFailure: (response) {
        context.read<PaymentBloc>().add(
              PaymentFailed(response.message ?? "Payment cancelled"),
            );
      },
      onExternalWallet: (response) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Opening ${response.walletName}...")),
        );
      },
    );
  }

  void _applyCoupon() {
    FocusScope.of(context).unfocus();
    final code = _couponController.text.trim().toUpperCase();
    final percent = AppConfig.coupons[code];
    setState(() {
      if (percent == null) {
        _couponError = code.isEmpty ? "Enter a code" : "Invalid coupon code";
        _appliedCoupon = null;
        _discountPercent = 0;
      } else {
        _couponError = null;
        _appliedCoupon = code;
        _discountPercent = percent;
      }
    });
  }

  void _removeCoupon() {
    setState(() {
      _couponController.clear();
      _appliedCoupon = null;
      _discountPercent = 0;
      _couponError = null;
    });
  }

  void _pay() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please log in again to continue")),
      );
      return;
    }
    if (!AppConfig.isRazorpayConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Add your Razorpay test key in lib/core/config/app_config.dart",
          ),
        ),
      );
      return;
    }
    context.read<PaymentBloc>().add(PaymentStarted());
    try {
      _razorpay.openCheckout(
        key: AppConfig.razorpayKey,
        amount: _total * 100, // paise
        name: AppConfig.appName,
        description: "${widget.plan.name} Membership",
        email: user.email ?? "",
        contact: "",
      );
    } catch (e) {
      context.read<PaymentBloc>().add(PaymentFailed(e.toString()));
    }
  }

  Future<void> _showSuccess(String paymentId) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (context, v, child) =>
                  Transform.scale(scale: v, child: child),
              child: const CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xff2EB872),
                child: Icon(Icons.check, color: Colors.white, size: 50),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              "Payment successful!",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Your ${widget.plan.name} membership is now active.",
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              "Payment ID: $paymentId",
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Done"),
            ),
          ),
        ],
      ),
    );
    if (!mounted) return;
    context.read<ActiveMembershipCubit>().load();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    _razorpay.dispose();
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;

    return BlocListener<PaymentBloc, PaymentState>(
      listener: (context, state) {
        if (state is PaymentSuccess) {
          _showSuccess(state.paymentId);
        } else if (state is PaymentFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xffE5383B),
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text("Payment Summary")),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              elevation: 5,
              shadowColor: AppColors.primary.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.workspace_premium,
                      size: 60,
                      color: Colors.orange,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      plan.name,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text("${plan.duration} Days"),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              "Included Features",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...plan.features.map(
              (f) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: Text(f),
              ),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _appliedCoupon == null
                  ? TextField(
                      key: const ValueKey('coupon-input'),
                      controller: _couponController,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _applyCoupon(),
                      decoration: InputDecoration(
                        hintText: "Enter Coupon Code (try FIT10)",
                        errorText: _couponError,
                        prefixIcon: const Icon(Icons.discount),
                        suffixIcon: TextButton(
                          onPressed: _applyCoupon,
                          child: const Text("Apply"),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                  : Container(
                      key: const ValueKey('coupon-applied'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffEFFAF3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xff2EB872)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.celebration,
                            color: Color(0xff2EB872),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "$_appliedCoupon applied · $_discountPercent% off",
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _removeCoupon,
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            _priceRow("Membership Fee", "₹${plan.price}"),
            _priceRow("Discount", "-₹$_discount",
                color: _discount > 0 ? const Color(0xff2EB872) : null),
            _priceRow("GST", "Included"),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Total",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: _total.toDouble()),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      "₹${v.round()}",
                      style: const TextStyle(
                        fontSize: 24,
                        color: Colors.deepOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            CheckboxListTile(
              value: agree,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primary,
              onChanged: (value) => setState(() => agree = value ?? false),
              title: const Text("I agree to Terms & Conditions"),
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock, color: Colors.green, size: 18),
                SizedBox(width: 8),
                Text(
                  "100% Secure Payment via Razorpay",
                  style: TextStyle(color: Colors.green),
                ),
              ],
            ),
            const SizedBox(height: 12),
            BlocBuilder<PaymentBloc, PaymentState>(
              builder: (context, state) {
                final loading = state is PaymentLoading;
                return SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: agree && !loading ? _pay : null,
                    child: loading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            "Pay ₹$_total",
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String title, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 16)),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: color,
              fontWeight: color != null ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
