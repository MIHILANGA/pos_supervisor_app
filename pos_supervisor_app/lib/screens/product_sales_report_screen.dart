import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/app_provider.dart';
import '../widgets/app_drawer.dart';

class ProductSalesReportScreen extends StatefulWidget {
  const ProductSalesReportScreen({super.key});

  @override
  State<ProductSalesReportScreen> createState() => _ProductSalesReportScreenState();
}

class _ProductSalesReportScreenState extends State<ProductSalesReportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().fetchProductSalesReport();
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
      provider.fetchProductSalesReport(start: picked.start, end: picked.end);
    }
  }

  String _formatQty(double qty) {
    if (qty == qty.toInt()) {
      return qty.toInt().toString();
    }
    return qty.toStringAsFixed(2);
  }

  String _formatPercent(double pct) {
    return '${pct.toStringAsFixed(1)}%';
  }

  Widget _buildDetailRow(String label, String value, {bool isHeader = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isHeader ? Colors.white : Colors.white60,
              fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? (isHeader ? Colors.white : Colors.white),
              fontWeight: isHeader ? FontWeight.bold : FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadge(BuildContext context, String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).primaryColor, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  void _showProductDetails(BuildContext context, Map<String, dynamic> product, NumberFormat currencyFormat) {
    final double salesQty = (product['sales_qty'] as num).toDouble();
    final double salesValue = (product['sales_value'] as num).toDouble();
    
    final double refundQtyItem = (product['refund_qty_item'] as num).toDouble();
    final double refundValItem = (product['refund_val_item'] as num).toDouble();
    
    final double refundQtyCash = (product['refund_qty_cash'] as num).toDouble();
    final double refundValCash = (product['refund_val_cash'] as num).toDouble();
    
    final double totalRefundQty = (product['total_refund_qty'] as num).toDouble();
    final double totalRefundValue = (product['total_refund_value'] as num).toDouble();
    final double refundPercentage = (product['refund_percentage'] as num).toDouble();
    
    final double totalQty = (product['total_qty'] as num).toDouble();
    final double actualSales = (product['actual_sales'] as num).toDouble();
    
    final double discountTotalAmount = (product['discount_total_amount'] as num).toDouble();
    final double discountPercentage = (product['discount_percentage'] as num).toDouble();
    
    final double averagePrice = (product['average_price'] as num).toDouble();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: Colors.white10),
          ),
          padding: EdgeInsets.only(
            left: 20, 
            right: 20, 
            bottom: 24 + MediaQuery.of(context).padding.bottom, 
            top: 12
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Text(
                  product['product_name'] ?? 'Product Details',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                ),
                const SizedBox(height: 16),
                
                // Stat cards row
                Row(
                  children: [
                    _buildStatBadge(context, 'Net Sales', currencyFormat.format(actualSales), Icons.monetization_on),
                    const SizedBox(width: 8),
                    _buildStatBadge(context, 'Net Qty', _formatQty(totalQty), Icons.shopping_bag),
                    const SizedBox(width: 8),
                    _buildStatBadge(context, 'Avg Price', currencyFormat.format(averagePrice), Icons.trending_up),
                  ],
                ),
                const SizedBox(height: 24),

                // Section: Sales Details
                const Text('Sales (Gross)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white38, fontSize: 12)),
                const SizedBox(height: 8),
                _buildDetailRow('Gross Sales Qty', _formatQty(salesQty)),
                _buildDetailRow('Gross Sales Value', currencyFormat.format(salesValue)),
                const Divider(color: Colors.white10, height: 20),

                // Section: Refund Details
                const Text('Refunds', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white38, fontSize: 12)),
                const SizedBox(height: 8),
                _buildDetailRow('Item Refund Qty', _formatQty(refundQtyItem.abs())),
                _buildDetailRow('Item Refund Value', currencyFormat.format(refundValItem.abs())),
                _buildDetailRow('Cash Refund Qty', _formatQty(refundQtyCash.abs())),
                _buildDetailRow('Cash Refund Value', currencyFormat.format(refundValCash.abs())),
                _buildDetailRow('Total Refund Qty', _formatQty(totalRefundQty.abs()), isHeader: true),
                _buildDetailRow(
                  'Total Refund Value', 
                  currencyFormat.format(totalRefundValue.abs()), 
                  isHeader: true,
                  valueColor: totalRefundValue.abs() > 0 ? Colors.redAccent : null,
                ),
                _buildDetailRow('Refund % of Actual Sales', _formatPercent(refundPercentage)),
                const Divider(color: Colors.white10, height: 20),

                // Section: Discounts & Deductions
                const Text('Discounts', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white38, fontSize: 12)),
                const SizedBox(height: 8),
                _buildDetailRow('Total Discount Amount', currencyFormat.format(discountTotalAmount)),
                _buildDetailRow('Discount % of Actual Sales', _formatPercent(discountPercentage)),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 2);

    return Scaffold(
      appBar: AppBar(
        title: Text('Product Sales Avg', style: Theme.of(context).textTheme.titleLarge),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      drawer: const AppDrawer(currentRoute: 'product_report'),
      body: RefreshIndicator(
        onRefresh: () => provider.fetchProductSalesReport(),
        child: provider.isReportLoading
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
                          'Rep-Wise Sales',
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
                    if (provider.productSalesReport.isEmpty || 
                        provider.productSalesReport.values.every((list) => list.isEmpty))
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 60),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.analytics_outlined, size: 64, color: Colors.white24),
                              const SizedBox(height: 16),
                              const Text(
                                'No product sales data found for this range',
                                style: TextStyle(color: Colors.white38, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...provider.productSalesReport.entries.map((entry) {
                        final String configName = entry.key;
                        final List<Map<String, dynamic>> productList = entry.value;
                        if (productList.isEmpty) return const SizedBox.shrink();

                        final double totalRepSales = productList.fold(
                            0.0, (sum, p) => sum + (p['actual_sales'] as num).toDouble());
                        final double totalRepQty = productList.fold(
                            0.0, (sum, p) => sum + (p['total_qty'] as num).toDouble());

                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Theme.of(context).primaryColor.withOpacity(0.15)),
                          ),
                          elevation: 0,
                          color: Theme.of(context).cardColor,
                          child: ExpansionTile(
                            leading: Icon(Icons.person_outline, color: Theme.of(context).primaryColor),
                            title: Text(
                              configName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            subtitle: Text(
                              '${_formatQty(totalRepQty)} Items sold',
                              style: const TextStyle(color: Colors.white54, fontSize: 13),
                            ),
                            trailing: Text(
                              currencyFormat.format(totalRepSales),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                                fontSize: 15,
                              ),
                            ),
                            childrenPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: const Border(),
                            collapsedShape: const Border(),
                            children: [
                              // Table Header
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text('Product', style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text('Qty', textAlign: TextAlign.right, style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text('Actual Sales', textAlign: TextAlign.right, style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text('Avg Price', textAlign: TextAlign.right, style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(color: Colors.white12, height: 1),
                              ...productList.map((product) {
                                final double qty = (product['total_qty'] as num).toDouble();
                                final double actualSales = (product['actual_sales'] as num).toDouble();
                                final double avgPrice = (product['average_price'] as num).toDouble();

                                return InkWell(
                                  onTap: () => _showProductDetails(context, product, currencyFormat),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 4.0),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            product['product_name'] ?? 'Unknown Product',
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Expanded(
                                          flex: 1,
                                          child: Text(
                                            _formatQty(qty),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(fontSize: 13, color: Colors.white70),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            currencyFormat.format(actualSales),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            currencyFormat.format(avgPrice),
                                            textAlign: TextAlign.right,
                                            style: TextStyle(fontSize: 13, color: Theme.of(context).primaryColor.withOpacity(0.85)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        );
                      }).toList(),
                  ],
                ),
              ),
      ),
    );
  }
}
