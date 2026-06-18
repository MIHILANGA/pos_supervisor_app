import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_provider.dart';
import '../widgets/app_drawer.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {

  Future<void> _selectDateRange(AppProvider provider) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: provider.selectedDateRange,
    );
    if (picked != null) {
      provider.fetchDashboardData(start: picked.start, end: picked.end);
    }
  }

  Color _getStateColor(String state) {
    switch (state.toLowerCase()) {
      case 'draft':
        return Colors.orangeAccent;
      case 'cancel':
        return Colors.redAccent;
      case 'paid':
      case 'done':
        return Colors.greenAccent;
      case 'invoiced':
        return Colors.blueAccent;
      default:
        return Colors.white70;
    }
  }

  String _getStateLabel(String state) {
    if (state.isEmpty) return 'Unknown';
    return state[0].toUpperCase() + state.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 2);
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    // Group orders by POS Configuration
    final Map<String, List<Map<String, dynamic>>> groupedOrders = {};
    for (var order in provider.posOrders) {
      String configName = 'Unknown Configuration';
      if (order['config_id'] != null && order['config_id'] is List && order['config_id'].length > 1) {
        configName = order['config_id'][1];
      }
      groupedOrders.putIfAbsent(configName, () => []).add(order);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Rep-wise Orders', style: Theme.of(context).textTheme.titleLarge),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: const AppDrawer(currentRoute: 'orders'),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchDashboardData(
          start: provider.selectedDateRange.start,
          end: provider.selectedDateRange.end,
        ),
        child: provider.isLoading 
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Rep-Wise Orders',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _selectDateRange(provider),
                          icon: const Icon(Icons.date_range, size: 16),
                          label: Text(
                            '${DateFormat('MMM d').format(provider.selectedDateRange.start)} - ${DateFormat('MMM d').format(provider.selectedDateRange.end)}'
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (groupedOrders.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.receipt_long, size: 64, color: Colors.white24),
                              const SizedBox(height: 16),
                              const Text(
                                'No POS orders found for this range',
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
                        itemCount: groupedOrders.length,
                        itemBuilder: (context, index) {
                          String configName = groupedOrders.keys.elementAt(index);
                          List<Map<String, dynamic>> configOrders = groupedOrders[configName]!;
                          double configTotal = configOrders.fold(
                              0.0, (sum, o) => sum + (o['amount_total'] as num).toDouble());

                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Theme.of(context).primaryColor.withOpacity(0.15)),
                            ),
                            elevation: 0,
                            color: Theme.of(context).cardColor,
                            child: ExpansionTile(
                              leading: Icon(Icons.storefront, color: Theme.of(context).primaryColor),
                              title: Text(
                                configName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              subtitle: Text(
                                '${configOrders.length} ${configOrders.length == 1 ? 'Order' : 'Orders'}',
                                style: const TextStyle(color: Colors.white54, fontSize: 13),
                              ),
                              trailing: Text(
                                currencyFormat.format(configTotal),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                  fontSize: 15,
                                ),
                              ),
                              childrenPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              shape: const Border(), // Removes division line
                              collapsedShape: const Border(),
                              children: configOrders.map((order) {
                                String orderState = order['state'] ?? 'draft';
                                String customerName = 'Walk-in Customer';
                                if (order['partner_id'] != null && order['partner_id'] is List && order['partner_id'].length > 1) {
                                  customerName = order['partner_id'][1];
                                }
                                DateTime orderDate = DateTime.parse(order['date_order']);

                                return Column(
                                  children: [
                                    const Divider(height: 1, color: Colors.white12),
                                    ListTile(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                      title: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              order['name'],
                                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: _getStateColor(orderState).withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: _getStateColor(orderState).withOpacity(0.5)),
                                            ),
                                            child: Text(
                                              _getStateLabel(orderState),
                                              style: TextStyle(
                                                color: _getStateColor(orderState),
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              customerName,
                                              style: const TextStyle(color: Colors.white60, fontSize: 12),
                                            ),
                                            Text(
                                              dateFormat.format(orderDate.toLocal()),
                                              style: const TextStyle(color: Colors.white38, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                      trailing: Text(
                                        currencyFormat.format(order['amount_total']),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => OrderDetailScreen(order: order),
                                          ),
                                        );
                                      },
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
