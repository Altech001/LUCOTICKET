import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/labelinput.dart';
import 'package:lucoticket/components/lucobutton.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class Pingscreen extends StatefulWidget {
  const Pingscreen({super.key});

  @override
  State<Pingscreen> createState() => _PingscreenState();
}

class _PingscreenState extends State<Pingscreen> {
  final TextEditingController hostController = TextEditingController();
  final TextEditingController countController = TextEditingController();
  List<Map<String, String>> pingResults = [];
  bool isPinging = false;
  String errorMessage = '';

  @override
  void dispose() {
    hostController.dispose();
    countController.dispose();
    super.dispose();
  }

  Future<void> _runPingTest(RouterProvider routerProvider) async {
    if (!routerProvider.isConnected || routerProvider.connection == null) {
      _showError('No router connected. Please connect to a router first.');
      return;
    }

    final host = hostController.text.trim();
    final count = int.tryParse(countController.text.trim()) ?? 4;

    if (host.isEmpty) {
      _showError('Please enter a valid host (e.g., 8.8.8.8).');
      return;
    }
    if (count < 1 || count > 100) {
      _showError('Ping count must be between 1 and 100.');
      return;
    }

    setState(() {
      isPinging = true;
      pingResults = [];
      errorMessage = '';
    });

    try {
      final responses = await routerProvider
          .sendCommand('/ping', {'address': host, 'count': count.toString()})
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw TimeoutException(
                'Ping timed out. Please check the host or network.',
              );
            },
          );

      if (responses == null || responses.isEmpty) {
        throw Exception('No response from ping command.');
      }

      for (var response in responses) {
        if (response.isNotEmpty && response[0] == '!trap') {
          throw Exception('Ping failed: ${response.skip(1).join(', ')}');
        }
        if (response.isNotEmpty && response[0] == '!done') {
          continue;
        }
        final result = <String, String>{};
        for (var item in response) {
          if (item.startsWith('=')) {
            final parts = item.split('=');
            if (parts.length >= 2) {
              result[parts[1]] = parts.sublist(2).join('=');
            }
          }
        }
        if (result.isNotEmpty) {
          pingResults.add(result);
        }
      }

      if (pingResults.isEmpty) {
        _showError('No ping results received.');
      } else {
        _showSuccess('Ping test completed successfully!');
      }
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        if (e is TimeoutException) {
          errorMessage = e.message ?? 'Ping timed out.';
        } else if (errorMessage.contains('SocketException')) {
          errorMessage = 'Cannot reach host. Check network or host address.';
        }
      });
      _showError(errorMessage);
    } finally {
      setState(() {
        isPinging = false;
      });
    }
  }

  Future<void> _refreshData() async {
    final routerProvider = Provider.of<RouterProvider>(context, listen: false);

    if (!routerProvider.isConnected) {
      _showError('No router connected. Please connect to a router first.');
      return;
    }

    setState(() {
      pingResults = [];
      errorMessage = '';
    });

    try {
      // Test if the connection is still alive
      bool isAlive = await routerProvider.testConnection();
      if (!isAlive) {
        // Attempt to reconnect if the connection is lost
        bool reconnectSuccess = await routerProvider.reconnect();
        if (!reconnectSuccess) {
          throw Exception('Reconnection failed: ${routerProvider.lastError}');
        }
      }

      if (hostController.text.isNotEmpty && countController.text.isNotEmpty) {
        await _runPingTest(routerProvider);
      } else {
        _showSuccess('Connection status checked successfully!');
      }
    } catch (e) {
      String errorMessage = e.toString();
      if (errorMessage.contains('TimeoutException')) {
        errorMessage = 'Connection timed out. Please check your router.';
      } else if (errorMessage.contains('SocketException')) {
        errorMessage = 'Cannot reach router. Check network connection.';
      }
      setState(() {
        this.errorMessage = errorMessage;
      });
      _showError(errorMessage);
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.titilliumWeb()),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.titilliumWeb()),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RouterProvider>(
      builder: (context, routerProvider, child) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                Navigator.maybePop(context);
              },
              icon: Icon(CupertinoIcons.back, color: discordText),
            ),
            title: Text(
              'Ping Tests',
              style: GoogleFonts.titilliumWeb(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(color: Colors.grey[300], height: 1),
            ),
            centerTitle: true,
          ),
          body: RefreshIndicator(
            onRefresh: _refreshData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        'Run smooth network checks with a ping to any IP address',
                        style: GoogleFonts.titilliumWeb(fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Labelnput(
                      controller: hostController,
                      hintText: 'Enter Host (e.g., 8.8.8.8)',
                      // keyboardType: const TextInputType.numberWithOptions(
                      //   decimal: true,
                      // ),
                      enabled: !isPinging,
                    ),
                    const SizedBox(height: 10),
                    Labelnput(
                      controller: countController,
                      hintText: 'Enter Ping Count (1-100)',
                      keyboardType: TextInputType.number,
                      enabled: !isPinging,
                    ),
                    const SizedBox(height: 20),
                    if (errorMessage.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          errorMessage,
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 12,
                            color: Colors.red,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    Lucobtn(
                      lucobtnColor: discordBorder,
                      lucobtnText: isPinging ? 'Pinging...' : 'Make Ping',
                      onTap: isPinging
                          ? null
                          : () => _runPingTest(routerProvider),
                    ),
                    const SizedBox(height: 20),
                    if (pingResults.isNotEmpty)
                      Container(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: pingResults.length,
                          itemBuilder: (context, index) {
                            final result = pingResults[index];
                            return ListTile(
                              title: Text(
                                'Ping ${index + 1}: ${result['address'] ?? 'N/A'}',
                                style: GoogleFonts.titilliumWeb(fontSize: 14),
                              ),
                              subtitle: Text(
                                'Time: ${result['time'] ?? 'N/A'} ms | TTL: ${result['ttl'] ?? 'N/A'} | Status: ${result['status'] ?? 'N/A'}',
                                style: GoogleFonts.titilliumWeb(fontSize: 12),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
