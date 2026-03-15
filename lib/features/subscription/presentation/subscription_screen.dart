import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../services/auth_service.dart';
import '../../../services/subscription_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../domain/subscription_model.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _isYearly = false;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final user = authService.currentUserModel;

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscription Plans'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCurrentPlanCard(user),
            const SizedBox(height: 32),
            _buildBillingToggle(),
            const SizedBox(height: 24),
            _buildPlansList(user),
            const SizedBox(height: 32),
            _buildFeaturesComparison(),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentPlanCard(user) {
    final planInfo = user.subscriptionInfo;
    final isExpired = user.isSubscriptionExpired;

    return Card(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              _getPlanColor(user.subscription),
              _getPlanColor(user.subscription).withValues(alpha: 0.7),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getPlanIcon(user.subscription),
                  color: Colors.white,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current Plan',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        planInfo.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isExpired)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'EXPIRED',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (user.subscriptionEndDate != null) ...[
              Text(
                isExpired
                    ? 'Expired on ${DateFormat('MMM d, yyyy').format(user.subscriptionEndDate!)}'
                    : 'Valid until ${DateFormat('MMM d, yyyy').format(user.subscriptionEndDate!)}',
                style: TextStyle(
                  color: isExpired ? Colors.red.shade100 : Colors.white70,
                  fontSize: 14,
                ),
              ),
            ] else if (user.subscriptionPlan == 'free') ...[
              const Text(
                'Free forever - No expiration',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildFeatureBadge('${planInfo.features.maxWorkers == -1 ? "Unlimited" : planInfo.features.maxWorkers} Workers'),
                _buildFeatureBadge('${planInfo.features.maxTasks == -1 ? "Unlimited" : planInfo.features.maxTasks} Tasks'),
                if (planInfo.features.advancedReports) _buildFeatureBadge('Advanced Reports'),
                if (planInfo.features.prioritySupport) _buildFeatureBadge('Priority Support'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildBillingToggle() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildToggleButton('Monthly', !_isYearly, () {
              setState(() => _isYearly = false);
            }),
            _buildToggleButton('Yearly (Save 17%)', _isYearly, () {
              setState(() => _isYearly = true);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleButton(String text, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildPlansList(user) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 800;
        final plans = SubscriptionPlanInfo.allPlans;

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: plans.map((plan) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _buildPlanCard(plan, user),
                ),
              );
            }).toList(),
          );
        }

        return Column(
          children: plans.map((plan) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildPlanCard(plan, user),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildPlanCard(SubscriptionPlanInfo planInfo, user) {
    final isCurrentPlan = user.subscriptionPlan == planInfo.plan.name;
    final price = _isYearly ? planInfo.yearlyPrice : planInfo.monthlyPrice;
    final isPopular = planInfo.plan == SubscriptionPlan.pro;

    return Card(
      elevation: isPopular ? 8 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isPopular
            ? BorderSide(color: AppTheme.primaryColor, width: 2)
            : BorderSide.none,
      ),
      child: Column(
        children: [
          if (isPopular)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
              child: const Text(
                'MOST POPULAR',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _getPlanIcon(planInfo.plan),
                      color: _getPlanColor(planInfo.plan),
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      planInfo.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  planInfo.description,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price == 0 ? 'Free' : '₹${price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (price > 0) ...[
                      const SizedBox(width: 4),
                      Text(
                        _isYearly ? '/year' : '/month',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                ...planInfo.highlights.map((highlight) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: AppTheme.successColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            highlight,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: isCurrentPlan
                      ? OutlinedButton(
                          onPressed: null,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Current Plan'),
                        )
                      : ElevatedButton(
                          onPressed: _isLoading
                              ? null
                              : () => _upgradePlan(planInfo),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _getPlanColor(planInfo.plan),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  planInfo.plan == SubscriptionPlan.free
                                      ? 'Downgrade'
                                      : 'Upgrade',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesComparison() {
    final features = [
      ('Workers Limit', ['5', '15', '50', 'Unlimited']),
      ('Tasks Limit', ['50', '200', '1000', 'Unlimited']),
      ('File Attachments', ['No', 'Yes', 'Yes', 'Yes']),
      ('Export Data', ['No', 'Yes', 'Yes', 'Yes']),
      ('Bulk Task Assignment', ['No', 'Yes', 'Yes', 'Yes']),
      ('Advanced Reports', ['No', 'No', 'Yes', 'Yes']),
      ('Priority Support', ['No', 'No', 'Yes', 'Yes']),
      ('Custom Branding', ['No', 'No', 'No', 'Yes']),
      ('API Access', ['No', 'No', 'No', 'Yes']),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Feature Comparison',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Feature', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Free', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Basic', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Pro', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Enterprise', style: TextStyle(fontWeight: FontWeight.bold))),
                ],
                rows: features.map((feature) {
                  return DataRow(
                    cells: [
                      DataCell(Text(feature.$1)),
                      ...feature.$2.map((value) {
                        final isYes = value == 'Yes';
                        final isNo = value == 'No';
                        return DataCell(
                          isYes
                              ? Icon(Icons.check_circle, color: AppTheme.successColor, size: 20)
                              : isNo
                                  ? Icon(Icons.cancel, color: Colors.grey.shade400, size: 20)
                                  : Text(value),
                        );
                      }),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getPlanColor(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.free:
        return Colors.grey;
      case SubscriptionPlan.basic:
        return Colors.blue;
      case SubscriptionPlan.pro:
        return AppTheme.primaryColor;
      case SubscriptionPlan.enterprise:
        return Colors.purple;
    }
  }

  IconData _getPlanIcon(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.free:
        return Icons.card_giftcard;
      case SubscriptionPlan.basic:
        return Icons.star_outline;
      case SubscriptionPlan.pro:
        return Icons.star;
      case SubscriptionPlan.enterprise:
        return Icons.diamond;
    }
  }

  Future<void> _upgradePlan(SubscriptionPlanInfo planInfo) async {
    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: planInfo.plan == SubscriptionPlan.free ? 'Downgrade Plan' : 'Upgrade Plan',
      message: planInfo.plan == SubscriptionPlan.free
          ? 'Are you sure you want to downgrade to the Free plan? You will lose access to premium features.'
          : 'Upgrade to ${planInfo.name} plan for ₹${_isYearly ? planInfo.yearlyPrice : planInfo.monthlyPrice}${_isYearly ? "/year" : "/month"}?',
      confirmText: planInfo.plan == SubscriptionPlan.free ? 'Downgrade' : 'Upgrade',
      confirmColor: planInfo.plan == SubscriptionPlan.free ? Colors.orange : AppTheme.primaryColor,
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    try {
      final authService = context.read<AuthService>();
      final subscriptionService = context.read<SubscriptionService>();
      final user = authService.currentUserModel!;

      final price = _isYearly ? planInfo.yearlyPrice : planInfo.monthlyPrice;

      final success = await subscriptionService.upgradePlan(
        adminId: user.uid,
        newPlan: planInfo.plan,
        isYearly: _isYearly,
        amountPaid: price,
        transactionId: 'TXN_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (success && mounted) {
        await authService.refreshUserData();
        UiHelpers.showSnackBar(
          context,
          planInfo.plan == SubscriptionPlan.free
              ? 'Downgraded to Free plan'
              : 'Successfully upgraded to ${planInfo.name}!',
        );
      } else if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to update subscription', isError: true);
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Error: $e', isError: true);
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}
