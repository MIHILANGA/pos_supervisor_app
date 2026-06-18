import 'package:flutter/material.dart';
import 'odoo_service.dart';

class AppProvider with ChangeNotifier {
  final OdooService _odoo = OdooService();
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
    end: DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
  );
  DateTimeRange get selectedDateRange => _selectedDateRange;

  List<Map<String, dynamic>> _posOrders = [];
  List<Map<String, dynamic>> get posOrders => _posOrders;

  List<Map<String, dynamic>> _directPayments = [];
  List<Map<String, dynamic>> get directPayments => _directPayments;

  Map<String, double> _paymentMethodTotals = {};
  Map<String, double> get paymentMethodTotals => _paymentMethodTotals;

  Map<String, double> _directPaymentTotals = {};
  Map<String, double> get directPaymentTotals => _directPaymentTotals;

  Map<String, Map<String, double>> _configWiseTotals = {};
  Map<String, Map<String, double>> get configWiseTotals => _configWiseTotals;

  List<String> _assignedConfigNames = [];
  List<String> get assignedConfigNames => _assignedConfigNames;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> fetchDashboardData({DateTime? start, DateTime? end}) async {
    if (start != null && end != null) {
      _selectedDateRange = DateTimeRange(start: start, end: end);
    }
    setLoading(true);
    try {
      final userData = await _odoo.callKw(
        model: 'res.users',
        method: 'read',
        args: [[_odoo.uid], ['assigned_pos_config_ids']],
      );

      List<int> configIds = List<int>.from(userData[0]['assigned_pos_config_ids']);
      if (configIds.isEmpty) {
        _posOrders = [];
        _paymentMethodTotals = {};
        _configWiseTotals = {};
        _directPayments = [];
        _directPaymentTotals = {};
        setLoading(false);
        return;
      }

      List<dynamic> domain = [['config_id', 'in', configIds]];
      domain.add(['date_order', '>=', _selectedDateRange.start.toIso8601String().split('T').first + ' 00:00:00']);
      domain.add(['date_order', '<=', _selectedDateRange.end.toIso8601String().split('T').first + ' 23:59:59']);

      final orders = await _odoo.callKw(
        model: 'pos.order',
        method: 'search_read',
        args: [],
        kwargs: {
          'domain': domain,
          'fields': ['name', 'amount_total', 'payment_ids', 'date_order', 'config_id', 'session_id', 'state', 'partner_id', 'account_move'],
        },
      );
      _posOrders = List<Map<String, dynamic>>.from(orders);

      List<int> orderIds = _posOrders.map((e) => e['id'] as int).toList();
      Map<int, String> orderToConfig = {for (var o in _posOrders) o['id']: o['config_id'][1]};

      if (orderIds.isNotEmpty) {
        final payments = await _odoo.callKw(
          model: 'pos.payment',
          method: 'search_read',
          args: [],
          kwargs: {
            'domain': [['pos_order_id', 'in', orderIds]],
            'fields': ['amount', 'payment_method_id', 'pos_order_id'],
          },
        );

        _paymentMethodTotals = {};
        _configWiseTotals = {};

        for (var p in payments) {
          String rawMethodName = p['payment_method_id'][1];
          String methodName = rawMethodName;
          
          if (rawMethodName.toLowerCase().contains('cash')) {
            methodName = 'Cash';
          } else if (rawMethodName.toLowerCase().contains('credit')) {
            methodName = 'Credit Payment';
          }

          double amount = p['amount'] is int ? (p['amount'] as int).toDouble() : p['amount'];
          int oId = p['pos_order_id'][0];
          String configName = orderToConfig[oId] ?? 'Unknown';

          _paymentMethodTotals[methodName] = (_paymentMethodTotals[methodName] ?? 0) + amount;
          _configWiseTotals[configName] ??= {};
          _configWiseTotals[configName]![methodName] = (_configWiseTotals[configName]![methodName] ?? 0) + amount;
        }
      } else {
        _paymentMethodTotals = {};
        _configWiseTotals = {};
      }

      final posConfigs = await _odoo.callKw(
        model: 'pos.config',
        method: 'read',
        args: [configIds, ['name']],
      );
      List<String> configNames = posConfigs.map<String>((c) => (c['name'] as String)).toList();
      Map<String, String> configToCode = {};
      final codeRegex = RegExp(r'[A-Z]+\d+');
      for (var name in configNames) {
        final match = codeRegex.stringMatch(name);
        if (match != null) {
          configToCode[name] = match;
        }
      }

      List<dynamic> directDomain = [['payment_type', '=', 'inbound']];
      directDomain.add(['date', '>=', _selectedDateRange.start.toIso8601String().split('T').first]);
      directDomain.add(['date', '<=', _selectedDateRange.end.toIso8601String().split('T').first]);

      List<Map<String, dynamic>> allPayments = [];
      Map<int, String> partnerToRoute = {};

      try {
        final directPay = await _odoo.callKw(
          model: 'account.payment',
          method: 'search_read',
          args: [],
          kwargs: {
            'domain': directDomain,
            'fields': ['name', 'amount', 'date', 'partner_id', 'journal_id', 'create_uid'],
          },
        );
        allPayments = List<Map<String, dynamic>>.from(directPay);

        List<int> partnerIds = allPayments
            .where((p) => p['partner_id'] != false)
            .map<int>((p) => p['partner_id'][0] as int)
            .toSet().toList();
        
        if (partnerIds.isNotEmpty) {
          final partners = await _odoo.callKw(
            model: 'res.partner',
            method: 'read',
            args: [partnerIds, ['route_id']],
          );
          for (var p in partners) {
            if (p['route_id'] != false) {
              partnerToRoute[p['id']] = p['route_id'][1];
            }
          }
        }
      } catch (e) {
        print('Direct payments fetch error: $e');
      }

      _directPayments = [];
      _directPaymentTotals = {};
      
      for (var p in allPayments) {
        String? attributedConfig;
        String creatorName = p['create_uid'][1];
        String journalName = p['journal_id'][1];
        int? partnerId = p['partner_id'] != false ? p['partner_id'][0] : null;
        String? routeName = partnerId != null ? partnerToRoute[partnerId] : null;

        for (var entry in configToCode.entries) {
          String cName = entry.key;
          String code = entry.value;

          bool codeMatch = creatorName.contains(code) || 
                           journalName.contains(code) || 
                           (routeName != null && routeName.contains(code));
          
          bool nameMatch = creatorName == cName || 
                           journalName.contains(cName) || 
                           (routeName != null && routeName == cName);

          if (codeMatch || nameMatch) {
            attributedConfig = cName;
            break;
          }
        }

        if (attributedConfig != null) {
          _directPayments.add(p);
          String normJournal = journalName;
          if (journalName.toLowerCase().contains('cash')) normJournal = 'Cash';
          else if (journalName.toLowerCase().contains('credit')) normJournal = 'Credit Payment';
          
          double amount = p['amount'] is int ? (p['amount'] as int).toDouble() : p['amount'];
          _directPaymentTotals[normJournal] = (_directPaymentTotals[normJournal] ?? 0) + amount;

          _configWiseTotals[attributedConfig] ??= {};
          String displayType = 'DP: $normJournal';
          _configWiseTotals[attributedConfig]![displayType] = (_configWiseTotals[attributedConfig]![displayType] ?? 0) + amount;
        }
      }
      
      _assignedConfigNames = configNames;

    } catch (e) {
      print('Data fetch error: $e');
    } finally {
      setLoading(false);
    }
  }

  List<Map<String, dynamic>> _routeCustomers = [];
  List<Map<String, dynamic>> get routeCustomers => _routeCustomers;

  bool _isCustomersLoading = false;
  bool get isCustomersLoading => _isCustomersLoading;

  Future<void> fetchRouteCustomers() async {
    _isCustomersLoading = true;
    notifyListeners();
    try {
      final userData = await _odoo.callKw(
        model: 'res.users',
        method: 'read',
        args: [[_odoo.uid], ['assigned_pos_config_ids']],
      );

      List<int> configIds = List<int>.from(userData[0]['assigned_pos_config_ids']);
      if (configIds.isEmpty) {
        _routeCustomers = [];
        _isCustomersLoading = false;
        notifyListeners();
        return;
      }

      final posConfigs = await _odoo.callKw(
        model: 'pos.config',
        method: 'read',
        args: [configIds, ['name']],
      );
      List<String> configNames = posConfigs.map<String>((c) => (c['name'] as String)).toList();
      
      Map<String, String> configToCode = {};
      final codeRegex = RegExp(r'[A-Z]+\d+');
      for (var name in configNames) {
        final match = codeRegex.stringMatch(name);
        if (match != null) {
          configToCode[name] = match;
        }
      }

      if (configToCode.isEmpty) {
        _routeCustomers = [];
        _isCustomersLoading = false;
        notifyListeners();
        return;
      }

      List<dynamic> domain = [['credit', '>', 0]];
      int numOperators = configToCode.length - 1;
      for (int i = 0; i < numOperators; i++) {
        domain.add('|');
      }
      for (var code in configToCode.values) {
        domain.add(['route_id', 'ilike', '%$code%']);
      }

      final partners = await _odoo.callKw(
        model: 'res.partner',
        method: 'search_read',
        args: [],
        kwargs: {
          'domain': domain,
          'fields': ['name', 'credit', 'route_id', 'phone', 'mobile', 'email'],
        },
      );

      _routeCustomers = List<Map<String, dynamic>>.from(partners);
    } catch (e) {
      print('Error fetching route customers: $e');
      _routeCustomers = [];
    } finally {
      _isCustomersLoading = false;
      notifyListeners();
    }
  }

  Map<String, List<Map<String, dynamic>>> _productSalesReport = {};
  Map<String, List<Map<String, dynamic>>> get productSalesReport => _productSalesReport;

  bool _isReportLoading = false;
  bool get isReportLoading => _isReportLoading;

  Future<void> fetchProductSalesReport({DateTime? start, DateTime? end}) async {
    if (start != null && end != null) {
      _selectedDateRange = DateTimeRange(start: start, end: end);
    }
    _isReportLoading = true;
    notifyListeners();
    try {
      final userData = await _odoo.callKw(
        model: 'res.users',
        method: 'read',
        args: [[_odoo.uid], ['assigned_pos_config_ids']],
      );

      List<int> configIds = List<int>.from(userData[0]['assigned_pos_config_ids']);
      if (configIds.isEmpty) {
        _productSalesReport = {};
        _isReportLoading = false;
        notifyListeners();
        return;
      }

      final posConfigs = await _odoo.callKw(
        model: 'pos.config',
        method: 'read',
        args: [configIds, ['name']],
      );
      List<String> configNames = posConfigs.map<String>((c) => (c['name'] as String)).toList();

      List<dynamic> orderDomain = [
        ['config_id', 'in', configIds],
        ['state', 'in', ['paid', 'done', 'invoiced']],
      ];
      orderDomain.add(['date_order', '>=', _selectedDateRange.start.toIso8601String().split('T').first + ' 00:00:00']);
      orderDomain.add(['date_order', '<=', _selectedDateRange.end.toIso8601String().split('T').first + ' 23:59:59']);

      final orders = await _odoo.callKw(
        model: 'pos.order',
        method: 'search_read',
        args: [],
        kwargs: {
          'domain': orderDomain,
          'fields': ['config_id'],
        },
      );

      _productSalesReport = {for (var name in configNames) name: []};

      if (orders != null && orders is List && orders.isNotEmpty) {
        List<int> orderIds = orders.map((o) => o['id'] as int).toList();
        Map<int, String> orderIdToConfigName = {
          for (var o in orders) o['id'] as int: o['config_id'][1] as String
        };

        final response = await _odoo.callKw(
          model: 'pos.order.line',
          method: 'search_read',
          args: [],
          kwargs: {
            'domain': [['order_id', 'in', orderIds]],
            'fields': [
              'product_id', 
              'qty', 
              'price_unit', 
              'price_subtotal_incl', 
              'discount', 
              'order_id'
            ],
          },
        );

        if (response != null && response is List) {
          final Set<int> productIds = {};
          for (var rawLine in response) {
            final Map<String, dynamic> line = Map<String, dynamic>.from(rawLine);
            if (line['product_id'] != null && line['product_id'] is List && line['product_id'].isNotEmpty) {
              productIds.add(line['product_id'][0] as int);
            }
          }

          final Map<int, double> productListPrices = {};
          if (productIds.isNotEmpty) {
            try {
              final productsData = await _odoo.callKw(
                model: 'product.product',
                method: 'read',
                args: [productIds.toList(), ['list_price']],
              );
              for (var p in productsData) {
                final int pId = p['id'] as int;
                final double listPrice = p['list_price'] is num ? (p['list_price'] as num).toDouble() : 0.0;
                productListPrices[pId] = listPrice;
              }
            } catch (e) {
              print('Error fetching product list prices: $e');
            }
          }

          Map<String, Map<String, Map<String, dynamic>>> groupedData = {};
          for (var name in configNames) {
            groupedData[name] = {};
          }

          for (var rawLine in response) {
            final Map<String, dynamic> line = Map<String, dynamic>.from(rawLine);
            if (line['order_id'] == null || line['order_id'] is! List) continue;
            
            final int orderId = line['order_id'][0];
            final String configName = orderIdToConfigName[orderId] ?? 'Unknown Config';
            
            if (line['product_id'] == null || line['product_id'] is! List) continue;
            final int productId = line['product_id'][0] as int;
            final String productName = line['product_id'][1];

            final double qty = (line['qty'] as num).toDouble();
            final double priceUnit = (line['price_unit'] as num).toDouble();
            final double priceSubtotalIncl = (line['price_subtotal_incl'] as num).toDouble();
            final double discountPercent = (line['discount'] as num).toDouble();
            
            final double listPrice = productListPrices[productId] ?? 0.0;

            final Map<String, Map<String, dynamic>> configProducts = groupedData.putIfAbsent(configName, () => {});
            final Map<String, dynamic> data = configProducts.putIfAbsent(productName, () => {
              'sales_qty': 0.0,
              'sales_value': 0.0,
              'refund_qty_item': 0.0,
              'refund_val_item': 0.0,
              'refund_qty_cash': 0.0,
              'refund_val_cash': 0.0,
              'discount_total_amount': 0.0,
            });

            if (qty > 0 && priceUnit > 0) {
              data['sales_qty'] += qty;
              data['sales_value'] += priceSubtotalIncl;
              data['discount_total_amount'] += (priceUnit * qty * discountPercent / 100);
            } else if (qty < 0) {
              if (priceUnit == 0) {
                data['refund_qty_item'] += qty;
                double unitPrice = listPrice > 0 ? listPrice : 0.0;
                data['refund_val_item'] += (qty * unitPrice);
              } else if (priceUnit > 0) {
                data['refund_qty_cash'] += qty;
                data['refund_val_cash'] += priceSubtotalIncl;
              }
            }
          }

          groupedData.forEach((configName, configProducts) {
            final List<Map<String, dynamic>> productList = [];
            configProducts.forEach((productName, data) {
              final double salesQty = data['sales_qty'];
              final double salesValue = data['sales_value'];
              final double refundQtyItem = data['refund_qty_item'];
              final double refundValItem = data['refund_val_item'];
              final double refundQtyCash = data['refund_qty_cash'];
              final double refundValCash = data['refund_val_cash'];
              final double discountTotalAmount = data['discount_total_amount'];

              final double totalRefundQty = refundQtyItem + refundQtyCash;
              final double totalRefundValue = refundValItem + refundValCash;
              final double totalQty = salesQty + refundQtyItem.abs() + refundQtyCash.abs();
              final double actualSales = salesValue - totalRefundValue.abs();
              final double refundPercentage = actualSales != 0 ? (totalRefundValue.abs() / actualSales.abs() * 100) : 0.0;
              final double discountPercentage = actualSales != 0 ? (discountTotalAmount.abs() / actualSales.abs() * 100) : 0.0;
              final double averagePrice = totalQty != 0 ? (actualSales / totalQty) : 0.0;

              productList.add({
                'product_name': productName,
                'sales_qty': salesQty,
                'sales_value': salesValue,
                'refund_qty_item': refundQtyItem,
                'refund_val_item': refundValItem,
                'refund_qty_cash': refundQtyCash,
                'refund_val_cash': refundValCash,
                'total_refund_qty': totalRefundQty,
                'total_refund_value': totalRefundValue,
                'refund_percentage': refundPercentage,
                'total_qty': totalQty,
                'actual_sales': actualSales,
                'discount_total_amount': discountTotalAmount,
                'discount_percentage': discountPercentage,
                'average_price': averagePrice,
              });
            });
            productList.sort((a, b) => (a['product_name'] as String).compareTo(b['product_name'] as String));
            _productSalesReport[configName] = productList;
          });
        }
      }
    } catch (e) {
      print('Error fetching product sales report: $e');
      _productSalesReport = {};
    } finally {
      _isReportLoading = false;
      notifyListeners();
    }
  }
}
