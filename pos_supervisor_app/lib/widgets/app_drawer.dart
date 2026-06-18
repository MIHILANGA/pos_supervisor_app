import 'package:flutter/material.dart';
import '../services/odoo_service.dart';
import '../screens/dashboard_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/auth_screen.dart';

import '../screens/config_detail_screen.dart';
import '../screens/route_customers_screen.dart';
import '../screens/product_sales_report_screen.dart';

class AppDrawer extends StatelessWidget {
  final String currentRoute;
  const AppDrawer({super.key, required this.currentRoute});

  void _logout(BuildContext context) async {
    await OdooService().logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const ServerConfigScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final odoo = OdooService();
    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(
              odoo.userName ?? 'User',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            accountEmail: Text(
              odoo.db ?? 'No Database Selected',
              style: const TextStyle(color: Colors.white70),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor,
              child: Text(
                (odoo.userName ?? 'U').substring(0, 1).toUpperCase(),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).primaryColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
            ),
          ),
          ListTile(
            leading: Icon(
              Icons.dashboard,
              color: currentRoute == 'dashboard' ? Theme.of(context).primaryColor : Colors.white70,
            ),
            title: Text(
              'Dashboard',
              style: TextStyle(
                fontWeight: currentRoute == 'dashboard' ? FontWeight.bold : FontWeight.normal,
                color: currentRoute == 'dashboard' ? Colors.white : Colors.white70,
              ),
            ),
            selected: currentRoute == 'dashboard',
            selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (currentRoute != 'dashboard') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const DashboardScreen()),
                );
              }
            },
          ),
          ListTile(
            leading: Icon(
              Icons.receipt_long,
              color: currentRoute == 'orders' ? Theme.of(context).primaryColor : Colors.white70,
            ),
            title: Text(
              'Rep-wise Orders',
              style: TextStyle(
                fontWeight: currentRoute == 'orders' ? FontWeight.bold : FontWeight.normal,
                color: currentRoute == 'orders' ? Colors.white : Colors.white70,
              ),
            ),
            selected: currentRoute == 'orders',
            selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (currentRoute != 'orders') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const OrdersScreen()),
                );
              }
            },
          ),
          ListTile(
            leading: Icon(
              Icons.assessment,
              color: currentRoute == 'config_payments' ? Theme.of(context).primaryColor : Colors.white70,
            ),
            title: Text(
              'Rep-wise Payments',
              style: TextStyle(
                fontWeight: currentRoute == 'config_payments' ? FontWeight.bold : FontWeight.normal,
                color: currentRoute == 'config_payments' ? Colors.white : Colors.white70,
              ),
            ),
            selected: currentRoute == 'config_payments',
            selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (currentRoute != 'config_payments') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const ConfigDetailScreen()),
                );
              }
            },
          ),
          ListTile(
            leading: Icon(
              Icons.people_alt_outlined,
              color: currentRoute == 'route_customers' ? Theme.of(context).primaryColor : Colors.white70,
            ),
            title: Text(
              'Customers Outstanding',
              style: TextStyle(
                fontWeight: currentRoute == 'route_customers' ? FontWeight.bold : FontWeight.normal,
                color: currentRoute == 'route_customers' ? Colors.white : Colors.white70,
              ),
            ),
            selected: currentRoute == 'route_customers',
            selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (currentRoute != 'route_customers') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const RouteCustomersScreen()),
                );
              }
            },
          ),
          ListTile(
            leading: Icon(
              Icons.analytics_outlined,
              color: currentRoute == 'product_report' ? Theme.of(context).primaryColor : Colors.white70,
            ),
            title: Text(
              'Product Sales Avg',
              style: TextStyle(
                fontWeight: currentRoute == 'product_report' ? FontWeight.bold : FontWeight.normal,
                color: currentRoute == 'product_report' ? Colors.white : Colors.white70,
              ),
            ),
            selected: currentRoute == 'product_report',
            selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (currentRoute != 'product_report') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => ProductSalesReportScreen()),
                );
              }
            },
          ),
          const Spacer(),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            onTap: () => _logout(context),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
