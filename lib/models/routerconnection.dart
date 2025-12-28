import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'dart:async';

class MikroTikAPI {
  String host;
  int port;
  Socket? socket;
  int currentTag = 0;
  final List<int> _buffer = [];
  StreamSubscription<List<int>>? _subscription;
  final _dataController = StreamController<List<int>>.broadcast();

  MikroTikAPI(this.host, {this.port = 8728});

  /// Connect to MikroTik router
  Future<bool> connect({int timeoutSeconds = 10}) async {
    try {
      print('Connecting to $host:$port...');
      socket = await Socket.connect(
        host,
        port,
        timeout: Duration(seconds: timeoutSeconds),
      );
      socket!.setOption(SocketOption.tcpNoDelay, true);

      // Set up the socket data handling
      _subscription = socket!.listen(
        (data) {
          _buffer.addAll(data);
          _dataController.add(data);
        },
        onError: (error) {
          print('Socket error: $error');
          _dataController.addError(error);
        },
        onDone: () {
          print('Socket closed');
          _dataController.close();
        },
      );

      return true;
    } catch (e) {
      print('Connection error: $e');
      return false;
    }
  }

  /// Disconnect from router
  void disconnect() {
    _subscription?.cancel();
    _subscription = null;
    _dataController.close();
    socket?.destroy();
    socket = null;
    _buffer.clear();
  }

  /// Encode length for MikroTik API protocol
  Uint8List encodeLength(int length) {
    if (length < 0x80) {
      return Uint8List.fromList([length]);
    } else if (length < 0x4000) {
      return Uint8List.fromList([length >> 8 | 0x80, length & 0xFF]);
    } else if (length < 0x200000) {
      return Uint8List.fromList([
        length >> 16 | 0xC0,
        length >> 8 & 0xFF,
        length & 0xFF,
      ]);
    } else if (length < 0x10000000) {
      return Uint8List.fromList([
        length >> 24 | 0xE0,
        length >> 16 & 0xFF,
        length >> 8 & 0xFF,
        length & 0xFF,
      ]);
    } else {
      return Uint8List.fromList([
        0xF0,
        length >> 24 & 0xFF,
        length >> 16 & 0xFF,
        length >> 8 & 0xFF,
        length & 0xFF,
      ]);
    }
  }


  /// Send a sentence to the router
  void sendSentence(List<String> words) {
    for (String word in words) {
      sendWord(word);
    }
    sendWord('');
  }

  /// Send a word to the router
  void sendWord(String word) {
    final wordBytes = utf8.encode(word);
    final lengthBytes = encodeLength(wordBytes.length);

    socket!.add(lengthBytes);
    socket!.add(wordBytes);
  }

  /// Read a sentence from the router
  Future<List<String>?> readSentence() async {
    List<String> sentence = [];

    while (true) {
      String? word = await readWord();
      if (word == null) return null;
      if (word.isEmpty) break;
      sentence.add(word);
    }

    return sentence;
  }

  /// Read exact number of bytes from socket
  Future<Uint8List?> _readBytes(int count) async {
    if (socket == null) return null;

    try {
      // If we already have enough data, return it immediately
      if (_buffer.length >= count) {
        final result = Uint8List.fromList(_buffer.take(count).toList());
        _buffer.removeRange(0, count);
        return result;
      }

      // Create a completer to wait for enough data
      final completer = Completer<Uint8List>();
      StreamSubscription<List<int>>? subscription;

      // Start timeout timer
      final timer = Timer(Duration(seconds: 10), () {
        subscription?.cancel();
        if (!completer.isCompleted) {
          completer.completeError(TimeoutException('Read timeout'));
        }
      });

      // Listen for data
      subscription = _dataController.stream.listen(
        (data) {
          if (_buffer.length >= count && !completer.isCompleted) {
            subscription?.cancel();
            timer.cancel();
            final result = Uint8List.fromList(_buffer.take(count).toList());
            _buffer.removeRange(0, count);
            completer.complete(result);
          }
        },
        onError: (error) {
          timer.cancel();
          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        },
        onDone: () {
          timer.cancel();
          if (!completer.isCompleted) {
            if (_buffer.length >= count) {
              final result = Uint8List.fromList(_buffer.take(count).toList());
              _buffer.removeRange(0, count);
              completer.complete(result);
            } else {
              completer.completeError('Connection closed');
            }
          }
        },
      );

      return await completer.future;
    } catch (e) {
      print('Error reading bytes: $e');
      return null;
    }
  }

  /// Read a word from the router
  Future<String?> readWord() async {
    try {
      // Read first byte to determine length
      final firstByte = await _readBytes(1);
      if (firstByte == null) return null;

      int b = firstByte[0];
      int length;
      int additionalBytes = 0;

      if (b < 0x80) {
        length = b;
      } else if (b < 0xC0) {
        additionalBytes = 1;
        final next = await _readBytes(additionalBytes);
        if (next == null) return null;
        length = ((b & 0x7F) << 8) + next[0];
      } else if (b < 0xE0) {
        additionalBytes = 2;
        final next = await _readBytes(additionalBytes);
        if (next == null) return null;
        length = ((b & 0x1F) << 16) + (next[0] << 8) + next[1];
      } else if (b < 0xF0) {
        additionalBytes = 3;
        final next = await _readBytes(additionalBytes);
        if (next == null) return null;
        length =
            ((b & 0x0F) << 24) + (next[0] << 16) + (next[1] << 8) + next[2];
      } else {
        additionalBytes = 4;
        final next = await _readBytes(additionalBytes);
        if (next == null) return null;
        length = (next[0] << 24) + (next[1] << 16) + (next[2] << 8) + next[3];
      }

      if (length == 0) return '';

      // Read word data
      final wordBytes = await _readBytes(length);
      if (wordBytes == null) return null;

      return utf8.decode(wordBytes, allowMalformed: true);
    } catch (e) {
      print('Error reading word: $e');
      return null;
    }
  }

  /// Login to MikroTik router
  Future<bool> login(String username, String password) async {
    try {
      print('Logging in as $username...');

      // Send login command
      sendSentence(['/login', '=name=$username', '=password=$password']);

      // Read response
      List<String>? response = await readSentence();
      if (response == null) return false;

      if (response.isNotEmpty && response[0] == '!done') {
        print('✓ API login successful!');
        return true;
      } else if (response.isNotEmpty && response[0] == '!trap') {
        print('✗ Login failed: $response');
        return false;
      } else {
        print('Unexpected response: $response');
        return false;
      }
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  /// Send a command to the router
  Future<List<List<String>>?> sendCommand(
    String command, [
    Map<String, String>? arguments,
  ]) async {
    try {
      List<String> sentence = [command];
      if (arguments != null) {
        for (var entry in arguments.entries) {
          sentence.add('=${entry.key}=${entry.value}');
        }
      }

      sendSentence(sentence);

      // Read all responses
      List<List<String>> responses = [];
      while (true) {
        List<String>? response = await readSentence();
        if (response == null) break;

        responses.add(response);

        if (response.isNotEmpty &&
            (response[0] == '!done' || response[0] == '!trap')) {
          break;
        }
      }

      return responses;
    } catch (e) {
      print('Command error: $e');
      return null;
    }
  }
}