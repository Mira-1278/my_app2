import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/app_state.dart';
import 'main_navigation_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  bool _isRedeeming = false;
  final Map<String, bool> _claimingTargetIds = {};

  static const String _companyName = 'أحمد عبده للتوزيع';
  static const Color _primaryColor = Color(0xFF1E6F5C);
  static const Color _goldColor = Color(0xFFFFA726);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      await Future.wait([
        appState.fetchWallet(),
        appState.fetchUserTargets(),
        appState.fetchUserMonthlyTargets(),
      ]);
    } catch (e) {
      debugPrint('WalletScreen load error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Calculate achieved rewards from targets ──────────────────────────
  List<Map<String, dynamic>> get _achievedRewards {
    final List<Map<String, dynamic>> rewards = [];

    // من /api/user-targets - اللي فيها current_amount للمستخدم
    for (final t in appState.userTargets) {
      if (t is! Map) continue;
      final targetAmount = double.tryParse(
              t['goal']?.toString() ?? t['target_amount']?.toString() ?? '0') ?? 0;
      final rewardPoints = double.tryParse(
              t['points']?.toString() ?? t['reward_amount']?.toString() ?? '0') ?? 0;
      final currentAmount = double.tryParse(
              t['current_amount']?.toString() ?? '0') ?? 0;
      final isRewarded =
          t['is_rewarded'] == true || t['is_rewarded'] == 1 || t['is_rewarded'] == '1';
      if (targetAmount > 0 && (currentAmount >= targetAmount || isRewarded) && rewardPoints > 0) {
        rewards.add({
          'type': 'target',
          'label': 'مكافأة هدف: ${targetAmount.toStringAsFixed(0)} جنيه مشتريات',
          'amount': rewardPoints,
          'isMonthly': false,
          'isUsed': isRewarded,
          'id': t['id']?.toString() ?? '',
        });
      }
    }

    // من /api/user-monthly-targets - الأهداف الشهرية للمستخدم
    for (final t in appState.userMonthlyTargets) {
      if (t is! Map) continue;
      final targetAmount = double.tryParse(
              t['goal']?.toString() ?? t['target_amount']?.toString() ?? '0') ?? 0;
      final rewardPoints = double.tryParse(
              t['points']?.toString() ?? t['reward_amount']?.toString() ?? '0') ?? 0;
      final currentAmount = double.tryParse(
              t['current_amount']?.toString() ?? '0') ?? appState.totalOrdersPriceInCurrentMonth;
      final isRewarded =
          t['is_rewarded'] == true || t['is_rewarded'] == 1 || t['is_rewarded'] == '1';
      if (targetAmount > 0 && (currentAmount >= targetAmount || isRewarded) && rewardPoints > 0) {
        rewards.add({
          'type': 'target',
          'label': 'مكافأة شهرية: ${targetAmount.toStringAsFixed(0)} جنيه مشتريات',
          'amount': rewardPoints,
          'isMonthly': true,
          'isUsed': isRewarded,
          'id': t['id']?.toString() ?? '',
        });
      }
    }

    // Also add API wallet transactions with type=credit as rewards
    for (final t in appState.walletTransactions) {
      if (t is! Map) continue;
      if ((t['type']?.toString() ?? '') == 'credit') {
        final amount = double.tryParse(t['amount']?.toString() ?? '0') ?? 0;
        final note = t['note']?.toString() ?? t['description']?.toString() ?? 'مكافأة';
        rewards.add({
          'type': 'transaction',
          'label': note,
          'amount': amount,
          'isMonthly': false,
          'isUsed': false,
          'date': t['created_at']?.toString() ?? '',
          'id': t['id']?.toString() ?? '',
        });
      }
    }

    return rewards;
  }

  double get _totalAvailableRewards {
    return appState.walletBalance;
  }

  // ── Redeem reward dialog ──────────────────────────────────────────────────
  void _showRedeemDialog(BuildContext context) {
    final balance = _totalAvailableRewards;
    if (balance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('لا يوجد رصيد متاح للاستخدام حالياً'),
          backgroundColor: Colors.grey.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFA726), Color(0xFFFF6F00)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _goldColor.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.redeem, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 16),
                const Text(
                  'آلية استخدام المكافأة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 8),
                Text(
                  'رصيدك المتاح',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FFF9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _primaryColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    '${balance.toStringAsFixed(0)} جنيه',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'يمكنك الآن استخدام رصيد محفظتك كخصم مباشر عند إتمام أي طلب من صفحة الدفع.',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade800, height: 1.5, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('إغلاق'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (context) => MainNavigationScreen(initialTab: 0)),
                            (route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('تسوق الآن', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _primaryColor))
            : Column(
                children: [
                  // ── Header ─────────────────────────────────────────────
                  _buildHeader(context),

                  // ── TabBar ─────────────────────────────────────────────
                  Container(
                    color: Colors.white,
                    child: TabBar(
                      controller: _tabController,
                      labelColor: _primaryColor,
                      unselectedLabelColor: Colors.grey.shade500,
                      indicatorColor: _primaryColor,
                      indicatorWeight: 3,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      unselectedLabelStyle: const TextStyle(fontSize: 12),
                      tabs: const [
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.stars_outlined, size: 15),
                              SizedBox(width: 4),
                              Text('أهدافك'),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.card_giftcard_outlined, size: 15),
                              SizedBox(width: 4),
                              Text('مكافآتك'),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.calendar_month_outlined, size: 15),
                              SizedBox(width: 4),
                              Flexible(child: Text('الشهرية', overflow: TextOverflow.ellipsis)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFEEEEEE)),

                  // ── Tab Views ──────────────────────────────────────────
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildGoalsTab(),
                        _buildRewardsTab(context),
                        _buildMonthlyGoalsTab(context),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final balance = appState.walletBalance;
        return Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 16,
            bottom: 20,
            left: 20,
            right: 20,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E6F5C), Color(0xFF29977E), Color(0xFF1A8A6A)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: Column(
            children: [
              // Company name
              Text(
                _companyName,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'محفظتي',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Balance card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    // Gift icon
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: _goldColor,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.card_giftcard_outlined, color: Colors.white, size: 28),
                          Positioned(
                            bottom: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: _primaryColor,
                                shape: BoxShape.circle,
                              ),
                              child: const Text('%',
                                  style: TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Balance info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'إجمالي مكافآتك المتاحة',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${balance.toStringAsFixed(2)} ج.م',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Redeem button
                    GestureDetector(
                      onTap: () => _showRedeemDialog(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: balance > 0 ? _goldColor : Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: balance > 0
                              ? [
                                  BoxShadow(
                                    color: _goldColor.withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  )
                                ]
                              : [],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.redeem, color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              _isRedeeming ? '...' : 'استخدام',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Tab 1: أهدافك ───────────────────────────────────────────────────────
  Widget _buildGoalsTab() {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        // من /api/user-targets - اللي فيها current_amount للمستخدم
        List<dynamic> goals = appState.userTargets.where((t) => t is Map).toList();
        
        // Fallback: use all targets from /api/targets if user-targets is empty
        if (goals.isEmpty) {
          goals = appState.targets.where((t) => t is Map).toList();
        }

        return RefreshIndicator(
          color: _primaryColor,
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoBox(
                  'اكسب مبالغ مالية وخصومات من $_companyName عند تحقيق فواتيرك للأهداف التالية',
                ),
                const SizedBox(height: 16),
                if (goals.isEmpty)
                  ..._defaultGoalCards()
                else
                  ...goals.map((t) => _buildTargetCard(t, onAchieved: () {
                    _tabController.animateTo(1);
                  })),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Tab 2: مكافآتك ──────────────────────────────────────────────────────────
  Widget _buildRewardsTab(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final rewards = _achievedRewards;

        return RefreshIndicator(
          color: _primaryColor,
          onRefresh: _loadData,
          child: rewards.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    const SizedBox(height: 40),
                    Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.card_giftcard_outlined,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'لا توجد مكافآت حتى الآن',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              'حقق أهدافك الشهرية والسنوية لتكسب مكافآت مالية فورية من $_companyName!',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade500,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Go to goals button
                          OutlinedButton.icon(
                            onPressed: () => _tabController.animateTo(0),
                            icon: const Icon(Icons.stars_outlined),
                            label: const Text('اعرض أهدافك'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _primaryColor,
                              side: const BorderSide(color: _primaryColor),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Balance summary card at top
                    _buildBalanceSummaryCard(context),
                    const SizedBox(height: 16),
                    // Rewards list
                    ...rewards.map((r) => _buildRewardItem(r, context)),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildBalanceSummaryCard(BuildContext context) {
    final balance = appState.walletBalance;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E6F5C), Color(0xFF29977E)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E6F5C).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet, color: Colors.white, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('رصيدك الكلي المتاح',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text(
                  '${balance.toStringAsFixed(2)} جنيه',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: balance > 0 ? () => _showRedeemDialog(context) : null,
            icon: const Icon(Icons.redeem, size: 16),
            label: const Text('استخدام'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _goldColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.white24,
              disabledForegroundColor: Colors.white54,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardItem(Map<String, dynamic> reward, BuildContext context) {
    final bool isMonthly = reward['isMonthly'] == true;
    final bool isUsed = reward['isUsed'] == true;
    final double amount = (reward['amount'] as num?)?.toDouble() ?? 0;
    final String label = reward['label']?.toString() ?? 'مكافأة';
    final String date = reward['date']?.toString() ?? '';
    final bool isTransaction = reward['type'] == 'transaction';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUsed
              ? Colors.grey.shade200
              : isMonthly
                  ? Colors.amber.shade200
                  : const Color(0xFF1E6F5C).withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isUsed
                  ? Colors.grey.shade100
                  : isTransaction
                      ? Colors.green.shade50
                      : isMonthly
                          ? Colors.amber.shade50
                          : const Color(0xFFF0FFF9),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isUsed
                  ? Icons.check_circle
                  : isTransaction
                      ? Icons.arrow_downward_rounded
                      : isMonthly
                          ? Icons.calendar_today
                          : Icons.emoji_events,
              color: isUsed
                  ? Colors.grey.shade400
                  : isTransaction
                      ? Colors.green
                      : isMonthly
                          ? Colors.amber.shade700
                          : _primaryColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isUsed ? Colors.grey.shade500 : Colors.black87,
                  ),
                ),
                if (date.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    _formatDate(date),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
                if (isUsed) ...[
                  const SizedBox(height: 2),
                  const Text(
                    'تم الاستخدام',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ],
            ),
          ),
          // Amount
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${amount.toStringAsFixed(2)} ج',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isUsed ? Colors.grey.shade400 : Colors.green,
                ),
              ),
              if (!isUsed && !isTransaction) ...[
                const SizedBox(height: 4),
                Builder(
                  builder: (context) {
                    final targetId = reward['id']?.toString() ?? '';
                    final isClaiming = _claimingTargetIds[targetId] == true;

                    return GestureDetector(
                      onTap: isClaiming
                          ? null
                          : () async {
                              setState(() => _claimingTargetIds[targetId] = true);
                              try {
                                await appState.claimTargetReward(
                                  targetId,
                                  amount,
                                  label,
                                );
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('تم إضافة مكافأة ${amount.toStringAsFixed(0)} جنيه لمحفظتك بنجاح! 🎉'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('فشل تفعيل المكافأة: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _claimingTargetIds[targetId] = false);
                                }
                              }
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isClaiming
                              ? Colors.grey.shade100
                              : _goldColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isClaiming
                                ? Colors.grey.shade300
                                : _goldColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          isClaiming ? 'تفعيل...' : 'تفعيل',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isClaiming ? Colors.grey : const Color(0xFFE65100),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ── Tab 3: الأهداف الشهرية ─────────────────────────────────────────────────
  Widget _buildMonthlyGoalsTab(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        // من /api/user-monthly-targets - الأهداف الشهرية للمستخدم مع current_amount
        List<dynamic> monthlyGoals = appState.userMonthlyTargets.whereType<Map>().toList();
        
        // Fallback to all targets if monthly targets is empty
        if (monthlyGoals.isEmpty) {
          monthlyGoals = appState.targets.whereType<Map>().toList();
        }

        return RefreshIndicator(
          color: _primaryColor,
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoBox(
                  'اكسب مبالغ مالية وخصومات من $_companyName عند تحقيق أهدافك الشهرية',
                ),
                const SizedBox(height: 16),
                if (monthlyGoals.isEmpty)
                  ..._defaultMonthlyCards()
                else
                  ...monthlyGoals.map((t) => _buildTargetCard(t, onAchieved: () {
                    _tabController.animateTo(1);
                  })),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Shared Widgets ────────────────────────────────────────────────────────

  Widget _buildInfoBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.info_outline, color: _primaryColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetCard(dynamic target, {VoidCallback? onAchieved, bool isMonthlyCard = false}) {
    final rewardAmount = double.tryParse(
            target['points']?.toString() ?? target['reward_amount']?.toString() ?? '0') ?? 0;
    final targetAmount = double.tryParse(
            target['goal']?.toString() ?? target['target_amount']?.toString() ?? '0') ?? 0;
    // current_amount بييجي مباشرة من الـ API في user-targets و user-monthly-targets
    final currentAmount = double.tryParse(target['current_amount']?.toString() ?? '0') ?? 0;
    final isMonthly = isMonthlyCard || target['type'] == 'monthly' || target['is_monthly'] == true;

    final isRewarded = target['is_rewarded'] == true ||
        target['is_rewarded'] == 1 ||
        target['is_rewarded'] == '1';
    final isAchieved = targetAmount > 0 && (currentAmount >= targetAmount || isRewarded);
    final progress = targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;

    return GestureDetector(
      onTap: isAchieved ? onAchieved : null,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isAchieved ? const Color(0xFFE8F5E9) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: isAchieved
              ? Border.all(color: Colors.green.shade300, width: 1.5)
              : Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isAchieved ? Colors.green.shade100 : (isMonthly ? Colors.amber.shade50 : _primaryColor.withValues(alpha: 0.1)),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isAchieved ? Icons.emoji_events : (isMonthly ? Icons.calendar_today : Icons.flag_outlined),
                    color: isAchieved ? Colors.green.shade700 : (isMonthly ? Colors.amber.shade700 : _primaryColor),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'اكسب ${rewardAmount.toStringAsFixed(0)} جنيه عند تحقيق ${targetAmount.toStringAsFixed(0)} جنيه مشتريات',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isAchieved ? Colors.green.shade800 : Colors.black87,
                      height: 1.4,
                    ),
                  ),
                ),
                if (isAchieved) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade600,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '✓ محقق',
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
            if (targetAmount > 0) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.shade200,
                  color: isAchieved ? Colors.green : _primaryColor,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${currentAmount.toStringAsFixed(0)} جنيه',
                    style: TextStyle(
                      fontSize: 11,
                      color: isAchieved ? Colors.green.shade700 : Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 11,
                      color: isAchieved ? Colors.green.shade700 : _primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${targetAmount.toStringAsFixed(0)} جنيه',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (isAchieved) ...[
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final isRewarded = target['is_rewarded'] == true ||
                        target['is_rewarded'] == 1 ||
                        target['is_rewarded'] == '1';
                    final targetId = target['id']?.toString() ?? '';
                    final isClaiming = _claimingTargetIds[targetId] == true;

                    if (isRewarded) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'مكافأة ${rewardAmount.toStringAsFixed(0)} جنيه أُضيفت لمحفظتك! اضغط لعرضها',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      );
                    } else {
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isClaiming
                              ? null
                              : () async {
                                  setState(() => _claimingTargetIds[targetId] = true);
                                  try {
                                    await appState.claimTargetReward(
                                      targetId,
                                      rewardAmount.toDouble(),
                                      'مكافأة هدف: ${targetAmount.toStringAsFixed(0)} جنيه مشتريات',
                                    );
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('تم إضافة مكافأة ${rewardAmount.toStringAsFixed(0)} جنيه لمحفظتك بنجاح! 🎉'),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('فشل تفعيل المكافأة: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _claimingTargetIds[targetId] = false);
                                    }
                                  }
                                },
                          icon: isClaiming
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.stars, size: 16),
                          label: Text(
                            isClaiming ? 'جاري تفعيل المكافأة...' : 'تفعيل المكافأة (+${rewardAmount.toStringAsFixed(0)} جنيه)',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _goldColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _defaultGoalCards() {
    final goals = [
      {'target': '5000', 'reward': '15'},
      {'target': '10000', 'reward': '40'},
      {'target': '15000', 'reward': '65'},
      {'target': '20000', 'reward': '90'},
    ];
    return goals.map((g) => _buildStaticCard(
      'اكسب ${g['reward']} جنيه عند تحقيق ${g['target']} جنيه مشتريات',
      icon: Icons.flag_outlined,
    )).toList();
  }

  List<Widget> _defaultMonthlyCards() {
    final goals = [
      {'target': '60000', 'reward': '200'},
      {'target': '100000', 'reward': '400'},
    ];
    return goals.map((g) => _buildStaticCard(
      'اكسب ${g['reward']} جنيه عند تحقيق ${g['target']} جنيه مشتريات شهرياً',
      icon: Icons.calendar_today,
      color: Colors.amber.shade700,
    )).toList();
  }

  Widget _buildStaticCard(String text, {IconData icon = Icons.stars, Color? color}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (color ?? _primaryColor).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color ?? _primaryColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}
