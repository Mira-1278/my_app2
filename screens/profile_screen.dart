import 'package:flutter/material.dart';
import '../state/app_state.dart';
import 'login_screen.dart';
import 'edit_profile_screen.dart';
import 'edit_addresses_screen.dart';
import 'user_orders_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E6F5C); // Emerald Green

    final List<Map<String, dynamic>> menuItems = [
      {'title': 'الملف الشخصي', 'icon': Icons.person_outline, 'tag': 'profile'},
      {'title': 'عناويني', 'icon': Icons.location_on_outlined, 'tag': 'addresses'},
      {'title': 'طلباتي', 'icon': Icons.shopping_bag_outlined, 'tag': 'orders'},
      {'title': 'تسجيل الخروج', 'icon': Icons.logout_outlined, 'isDestructive': true, 'tag': 'logout'},
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. Profile Header Box
            Container(
              padding: const EdgeInsets.only(top: 60, bottom: 30, left: 24, right: 24),
              width: double.infinity,
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: ListenableBuilder(
                listenable: appState,
                builder: (context, _) {
                  return Column(
                    children: [
                      // Avatar
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.15),
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(
                          Icons.person,
                          size: 55,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Name
                      Text(
                        appState.userName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Phone Number
                      Text(
                        appState.userPhone,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // 2. Settings Menu List
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: menuItems.length,
                  separatorBuilder: (context, index) => Divider(
                    height: 1,
                    color: Colors.grey.shade100,
                    indent: 16,
                    endIndent: 16,
                  ),
                  itemBuilder: (context, index) {
                    final item = menuItems[index];
                    final isDestructive = item['isDestructive'] == true;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      leading: Icon(
                        item['icon'],
                        color: isDestructive ? Colors.red : primaryColor,
                      ),
                      title: Text(
                        item['title'],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDestructive ? Colors.red : Colors.black87,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right,
                        color: Colors.grey.shade400,
                        size: 20,
                      ),
                      onTap: () {
                        final tag = item['tag'];
                        if (tag == 'logout') {
                          // Handle logout
                          appState.logout();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (context) => const LoginScreen()),
                            (route) => false,
                          );
                        } else if (tag == 'profile') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const EditProfileScreen()),
                          );
                        } else if (tag == 'addresses') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const EditAddressesScreen()),
                          );
                        } else if (tag == 'orders') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const UserOrdersScreen()),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
