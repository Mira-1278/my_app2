import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../state/app_state.dart';
import '../../models/order.dart';

class AdminDashboardScreen extends StatefulWidget {
  final Function(int) onNavigateToTab;

  const AdminDashboardScreen({super.key, required this.onNavigateToTab});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _selectedPeriod = 'هذا الشهر';

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C); // Emerald Green

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.grey.shade50,
          elevation: 0,
          toolbarHeight: 80,
          title: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: primaryColor.withValues(alpha: 0.1),
                child: Text(
                  appState.userName.isNotEmpty ? appState.userName[0] : 'أ',
                  style: const TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'لوحة التحكم',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87),
                  ),
                  Text(
                    'مرحباً، ${appState.userName}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: primaryColor, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        'إدارة كاملة لمتجرك',
                        style: TextStyle(fontSize: 10, color: primaryColor.withValues(alpha: 0.8), fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.notifications_none, color: Colors.black87, size: 28),
                  Positioned(
                    top: 12,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            // Stats Calculations (Fallback to local if API is empty for UI testing)
            final stats = appState.statistics;
            final double sales = double.tryParse(stats['total_sales']?.toString() ?? '24850.00') ?? 24850.00;
            final int customersCount = int.tryParse(stats['total_customers']?.toString() ?? appState.customers.length.toString()) ?? 852;
            final int ordersCount = int.tryParse(stats['total_orders']?.toString() ?? appState.orders.length.toString()) ?? 326;
            
            final int successfulOrders = appState.orders.where((o) => o.status == 'تم التسليم' || o.status == 'ناجحة').length;
            final int preparingOrders = appState.orders.where((o) => o.status == 'قيد التحضير' || o.status == 'جاري التحضير').length;
            final int cancelledOrders = appState.orders.where((o) => o.status == 'ملغي' || o.status == 'ملغاة').length;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Period Selector
                  Row(
                    children: [
                      const Icon(Icons.calendar_month, color: Colors.grey, size: 18),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: _selectedPeriod,
                        underline: const SizedBox(),
                        icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black87),
                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 14),
                        items: ['هذا الشهر', 'الشهر الماضي', 'هذا العام'].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          setState(() {
                            _selectedPeriod = newValue!;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Sales Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'مبيعات الشهر',
                              style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${sales.toStringAsFixed(2)} ج.م',
                              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.arrow_upward, color: Colors.white, size: 12),
                                const SizedBox(width: 4),
                                const Text(
                                  '28% عن الشهر الماضي',
                                  style: TextStyle(color: Colors.white, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.monetization_on, color: Colors.amber, size: 36),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Customers & Orders Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          title: 'عدد العملاء',
                          value: '$customersCount',
                          icon: Icons.people_alt,
                          iconColor: primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          title: 'عدد الطلبات',
                          value: '$ordersCount',
                          icon: Icons.receipt_long,
                          iconColor: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Order Statuses
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatusCard(
                          title: 'ناجحة',
                          value: '${successfulOrders > 0 ? successfulOrders : 198}', // Mock if 0
                          icon: Icons.check,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildStatusCard(
                          title: 'جاري التحضير',
                          value: '${preparingOrders > 0 ? preparingOrders : 74}', // Mock if 0
                          icon: Icons.access_time,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildStatusCard(
                          title: 'ملغاة',
                          value: '${cancelledOrders > 0 ? cancelledOrders : 54}', // Mock if 0
                          icon: Icons.close,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Chart
                  const Text(
                    'نظرة سريعة',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 150,
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 30,
                              getTitlesWidget: (value, meta) {
                                if (value == 0) return const Text('0', style: TextStyle(fontSize: 10, color: Colors.grey));
                                if (value == 2) return const Text('2K', style: TextStyle(fontSize: 10, color: Colors.grey));
                                if (value == 4) return const Text('4K', style: TextStyle(fontSize: 10, color: Colors.grey));
                                if (value == 6) return const Text('6K', style: TextStyle(fontSize: 10, color: Colors.grey));
                                if (value == 8) return const Text('8K', style: TextStyle(fontSize: 10, color: Colors.grey));
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                if (value == 1) return const Text('أسبوع 1', style: TextStyle(fontSize: 10, color: Colors.grey));
                                if (value == 2) return const Text('أسبوع 2', style: TextStyle(fontSize: 10, color: Colors.grey));
                                if (value == 3) return const Text('أسبوع 3', style: TextStyle(fontSize: 10, color: Colors.grey));
                                if (value == 4) return const Text('أسبوع 4', style: TextStyle(fontSize: 10, color: Colors.grey));
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        minX: 0.5,
                        maxX: 4.5,
                        minY: 0,
                        maxY: 8,
                        lineBarsData: [
                          LineChartBarData(
                            spots: const [
                              FlSpot(1, 1),
                              FlSpot(2, 3),
                              FlSpot(2.5, 2.5),
                              FlSpot(3, 7),
                              FlSpot(4, 5),
                            ],
                            isCurved: true,
                            color: primaryColor,
                            barWidth: 3,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: primaryColor.withValues(alpha: 0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Latest Orders
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'أحدث الطلبات',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                      ),
                      TextButton(
                        onPressed: () => widget.onNavigateToTab(2), // Go to Orders
                        child: const Text('عرض الكل', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  // Latest Orders List
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: appState.orders.length > 3 ? 3 : appState.orders.length,
                    separatorBuilder: (context, index) => const Divider(height: 24, color: Colors.black12),
                    itemBuilder: (context, index) {
                      final order = appState.orders[index];
                      // Determine color and label based on status
                      Color statusColor = Colors.grey;
                      String statusLabel = order.status;
                      
                      if (statusLabel == 'ناجحة' || statusLabel == 'تم التسليم') {
                        statusColor = Colors.green;
                        statusLabel = 'ناجحة';
                      } else if (statusLabel == 'جاري التحضير' || statusLabel == 'قيد التحضير' || statusLabel == 'جديد') {
                        statusColor = Colors.orange;
                        statusLabel = 'جاري التحضير';
                      } else if (statusLabel == 'ملغاة' || statusLabel == 'ملغي') {
                        statusColor = Colors.red;
                        statusLabel = 'ملغاة';
                      }

                      return Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: Colors.grey.shade200,
                            child: const Icon(Icons.person, color: Colors.grey, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('العميل - ${order.id.substring(0, min(order.id.length, 5))}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(color: statusColor),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '#${order.id.substring(0, min(order.id.length, 5))}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'منذ ${DateTime.now().difference(DateTime.tryParse(order.dateTime) ?? DateTime.now()).inMinutes} دقيقة',
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  int min(int a, int b) => a < b ? a : b;

  Widget _buildSummaryCard({required String title, required String value, required IconData icon, required Color iconColor}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(icon, color: iconColor, size: 24),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStatusCard({required String title, required String value, required IconData icon, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }
}
