import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_provider.dart';

class ConfigDetailScreen extends StatelessWidget {
  const ConfigDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 2);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Config-wise Breakdown'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: provider.configWiseTotals.isEmpty
          ? const Center(child: Text('No data found'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.configWiseTotals.length,
              itemBuilder: (context, index) {
                String configName = provider.configWiseTotals.keys.elementAt(index);
                Map<String, double> totals = provider.configWiseTotals[configName]!;
                double totalAmount = totals.values.fold(0, (sum, val) => sum + val);

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ExpansionTile(
                    title: Text(configName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Total: ${currencyFormat.format(totalAmount)}', style: const TextStyle(color: Colors.blueAccent)),
                    children: totals.entries.map((e) {
                      bool isDirect = e.key.startsWith('DP:');
                      String label = isDirect ? e.key.substring(4) : e.key;
                      return ListTile(
                        leading: Icon(isDirect ? Icons.account_balance_wallet : Icons.shopping_bag, 
                            size: 18, color: isDirect ? Colors.greenAccent : Colors.blueAccent),
                        title: Text(label, style: TextStyle(color: isDirect ? Colors.greenAccent : Colors.white)),
                        trailing: Text(currencyFormat.format(e.value), 
                            style: TextStyle(fontWeight: FontWeight.bold, color: isDirect ? Colors.greenAccent : Colors.white)),
                        dense: true,
                      );
                    }).toList(),
                  ),
                );
              },
            ),
    );
  }
}
