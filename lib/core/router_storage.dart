import 'package:shared_preferences/shared_preferences.dart';
import 'package:lucoticket/models/routerprovider.dart';

class RouterStorage {
  static const _keyIp = 'router_ip';
  static const _keyUsername = 'router_username';
  static const _keyPassword = 'router_password';
  static const _keyPort = 'router_port';
  static const _keyIdentity = 'router_identity';

  static Future<void> saveCredentials(RouterConnection connection) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyIp, connection.ip);
    await prefs.setString(_keyUsername, connection.username);
    await prefs.setString(_keyPassword, connection.password);
    await prefs.setString(_keyPort, connection.port);
    await prefs.setString(_keyIdentity, connection.identity);
  }

  static Future<Map<String, String>?> loadCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final ip = prefs.getString(_keyIp);
    final username = prefs.getString(_keyUsername);
    final password = prefs.getString(_keyPassword);
    final port = prefs.getString(_keyPort);
    final identity = prefs.getString(_keyIdentity);
    if (ip != null &&
        username != null &&
        password != null &&
        port != null &&
        identity != null) {
      return {
        'ip': ip,
        'username': username,
        'password': password,
        'port': port,
        'identity': identity,
      };
    }
    return null;
  }

  static Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIp);
    await prefs.remove(_keyUsername);
    await prefs.remove(_keyPassword);
    await prefs.remove(_keyPort);
    await prefs.remove(_keyIdentity);
  }
}
