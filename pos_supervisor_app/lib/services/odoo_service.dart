import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OdooService {
  String? baseUrl;
  String? db;
  String? sessionID;
  int? uid;
  String? userName;

  static final OdooService _instance = OdooService._internal();

  factory OdooService() {
    return _instance;
  }

  OdooService._internal();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString('baseUrl');
    db = prefs.getString('db');
    sessionID = prefs.getString('sessionID');
    uid = prefs.getInt('uid');
    userName = prefs.getString('userName');
  }

  Future<void> setConfig(String url) async {
    String host = url.replaceAll(RegExp(r'^https?://'), '').replaceAll(RegExp(r'/$'), '');
    
    baseUrl = 'http://$host'; 
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('baseUrl', baseUrl!);
  }

  Future<List<String>> getDatabases() async {
    if (baseUrl == null) return [];
    
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/jsonrpc'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'jsonrpc': '2.0',
          'method': 'call',
          'params': {
            'service': 'db',
            'method': 'list',
            'args': [],
          },
          'id': DateTime.now().millisecondsSinceEpoch,
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (data['result'] != null) {
        return List<String>.from(data['result']);
      }
    } catch (e) {
      print('Error fetching databases: $e');
    }
    return [];
  }

  Future<bool> login(String database, String login, String password) async {
    db = database;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/web/session/authenticate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'jsonrpc': '2.0',
          'params': {
            'db': db,
            'login': login,
            'password': password,
          },
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (data['result'] != null && data['result']['uid'] != null) {
        uid = data['result']['uid'];
        userName = data['result']['name'];
        String? rawCookie = response.headers['set-cookie'];
        if (rawCookie != null) {
          int index = rawCookie.indexOf('session_id=');
          if (index != -1) {
            sessionID = rawCookie.substring(index + 11).split(';').first;
          }
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('db', db!);
        await prefs.setInt('uid', uid!);
        await prefs.setString('userName', userName!);
        if (sessionID != null) {
          await prefs.setString('sessionID', sessionID!);
        }
        return true;
      }
    } catch (e) {
      print('Login error: $e');
    }
    return false;
  }

  Future<dynamic> callKw({
    required String model,
    required String method,
    required List args,
    Map<String, dynamic>? kwargs,
  }) async {
    if (baseUrl == null || db == null || sessionID == null) return null;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/web/dataset/call_kw'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': 'session_id=$sessionID',
        },
        body: jsonEncode({
          'jsonrpc': '2.0',
          'method': 'call',
          'params': {
            'model': model,
            'method': method,
            'args': args,
            'kwargs': kwargs ?? {},
          },
          'id': DateTime.now().millisecondsSinceEpoch,
        }),
      );

      final data = jsonDecode(response.body);
      if (data['error'] != null) {
        throw data['error']['message'] ?? 'Odoo Error';
      }
      return data['result'];
    } catch (e) {
      print('RPC Error: $e');
      rethrow;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    baseUrl = null;
    db = null;
    sessionID = null;
    uid = null;
    userName = null;
  }
}
