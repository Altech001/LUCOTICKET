import 'dart:async';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucoticket/models/routerconnection.dart';

// Message types for isolate communication
abstract class IsolateMessage {}

class StartLogStreamMessage extends IsolateMessage {
  final String ip;
  final int port;
  final String username;
  final String password;
  final SendPort sendPort;

  StartLogStreamMessage({
    required this.ip,
    required this.port,
    required this.username,
    required this.password,
    required this.sendPort,
  });
}

class StopLogStreamMessage extends IsolateMessage {}

class LogDataMessage extends IsolateMessage {
  final String logEntry;
  LogDataMessage(this.logEntry);
}

class LogErrorMessage extends IsolateMessage {
  final String error;
  LogErrorMessage(this.error);
}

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

  // Background log streaming
  final List<String> _logs = [];
  final StreamController<String> _logController =
      StreamController<String>.broadcast();
  bool _logStreamActive = false;
  String _logError = '';

  // Isolate handling
  Isolate? _logIsolate;
  ReceivePort? _receivePort;
  SendPort? _sendPort;
  Timer? _connectionCheckTimer;

  // Getters
  List<String> get logs => List.unmodifiable(_logs);
  Stream<String> get logStream => _logController.stream;
  String get logError => _logError;
  bool get isLogStreamActive => _logStreamActive;

  RouterConnection? get connection => _connection;
  bool get isConnected => _connection != null;
  bool get isConnecting => _isConnecting;
  String get lastError => _lastError;
  MikroTikAPI? get api => _connection?.api;

  String get routerIp => _connection?.ip ?? '';
  String get routerIdentity => _connection?.identity ?? '';
  String get routerUsername => _connection?.username ?? '';

  @override
  void dispose() {
    _stopBackgroundLogStream();
    _connectionCheckTimer?.cancel();
    _logController.close();
    super.dispose();
  }

  void setConnection(RouterConnection connection) {
    _connection = connection;
    _lastError = '';
    _isConnecting = false;
    notifyListeners();

    // Start background log stream
    _startBackgroundLogStream();

    // Start connection health check
    _startConnectionHealthCheck();
  }

  void _clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  // Background log stream using isolates
  Future<void> _startBackgroundLogStream() async {
    if (_logStreamActive || _connection == null) return;

    _logStreamActive = true;
    _logError = '';
    _clearLogs();

    try {
      // Create receive port for communication
      _receivePort = ReceivePort();

      // Spawn isolate for log streaming
      _logIsolate = await Isolate.spawn(
        _logStreamIsolate,
        _receivePort!.sendPort,
      );

      // Listen for messages from isolate
      _receivePort!.listen((message) {
        if (message is SendPort) {
          _sendPort = message;
          // Send start command to isolate
          _sendPort!.send(
            StartLogStreamMessage(
              ip: _connection!.ip,
              port: int.parse(_connection!.port),
              username: _connection!.username,
              password: _connection!.password,
              sendPort: _receivePort!.sendPort,
            ),
          );
        } else if (message is LogDataMessage) {
          _addLogEntry(message.logEntry);
        } else if (message is LogErrorMessage) {
          _setLogError(message.error);
        }
      });
    } catch (e) {
      _setLogError('Failed to start background log stream: $e');
      _logStreamActive = false;
    }
  }

  void _addLogEntry(String logEntry) {
    if (!_logStreamActive) return;

    _logs.insert(0, logEntry);
    if (_logs.length > 200) _logs.removeLast();

    _logController.add(logEntry);
    notifyListeners();
  }

  void _setLogError(String error) {
    _logError = error;
    _logStreamActive = false;
    notifyListeners();
  }

  void _stopBackgroundLogStream() {
    if (!_logStreamActive) return;

    _logStreamActive = false;

    // Send stop message to isolate
    _sendPort?.send(StopLogStreamMessage());

    // Clean up isolate and ports
    _logIsolate?.kill(priority: Isolate.immediate);
    _receivePort?.close();

    _logIsolate = null;
    _receivePort = null;
    _sendPort = null;
  }

  // Static isolate function for log streaming
  static void _logStreamIsolate(SendPort mainSendPort) async {
    final receivePort = ReceivePort();
    mainSendPort.send(receivePort.sendPort);

    MikroTikAPI? api;
    bool streamRunning = false;

    await for (final message in receivePort) {
      if (message is StartLogStreamMessage) {
        try {
          // Create API connection in isolate
          api = MikroTikAPI(message.ip, port: message.port);

          bool connected = await api.connect(timeoutSeconds: 15);
          if (!connected) {
            message.sendPort.send(
              LogErrorMessage('Failed to connect to router'),
            );
            continue;
          }

          bool loginSuccess = await api.login(
            message.username,
            message.password,
          );
          if (!loginSuccess) {
            message.sendPort.send(LogErrorMessage('Authentication failed'));
            continue;
          }

          streamRunning = true;

          // Start log streaming
          api.sendSentence(['/log/print', '=follow=']);

          while (streamRunning) {
            try {
              final sentence = await api.readSentence();
              // if (!streamRunning) ;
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

                final logEntry =
                    '[${time.isNotEmpty ? time : '--:--:--'}] [${topic.isNotEmpty ? topic : 'log'}] $msg';
                message.sendPort.send(LogDataMessage(logEntry));
              } else if (sentence.isNotEmpty && sentence[0] == '!done') {
                break;
              }
            } catch (e) {
              if (streamRunning) {
                message.sendPort.send(LogErrorMessage('Log stream error: $e'));
              }
              break;
            }
          }
        } catch (e) {
          message.sendPort.send(
            LogErrorMessage('Log stream initialization error: $e'),
          );
        }
      } else if (message is StopLogStreamMessage) {
        streamRunning = false;
        try {
          api?.disconnect();
        } catch (e) {
          // Ignore disconnect errors
        }
        break;
      }
    }

    receivePort.close();
  }

  // Connection health check
  void _startConnectionHealthCheck() {
    _connectionCheckTimer?.cancel();
    _connectionCheckTimer = Timer.periodic(const Duration(minutes: 5), (
      timer,
    ) async {
      if (!isConnected) {
        timer.cancel();
        return;
      }

      final isAlive = await isConnectionAlive();
      if (!isAlive) {
        _setConnectionError('Connection lost - attempting to reconnect...');
        for (int attempt = 1; attempt <= 3; attempt++) {
          final reconnected = await reconnect();
          if (reconnected) {
            _lastError = '';
            notifyListeners();
            break;
          } else if (attempt < 3) {
            await Future.delayed(const Duration(seconds: 5));
          } else {
            _setConnectionError('Reconnection failed after 3 attempts');
            timer.cancel();
          }
        }
      } else {
        // Clear any previous error messages if the connection is alive
        if (_lastError.isNotEmpty) {
          _lastError = '';
          notifyListeners();
        }
      }
    });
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

  void _setConnectionError(String error) {
    _lastError = error;
    notifyListeners();
  }

  void disconnect() async {
    _connectionCheckTimer?.cancel();
    _stopBackgroundLogStream();

    try {
      _connection?.api.disconnect();
    } catch (e) {
      debugPrint('Error during disconnect: $e');
    }

    _connection = null;
    _lastError = '';
    _isConnecting = false;
    _clearLogs();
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
              debugPrint('Command $command timed out');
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
    _stopBackgroundLogStream();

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

  // Manual log refresh (for UI pull-to-refresh)
  Future<void> refreshLogs() async {
    if (_logStreamActive) {
      _stopBackgroundLogStream();
      await Future.delayed(const Duration(milliseconds: 500));
      _startBackgroundLogStream();
    }
  }

  // Get log statistics
  Map<String, int> getLogStats() {
    final stats = <String, int>{};
    for (final log in _logs) {
      // Extract topic from log entry
      final topicMatch = RegExp(r'\[([^\]]+)\].*?\[([^\]]+)\]').firstMatch(log);
      if (topicMatch != null && topicMatch.groupCount >= 2) {
        final topic = topicMatch.group(2)!;
        stats[topic] = (stats[topic] ?? 0) + 1;
      }
    }
    return stats;
  }
}
