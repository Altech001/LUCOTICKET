import 'package:flutter/material.dart';
import 'package:lucoticket/models/routerconnection.dart';

class RouterConnection {
  final String ip;
  final String username;
  final String password;
  final String port;
  final String identity;
  final MikroTikAPI api;
  final DateTime connectedAt;

  RouterConnection({
    required this.ip,
    required this.username,
    required this.password,
    required this.port,
    required this.identity,
    required this.api,
    required this.connectedAt,
  });
}

class RouterProvider extends ChangeNotifier {
  RouterConnection? _connection;
  bool _isConnecting = false;
  String _lastError = '';

  // Logs and log stream
  final List<String> _logs = [];
  bool _logStreamRunning = false;
  String _logError = '';

  List<String> get logs => List.unmodifiable(_logs);
  String get logError => _logError;

  RouterConnection? get connection => _connection;
  bool get isConnected => _connection != null;
  bool get isConnecting => _isConnecting;
  String get lastError => _lastError;
  MikroTikAPI? get api => _connection?.api;

  String get routerIp => _connection?.ip ?? '';
  String get routerIdentity => _connection?.identity ?? '';
  String get routerUsername => _connection?.username ?? '';

  void setConnection(RouterConnection connection) {
    _connection = connection;
    _lastError = '';
    _isConnecting = false;
    notifyListeners();
    _startLogStream();
  }

  void _clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  Future<void> _startLogStream() async {
    _logStreamRunning = true;
    _logError = '';
    _clearLogs();
    final api = _connection?.api;
    if (api == null) {
      _logError = 'No API connection';
      notifyListeners();
      return;
    }
    try {
      api.sendSentence(['/log/print', 'follow=']);
      while (_logStreamRunning) {
        final sentence = await api.readSentence();
        if (!_logStreamRunning) break;
        if (sentence == null) break;
        if (sentence.isNotEmpty && sentence[0] == '!re') {
          String msg = '';
          String time = '';
          String topic = '';
          for (var item in sentence) {
            if (item.startsWith('=message=')) {
              msg = item.replaceFirst('=message=', '');
            }
            if (item.startsWith('=time=')) {
              time = item.replaceFirst('=time=', '');
            }
            if (item.startsWith('=topics=')) {
              topic = item.replaceFirst('=topics=', '');
            }
          }
          _logs.insert(
            0,
            '[${time.isNotEmpty ? time : '--:--:--'}] [${topic.isNotEmpty ? topic : 'log'}] $msg',
          );
          if (_logs.length > 200) _logs.removeLast();
          notifyListeners();
        } else if (sentence.isNotEmpty && sentence[0] == '!done') {
          break;
        }
      }
    } catch (e) {
      _logError = 'Failed to load logs: $e';
      notifyListeners();
    }
  }

  void stopLogStream() {
    _logStreamRunning = false;
  }

  void setConnecting(bool connecting) {
    _isConnecting = connecting;
    if (connecting) {
      _lastError = '';
    }
    notifyListeners();
  }

  void setError(String error) {
    _lastError = error;
    _isConnecting = false;
    notifyListeners();
  }

  void disconnect() async {
    stopLogStream();
    try {
      _connection?.api.disconnect();
    } catch (e) {
      print('Error during disconnect: $e');
    }
    _connection = null;
    _lastError = '';
    _isConnecting = false;
    notifyListeners();
  }

  Future<bool> testConnection() async {
    if (_connection?.api == null) return false;

    try {
      final responses = await _connection!.api
          .sendCommand('/system/resource/print')
          .timeout(const Duration(seconds: 10), onTimeout: () => null);

      return responses != null && responses.isNotEmpty;
    } catch (e) {
      _lastError = 'Connection test failed: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  // Send command through API with timeout
  Future<List<List<String>>?> sendCommand(
    String command, [
    Map<String, String>? arguments,
  ]) async {
    if (_connection?.api == null) {
      _lastError = 'No active connection';
      notifyListeners();
      return null;
    }

    try {
      return await _connection!.api
          .sendCommand(command, arguments)
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              print('Command $command timed out');
              return null;
            },
          );
    } catch (e) {
      _lastError = 'Command failed: ${e.toString()}';
      notifyListeners();
      return null;
    }
  }

  // Get connection status string
  String getConnectionStatus() {
    if (_isConnecting) return 'Connecting...';
    if (_connection != null) {
      return 'Connected to ${_connection!.ip}:${_connection!.port}';
    }
    if (_lastError.isNotEmpty) return 'Error: $_lastError';
    return 'Not connected';
  }

  // Get connection duration
  String getConnectionDuration() {
    if (_connection == null) return '';

    final duration = DateTime.now().difference(_connection!.connectedAt);
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds % 60}s';
    } else {
      return '${duration.inSeconds}s';
    }
  }

  // Check if connection is still alive
  Future<bool> isConnectionAlive() async {
    if (!isConnected) return false;

    try {
      final result = await sendCommand('/system/resource/print');
      return result != null;
    } catch (e) {
      return false;
    }
  }

  // Reconnect method
  Future<bool> reconnect() async {
    if (_connection == null) return false;

    setConnecting(true);

    try {
      // Create new API instance
      final api = MikroTikAPI(
        _connection!.ip,
        port: int.parse(_connection!.port),
      );

      // Connect
      bool connected = await api.connect(timeoutSeconds: 15);
      if (!connected) throw Exception('Failed to reconnect');

      // Login
      bool loginSuccess = await api.login(
        _connection!.username,
        _connection!.password,
      );
      if (!loginSuccess) {
        throw Exception('Authentication failed during reconnect');
      }

      // Update connection with new API
      final newConnection = RouterConnection(
        ip: _connection!.ip,
        username: _connection!.username,
        password: _connection!.password,
        port: _connection!.port,
        identity: _connection!.identity,
        api: api,
        connectedAt: DateTime.now(),
      );

      setConnection(newConnection);
      return true;
    } catch (e) {
      setError('Reconnection failed: ${e.toString()}');
      return false;
    }
  }
}
