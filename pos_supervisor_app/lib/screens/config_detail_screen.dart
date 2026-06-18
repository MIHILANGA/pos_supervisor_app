import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_provider.dart';
import '../widgets/app_drawer.dart';

class ConfigDetailScreen extends StatefulWidget {
  const ConfigDetailScreen({super.key});

  @override
  State<ConfigDetailScreen> createState() => _ConfigDetailScreenState();
}

class _ConfigDetailScreenState extends State<ConfigDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().fetchDashboardData();
    });
  }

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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 2);

    return Scaffold(
      appBar: AppBar(
        title: Text('Rep-wise Payments', style: Theme.of(context).textTheme.titleLarge),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: const AppDrawer(currentRoute: 'config_payments'),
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
                          'Rep-Wise Payments',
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
                    if (provider.configWiseTotals.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.assessment, size: 64, color: Colors.white24),
                              const SizedBox(height: 16),
                              const Text(
                                'No payment data found for this range',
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
                        itemCount: provider.configWiseTotals.length,
                        itemBuilder: (context, index) {
                          String configName = provider.configWiseTotals.keys.elementAt(index);
                          Map<String, double> totals = provider.configWiseTotals[configName]!;
                          double totalAmount = totals.values.fold(0.0, (sum, val) => sum + val);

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
                                'Total: ${currencyFormat.format(totalAmount)}',
                                style: const TextStyle(color: Colors.blueAccent, fontSize: 13),
                              ),
                              childrenPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              shape: const Border(),
                              collapsedShape: const Border(),
                              children: totals.entries.map((e) {
                                bool isDirect = e.key.startsWith('DP:');
                                String label = isDirect ? e.key.substring(4) : e.key;
                                return Column(
                                  children: [
                                    const Divider(height: 1, color: Colors.white12),
                                    ListTile(
                                      leading: Icon(
                                        isDirect ? Icons.account_balance_wallet : Icons.shopping_bag, 
                                        size: 18, 
                                        color: isDirect ? Colors.greenAccent : Colors.blueAccent
                                      ),
                                      title: Text(
                                        label, 
                                        style: TextStyle(color: isDirect ? Colors.greenAccent : Colors.white, fontSize: 14)
                                      ),
                                      trailing: Text(
                                        currencyFormat.format(e.value), 
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold, 
                                          color: isDirect ? Colors.greenAccent : Colors.white,
                                          fontSize: 14
                                        )
                                      ),
                                      dense: true,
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
