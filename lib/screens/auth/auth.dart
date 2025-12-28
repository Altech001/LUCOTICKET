import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/inputfield.dart';
import 'package:lucoticket/components/labelinput.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerconnection.dart';
import 'package:lucoticket/core/router_storage.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class Routerauth extends StatefulWidget {
  const Routerauth({super.key});

  @override
  State<Routerauth> createState() => _RouterauthState();
}

class _RouterauthState extends State<Routerauth> with WidgetsBindingObserver {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _ipController = TextEditingController();
  final _portController = TextEditingController(text: '8728');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkConnectionOnStart();
  }

  Future<void> _checkConnectionOnStart() async {
    final provider = Provider.of<RouterProvider>(context, listen: false);
    if (provider.isConnected) {
      final isAlive = await provider.isConnectionAlive();
      if (!isAlive) {
        provider.disconnect();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final provider = Provider.of<RouterProvider>(context, listen: false);
      if (provider.isConnected) {
        provider.isConnectionAlive().then((isAlive) {
          if (!isAlive) {
            provider.reconnect();
          }
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _usernameController.dispose();
    _passwordController.dispose();
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  bool _isValidIp(String ip) {
    final regex = RegExp(r'^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$');
    if (!regex.hasMatch(ip)) return false;
    final parts = ip.split('.').map(int.parse).toList();
    return parts.every((part) => part >= 0 && part <= 255);
  }

  Future<void> _connectToRouter() async {
    final provider = Provider.of<RouterProvider>(context, listen: false);

    // Validate inputs
    if (_ipController.text.trim().isEmpty ||
        !_isValidIp(_ipController.text.trim())) {
      _showMessage('Invalid IP address', isError: true);
      return;
    }
    if (_usernameController.text.trim().isEmpty) {
      _showMessage('Username required', isError: true);
      return;
    }
    final port = int.tryParse(_portController.text.trim());
    if (port == null || port <= 0 || port > 65535) {
      _showMessage('Invalid port number', isError: true);
      return;
    }

    provider.setConnecting(true);

    try {
      final api = MikroTikAPI(_ipController.text.trim(), port: port);

      bool connected = await api
          .connect(timeoutSeconds: 15)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => throw TimeoutException('Connection timeout'),
          );

      if (!connected) throw Exception('Failed to connect');

      bool loginSuccess = await api
          .login(
            _usernameController.text.trim(),
            _passwordController.text.trim(),
          )
          .timeout(const Duration(seconds: 15));

      if (!loginSuccess) throw Exception('Authentication failed');

      // Get router identity
      String identity = '';
      try {
        final responses = await api
            .sendCommand('/system/identity/print')
            .timeout(const Duration(seconds: 10));
        if (responses != null && responses.isNotEmpty) {
          for (var response in responses) {
            for (var item in response) {
              if (item.startsWith('=name=')) {
                identity = item.substring(6);
                break;
              }
            }
          }
        }
      } catch (_) {}

      final connection = RouterConnection(
        ip: _ipController.text.trim(),
        username: _usernameController.text.trim(),
        password: _passwordController.text.trim(),
        port: _portController.text.trim(),
        identity: identity.isEmpty ? 'MikroTik Router' : identity,
        api: api,
        connectedAt: DateTime.now(),
      );

      provider.setConnection(connection);
      await RouterStorage.saveCredentials(connection);
      _showMessage('Connected successfully!');
    } catch (e) {
      provider.setConnecting(false);
      String error = e.toString();
      if (e is TimeoutException) {
        error = 'Connection timeout';
      } else if (error.contains('SocketException')) {
        error = 'Cannot reach router';
      } else if (error.contains('Authentication')) {
        error = 'Invalid credentials';
      }
      provider.setError(error);
      _showMessage(error, isError: true);
    }
  }

  Future<void> _testConnection() async {
    final provider = Provider.of<RouterProvider>(context, listen: false);
    if (!provider.isConnected) {
      _showMessage('Not connected', isError: true);
      return;
    }

    _showMessage('Testing connection...');
    bool result = await provider.testConnection();
    _showMessage(result ? 'Test successful!' : 'Test failed', isError: !result);
  }

  Future<void> _loadCredentials() async {
    final creds = await RouterStorage.loadCredentials();
    if (creds != null) {
      _ipController.text = creds['ip'] ?? '';
      _portController.text = creds['port'] ?? '8728';
      _usernameController.text = creds['username'] ?? '';
      _passwordController.text = creds['password'] ?? '';
      _showMessage('Credentials loaded');
    } else {
      _showMessage('No stored credentials', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.titilliumWeb()),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    return Consumer<RouterProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(CupertinoIcons.back),
            ),
            title: Text(
              'Router Connection',
              style: GoogleFonts.titilliumWeb(fontSize: 16),
            ),
            actions: [
              if (provider.isConnected)
                IconButton(
                  onPressed: _testConnection,
                  icon: const Icon(CupertinoIcons.dot_radiowaves_left_right),
                ),
              IconButton(
                onPressed: _loadCredentials,
                icon: const Icon(Icons.save_as_outlined),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Status Card
                if (provider.isConnected || provider.lastError.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12.0),
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: provider.isConnected
                          ? Colors.green.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: provider.isConnected ? Colors.green : Colors.red,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          provider.isConnected
                              ? Icons.check_circle
                              : Icons.error,
                          color: provider.isConnected
                              ? Colors.green
                              : Colors.red,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                provider.isConnected
                                    ? 'Connected'
                                    : 'Disconnected',
                                style: GoogleFonts.titilliumWeb(
                                  fontWeight: FontWeight.w600,
                                  color: provider.isConnected
                                      ? Colors.green[800]
                                      : Colors.red[800],
                                ),
                              ),
                              if (provider.routerIdentity.isNotEmpty)
                                Text(
                                  provider.routerIdentity,
                                  style: GoogleFonts.titilliumWeb(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                            ],
                          ),
                        ),

                        Image.asset(
                          provider.isConnected
                              ? 'lib/images/icon1.png'
                              : 'lib/images/icon2.png',
                          width: screenWidth < 400 ? 32 : 40,
                          height: screenWidth < 400 ? 32 : 40,
                          fit: BoxFit.contain,
                        ),
                      ],
                    ),
                  ),

                // Input Fields
                Inputfield(
                  hintext: 'IP Address (e.g., 192.168.88.1)',
                  obscure: false,
                  prefix: Icons.router,
                  controller: _ipController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Inputfield(
                        hintext: 'Username',
                        obscure: false,
                        prefix: Icons.person,
                        controller: _usernameController,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Labelnput(
                        controller: _portController,
                        hintText: 'Port',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Inputfield(
                  hintext: 'Password',
                  obscure: true,
                  prefix: Icons.lock,
                  controller: _passwordController,
                ),
                const Spacer(),

                // Connect Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: provider.isConnecting
                        ? null
                        : provider.isConnected
                        ? () {
                            provider.disconnect();
                            _showMessage('Disconnected');
                          }
                        : _connectToRouter,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: provider.isConnected
                          ? Colors.red
                          : discordAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    child: provider.isConnecting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            provider.isConnected ? 'Disconnect' : 'Connect',
                            style: GoogleFonts.titilliumWeb(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}
