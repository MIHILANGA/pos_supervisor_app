import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_provider.dart';
import '../services/odoo_service.dart';
import 'config_detail_screen.dart';
import 'auth_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTimeRange? _selectedDateRange;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _selectedDateRange = DateTimeRange(
      start: DateTime(today.year, today.month, today.day),
      end: DateTime(today.year, today.month, today.day),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().fetchDashboardData(
        start: _selectedDateRange!.start,
        end: _selectedDateRange!.end,
      );
    });
  }

  void _logout() async {
    await OdooService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const ServerConfigScreen()),
      (route) => false,
    );
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
      context.read<AppProvider>().fetchDashboardData(start: picked.start, end: picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final odoo = OdooService();
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 2);

    return Scaffold(
      appBar: AppBar(
        title: Text('Supervisor Dashboard', style: Theme.of(context).textTheme.titleLarge),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchDashboardData(
          start: _selectedDateRange?.start,
          end: _selectedDateRange?.end
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Welcome back,'),
                      Text(odoo.userName ?? 'User', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: _selectDateRange,
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text(_selectedDateRange == null 
                      ? 'Select Dates' 
                      : '${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}'),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Text('Assigned Configurations', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: provider.assignedConfigNames.map((name) => Chip(
                  label: Text(name, style: const TextStyle(fontSize: 12)),
                  backgroundColor: Theme.of(context).cardColor,
                  side: BorderSide(color: Theme.of(context).primaryColor.withOpacity(0.3)),
                )).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard(
                      'Total POS Sales',
                      currencyFormat.format(provider.posOrders.fold(0.0, (sum, item) => sum + item['amount_total'])),
                      Icons.shopping_bag,
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildSummaryCard(
                      'Direct Payments',
                      currencyFormat.format(provider.directPayments.fold(0.0, (sum, item) => sum + item['amount'])),
                      Icons.account_balance_wallet,
                      Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('POS Payment Breakdown', style: Theme.of(context).textTheme.titleLarge),
                  TextButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ConfigDetailScreen())),
                    icon: const Icon(Icons.list_alt, size: 18),
                    label: const Text('Config-wise'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...provider.paymentMethodTotals.entries.map((e) => _buildPaymentRow(e.key, e.value, currencyFormat)).toList(),
              if (provider.paymentMethodTotals.isEmpty) 
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('No POS orders found for this range')),
                ),

              const SizedBox(height: 32),

              Text('Direct Payment Breakdown', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...provider.directPaymentTotals.entries.map((e) => _buildPaymentRow(e.key, e.value, currencyFormat, isDirect: true)).toList(),
              if (provider.directPaymentTotals.isEmpty)
                const Center(child: Text('No direct payments found')),

              const SizedBox(height: 32),

              Text('Recent Direct Payments', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...provider.directPayments.take(5).map((p) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p['partner_id'][1] ?? 'Unknown Customer', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(p['name']),
                trailing: Text(currencyFormat.format(p['amount']), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.greenAccent)),
              )).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 14, color: Colors.white60)),
          const SizedBox(height: 4),
          FittedBox(child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildPaymentRow(String name, double amount, NumberFormat format, {bool isDirect = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: isDirect ? Border.all(color: Colors.green.withOpacity(0.3)) : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name, 
              style: const TextStyle(fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(format.format(amount), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
