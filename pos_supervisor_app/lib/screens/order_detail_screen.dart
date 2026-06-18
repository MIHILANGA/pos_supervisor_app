import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/odoo_service.dart';

class OrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<List<Map<String, dynamic>>> _linesFuture;
  late Future<List<Map<String, dynamic>>> _posPaymentsFuture;
  Future<Map<String, dynamic>?>? _invoiceFuture;

  @override
  void initState() {
    super.initState();
    _linesFuture = _fetchOrderLines();
    _posPaymentsFuture = _fetchPosPayments();
    _invoiceFuture = _fetchInvoiceDetails();
  }

  Future<List<Map<String, dynamic>>> _fetchOrderLines() async {
    try {
      final int orderId = widget.order['id'];
      final response = await OdooService().callKw(
        model: 'pos.order.line',
        method: 'search_read',
        args: [],
        kwargs: {
          'domain': [['order_id', '=', orderId]],
          'fields': ['product_id', 'qty', 'price_unit', 'price_subtotal_incl'],
        },
      );
      if (response != null && response is List) {
        return List<Map<String, dynamic>>.from(response);
      }
    } catch (e) {
      print('Error fetching order lines: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> _fetchPosPayments() async {
    try {
      final int orderId = widget.order['id'];
      final response = await OdooService().callKw(
        model: 'pos.payment',
        method: 'search_read',
        args: [],
        kwargs: {
          'domain': [['pos_order_id', '=', orderId]],
          'fields': ['amount', 'payment_method_id'],
        },
      );
      if (response != null && response is List) {
        return List<Map<String, dynamic>>.from(response);
      }
    } catch (e) {
      print('Error fetching POS payments: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>?> _fetchInvoiceDetails() async {
    try {
      final accountMove = widget.order['account_move'];
      if (accountMove == null || accountMove == false || accountMove is! List || accountMove.isEmpty) {
        return null;
      }
      final int invoiceId = accountMove[0];
      final response = await OdooService().callKw(
        model: 'account.move',
        method: 'read',
        args: [[invoiceId], ['name', 'state', 'payment_state', 'amount_total', 'amount_residual', 'invoice_date', 'payment_ids']],
      );
      if (response != null && response is List && response.isNotEmpty) {
        final invoiceMap = Map<String, dynamic>.from(response[0]);
        final List<dynamic>? paymentIds = invoiceMap['payment_ids'];
        if (paymentIds != null && paymentIds.isNotEmpty) {
          final paymentsData = await OdooService().callKw(
            model: 'account.payment',
            method: 'read',
            args: [paymentIds, ['amount', 'journal_id', 'date', 'name']],
          );
          if (paymentsData != null && paymentsData is List) {
            invoiceMap['payments_data'] = List<Map<String, dynamic>>.from(paymentsData);
          }
        }
        return invoiceMap;
      }
    } catch (e) {
      print('Error fetching invoice details: $e');
    }
    return null;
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

  Color _getPaymentStateColor(String state) {
    switch (state.toLowerCase()) {
      case 'paid':
      case 'in_payment':
        return Colors.greenAccent;
      case 'partial':
        return Colors.orangeAccent;
      case 'not_paid':
        return Colors.redAccent;
      case 'reversed':
        return Colors.purpleAccent;
      default:
        return Colors.white70;
    }
  }

  String _getPaymentStateLabel(String state) {
    switch (state.toLowerCase()) {
      case 'paid':
        return 'Paid';
      case 'in_payment':
        return 'In Payment';
      case 'partial':
        return 'Partially Paid';
      case 'not_paid':
        return 'Unpaid';
      case 'reversed':
        return 'Reversed';
      default:
        return state[0].toUpperCase() + state.substring(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 2);
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    final order = widget.order;
    final String configName = order['config_id'] != null ? order['config_id'][1] : 'N/A';
    final String sessionName = order['session_id'] != null ? order['session_id'][1] : 'N/A';
    final String customerName = (order['partner_id'] != null && order['partner_id'] is List) 
        ? order['partner_id'][1] 
        : 'Walk-in Customer';
    final DateTime orderDate = DateTime.parse(order['date_order']);
    final String state = order['state'] ?? 'draft';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // General Details Card
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white12),
              ),
              color: Theme.of(context).cardColor,
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            order['name'],
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getStateColor(state).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _getStateColor(state).withOpacity(0.5)),
                          ),
                          child: Text(
                            _getStateLabel(state),
                            style: TextStyle(
                              color: _getStateColor(state),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: Colors.white12),
                    const SizedBox(height: 16),
                    _buildDetailRow('POS Config', configName),
                    _buildDetailRow('Session', sessionName),
                    _buildDetailRow('Customer', customerName),
                    _buildDetailRow('Date & Time', dateFormat.format(orderDate.toLocal())),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount', style: TextStyle(color: Colors.white60, fontSize: 14)),
                        Text(
                          currencyFormat.format(order['amount_total']),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Order Lines
            Text(
              'Order Items',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white12),
              ),
              color: Theme.of(context).cardColor,
              elevation: 0,
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _linesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No items found')),
                    );
                  }

                  final lines = snapshot.data!;
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: lines.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, color: Colors.white12),
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      final String productName = (line['product_id'] != null && line['product_id'] is List)
                          ? line['product_id'][1]
                          : 'Unknown Product';
                      final double qty = (line['qty'] as num).toDouble();
                      final double priceUnit = (line['price_unit'] as num).toDouble();
                      final double subtotal = (line['price_subtotal_incl'] as num).toDouble();

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        title: Text(
                          productName,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${qty.toStringAsFixed(0)} x ${currencyFormat.format(priceUnit)}',
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ),
                        trailing: Text(
                          currencyFormat.format(subtotal),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Payments Received Card
            Text(
              'Payments Received',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white12),
              ),
              color: Theme.of(context).cardColor,
              elevation: 0,
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _posPaymentsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: Text('No payments recorded for this order', style: TextStyle(color: Colors.white38))),
                    );
                  }

                  final payments = snapshot.data!;
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: payments.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, color: Colors.white12),
                    itemBuilder: (context, index) {
                      final p = payments[index];
                      final String methodName = (p['payment_method_id'] != null && p['payment_method_id'] is List)
                          ? p['payment_method_id'][1]
                          : 'Unknown Method';
                      final double amount = (p['amount'] as num).toDouble();

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        leading: const Icon(Icons.payment, color: Colors.greenAccent, size: 20),
                        title: Text(methodName, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        trailing: Text(
                          currencyFormat.format(amount),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Invoice Details (If invoiced)
            if (_invoiceFuture != null) ...[
              Text(
                'Invoice Details',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 8),
              FutureBuilder<Map<String, dynamic>?>(
                future: _invoiceFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.white12)),
                      color: Theme.of(context).cardColor,
                      elevation: 0,
                      child: const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
                    return const SizedBox.shrink();
                  }

                  final invoice = snapshot.data!;
                  final String invoiceName = invoice['name'] ?? 'N/A';
                  final String paymentState = invoice['payment_state'] ?? 'not_paid';
                  final double invoiceTotal = (invoice['amount_total'] as num).toDouble();
                  final double invoiceResidual = (invoice['amount_residual'] as num).toDouble();
                  final String invoiceDateStr = invoice['invoice_date'] ?? '';

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.white12),
                    ),
                    color: Theme.of(context).cardColor,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  invoiceName,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _getPaymentStateColor(paymentState).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: _getPaymentStateColor(paymentState).withOpacity(0.5)),
                                ),
                                child: Text(
                                  _getPaymentStateLabel(paymentState),
                                  style: TextStyle(
                                    color: _getPaymentStateColor(paymentState),
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(height: 1, color: Colors.white12),
                          const SizedBox(height: 16),
                          if (invoiceDateStr.isNotEmpty)
                            _buildDetailRow('Invoice Date', invoiceDateStr),
                          _buildDetailRow('Total Amount', currencyFormat.format(invoiceTotal)),
                          _buildDetailRow(
                            'Outstanding Balance', 
                            currencyFormat.format(invoiceResidual),
                            valueColor: invoiceResidual > 0 ? Colors.redAccent : Colors.greenAccent,
                          ),
                          if (invoice['payments_data'] != null && (invoice['payments_data'] as List).isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Divider(height: 1, color: Colors.white12),
                            const SizedBox(height: 16),
                            const Text(
                              'Invoice Payments',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white70),
                            ),
                            const SizedBox(height: 8),
                            ...(invoice['payments_data'] as List).map((p) {
                              final String journalName = (p['journal_id'] != null && p['journal_id'] is List)
                                  ? p['journal_id'][1]
                                  : 'Unknown Journal';
                              final double pAmount = (p['amount'] as num).toDouble();
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('  • $journalName', style: const TextStyle(color: Colors.white60, fontSize: 13)),
                                    Text(
                                      currencyFormat.format(pAmount), 
                                      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: Colors.white70)
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: valueColor ?? Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
