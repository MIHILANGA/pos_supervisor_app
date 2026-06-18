import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_provider.dart';
import '../widgets/app_drawer.dart';

class RouteCustomersScreen extends StatefulWidget {
  const RouteCustomersScreen({super.key});

  @override
  State<RouteCustomersScreen> createState() => _RouteCustomersScreenState();
}

class _RouteCustomersScreenState extends State<RouteCustomersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().fetchRouteCustomers();
    });
  }

  void _copyToClipboard(String label, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard!'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showCustomerDetailsSheet(Map<String, dynamic> customer, NumberFormat currencyFormat) {
    final String routeName = (customer['route_id'] != null && customer['route_id'] is List)
        ? customer['route_id'][1]
        : 'No Route';
    final double credit = (customer['credit'] as num).toDouble();
    final String phone = customer['phone'] != false && customer['phone'] != null ? customer['phone'].toString() : '';
    final String mobile = customer['mobile'] != false && customer['mobile'] != null ? customer['mobile'].toString() : '';
    final String email = customer['email'] != false && customer['email'] != null ? customer['email'].toString() : '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        customer['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.white),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Route: $routeName',
                  style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                const Divider(color: Colors.white12),
                const SizedBox(height: 16),

                // Outstanding Balance Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Outstanding Balance', style: TextStyle(color: Colors.white60, fontSize: 14)),
                    Text(
                      currencyFormat.format(credit),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: credit > 0 ? Colors.redAccent : Colors.greenAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Contact details list
                if (phone.isNotEmpty)
                  _buildContactRow('Phone', phone, Icons.phone),
                if (mobile.isNotEmpty)
                  _buildContactRow('Mobile', mobile, Icons.phone_android),
                if (email.isNotEmpty)
                  _buildContactRow('Email', email, Icons.email),

                if (phone.isEmpty && mobile.isEmpty && email.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'No contact information available',
                        style: TextStyle(color: Colors.white38, fontSize: 13),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContactRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(value, style: const TextStyle(color: Colors.white, fontSize: 14)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy, size: 18, color: Colors.white54),
              onPressed: () => _copyToClipboard(label, value),
              tooltip: 'Copy to Clipboard',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 2);

    // Group customers by POS Configuration
    final Map<String, List<Map<String, dynamic>>> groupedCustomers = {};
    for (var configName in provider.assignedConfigNames) {
      groupedCustomers[configName] = [];
    }

    final codeRegex = RegExp(r'[A-Z]+\d+');

    for (var partner in provider.routeCustomers) {
      String? partnerCode;
      if (partner['route_id'] != null && partner['route_id'] is List && partner['route_id'].length > 1) {
        final routeName = partner['route_id'][1] as String;
        partnerCode = codeRegex.stringMatch(routeName);
      }

      String matchedGroup = 'Other Routes';
      if (partnerCode != null) {
        bool found = false;
        for (var configName in provider.assignedConfigNames) {
          final configCode = codeRegex.stringMatch(configName);
          if (configCode == partnerCode) {
            matchedGroup = configName;
            found = true;
            break;
          }
        }
        if (!found) {
          matchedGroup = partner['route_id'][1];
        }
      } else {
        if (partner['route_id'] != null && partner['route_id'] is List) {
          matchedGroup = partner['route_id'][1];
        }
      }

      groupedCustomers.putIfAbsent(matchedGroup, () => []).add(partner);
    }

    // Remove empty "Other Routes" or other dynamically matched routes that have no customers and are not in assignedConfigNames
    groupedCustomers.removeWhere((key, value) => value.isEmpty && !provider.assignedConfigNames.contains(key));

    return Scaffold(
      appBar: AppBar(
        title: Text('Customers Outstanding', style: Theme.of(context).textTheme.titleLarge),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: const AppDrawer(currentRoute: 'route_customers'),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchRouteCustomers(),
        child: provider.isCustomersLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Outstanding Balances by Route Config',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                    if (groupedCustomers.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline, size: 64, color: Colors.white24),
                              const SizedBox(height: 16),
                              const Text(
                                'No outstanding customers found',
                                style: TextStyle(color: Colors.white38, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: groupedCustomers.length,
                        itemBuilder: (context, index) {
                          String groupName = groupedCustomers.keys.elementAt(index);
                          List<Map<String, dynamic>> routePartners = groupedCustomers[groupName]!;
                          double routeTotalOutstanding = routePartners.fold(
                              0.0, (sum, p) => sum + (p['credit'] as num).toDouble());

                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Theme.of(context).primaryColor.withOpacity(0.15)),
                            ),
                            elevation: 0,
                            color: Theme.of(context).cardColor,
                            child: ExpansionTile(
                              leading: Icon(Icons.route_outlined, color: Theme.of(context).primaryColor),
                              title: Text(
                                groupName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              subtitle: Text(
                                '${routePartners.length} ${routePartners.length == 1 ? 'Customer' : 'Customers'}',
                                style: const TextStyle(color: Colors.white54, fontSize: 13),
                              ),
                              trailing: Text(
                                currencyFormat.format(routeTotalOutstanding),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: routeTotalOutstanding > 0 ? Colors.redAccent : Colors.greenAccent,
                                  fontSize: 15,
                                ),
                              ),
                              childrenPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              shape: const Border(),
                              collapsedShape: const Border(),
                              children: routePartners.map((customer) {
                                final double credit = (customer['credit'] as num).toDouble();
                                final String routeName = (customer['route_id'] != null && customer['route_id'] is List)
                                    ? customer['route_id'][1]
                                    : 'No Route';
                                final String phone = customer['phone'] != false && customer['phone'] != null 
                                    ? customer['phone'].toString() 
                                    : (customer['mobile'] != false && customer['mobile'] != null 
                                        ? customer['mobile'].toString() 
                                        : '');

                                return Column(
                                  children: [
                                    const Divider(height: 1, color: Colors.white12),
                                    ListTile(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                      title: Text(
                                        customer['name'],
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          routeName,
                                          style: const TextStyle(color: Colors.white38, fontSize: 12),
                                        ),
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            currencyFormat.format(credit),
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: credit > 0 ? Colors.redAccent : Colors.greenAccent,
                                            ),
                                          ),
                                          if (phone.isNotEmpty) ...[
                                            const SizedBox(width: 8),
                                            Icon(Icons.phone, color: Theme.of(context).primaryColor.withOpacity(0.7), size: 18),
                                          ],
                                        ],
                                      ),
                                      onTap: () => _showCustomerDetailsSheet(customer, currencyFormat),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
