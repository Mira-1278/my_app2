import 'package:flutter/material.dart';
import '../../state/app_state.dart';
import 'admin_order_details_screen.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  String _selectedTab = 'الكل'; // 'الكل', 'ناجحة', 'قيد التحضير', 'ملغاة'

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C); // Emerald Green

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text(
            'الطلبات',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_none, color: Colors.black87),
              onPressed: () {},
            )
          ],
        ),
        body: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final filteredOrders = appState.orders.where((o) {
              if (_selectedTab == 'الكل') return true;
              if (_selectedTab == 'ناجحة') return o.status == 'ناجحة' || o.status == 'تم التسليم';
              if (_selectedTab == 'قيد التحضير') return o.status == 'قيد التحضير' || o.status == 'جاري التحضير' || o.status == 'جديد';
              if (_selectedTab == 'ملغاة') return o.status == 'ملغاة' || o.status == 'ملغي';
              return true;
            }).toList();

            return Column(
              children: [
                // Horizontal Tabs
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['الكل', 'ناجحة', 'قيد التحضير', 'ملغاة'].map((tab) {
                        final isSelected = _selectedTab == tab;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedTab = tab),
                          child: Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? primaryColor : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              tab,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black87,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Orders List
                Expanded(
                  child: filteredOrders.isEmpty
                      ? const Center(child: Text('لا توجد طلبات في هذا القسم'))
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredOrders.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final order = filteredOrders[index];

                            // Determine styles based on status
                            Color statusBgColor;
                            Color statusTextColor;
                            String displayStatus = order.status;

                            if (displayStatus == 'ناجحة' || displayStatus == 'تم التسليم') {
                              statusBgColor = Colors.green.shade50;
                              statusTextColor = Colors.green;
                              displayStatus = 'ناجحة';
                            } else if (displayStatus == 'قيد التحضير' || displayStatus == 'جاري التحضير' || displayStatus == 'جديد') {
                              statusBgColor = Colors.orange.shade50;
                              statusTextColor = Colors.orange;
                              displayStatus = 'جاري التحضير';
                            } else {
                              statusBgColor = Colors.red.shade50;
                              statusTextColor = Colors.red;
                              displayStatus = 'ملغاة';
                            }

                            int min(int a, int b) => a < b ? a : b;
                            final shortId = order.id.substring(0, min(order.id.length, 5));

                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AdminOrderDetailsScreen(orderId: order.id),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.grey.shade200),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Top Row: ID & Status
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'طلب #$shortId',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: statusBgColor,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            displayStatus,
                                            style: TextStyle(color: statusTextColor, fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 12.0),
                                      child: Divider(height: 1, color: Colors.black12),
                                    ),
                                    // Middle Row: User Details
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: primaryColor.withValues(alpha: 0.1),
                                          child: const Icon(Icons.person, color: primaryColor, size: 22),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                order.clientName,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                order.clientPhone,
                                                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    // Bottom Row: Date & Total Price
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade500),
                                            const SizedBox(width: 4),
                                            Text(
                                              order.dateTime.length > 10 ? order.dateTime.substring(0, 10) : order.dateTime,
                                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          '${order.totalAmount.toStringAsFixed(2)} ج.م',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryColor),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
