import 'package:flutter/material.dart';
import 'odoo_service.dart';

class AppProvider with ChangeNotifier {
  final OdooService _odoo = OdooService();
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;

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
      if (start != null) {
        domain.add(['date_order', '>=', start.toIso8601String().split('T').first + ' 00:00:00']);
      }
      if (end != null) {
        domain.add(['date_order', '<=', end.toIso8601String().split('T').first + ' 23:59:59']);
      }

      final orders = await _odoo.callKw(
        model: 'pos.order',
        method: 'search_read',
        args: [],
        kwargs: {
          'domain': domain,
          'fields': ['name', 'amount_total', 'payment_ids', 'date_order', 'config_id'],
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
      final kpRegex = RegExp(r'KP\d+');
      for (var name in configNames) {
        final match = kpRegex.stringMatch(name);
        if (match != null) {
          configToCode[name] = match;
        }
      }

      List<dynamic> directDomain = [['payment_type', '=', 'inbound']];
      if (start != null) {
        directDomain.add(['date', '>=', start.toIso8601String().split('T').first]);
      }
      if (end != null) {
        directDomain.add(['date', '<=', end.toIso8601String().split('T').first]);
      }

      final directPay = await _odoo.callKw(
        model: 'account.payment',
        method: 'search_read',
        args: [],
        kwargs: {
          'domain': directDomain,
          'fields': ['name', 'amount', 'date', 'partner_id', 'journal_id', 'create_uid'],
        },
      );
      List<Map<String, dynamic>> allPayments = List<Map<String, dynamic>>.from(directPay);

      List<int> partnerIds = allPayments
          .where((p) => p['partner_id'] != false)
          .map<int>((p) => p['partner_id'][0] as int)
          .toSet().toList();
      
      Map<int, String> partnerToRoute = {};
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
}
