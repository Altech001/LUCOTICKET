import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({super.key});

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  late StreamSubscription<String> _logSubscription;
  final ScrollController _scrollController = ScrollController();
  final List<String> _logs = [];
  bool _autoScroll = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _setupLogStream();
    _fetchInitialLogs();
  }

  void _setupLogStream() {
    final provider = Provider.of<RouterProvider>(context, listen: false);
    _logSubscription = provider.logStream.listen((logEntry) {
      setState(() {
        _logs.add(logEntry);
      });
      if (_autoScroll) {
        _scrollToBottom();
      }
    });
  }

  Future<void> _fetchInitialLogs() async {
    final provider = Provider.of<RouterProvider>(context, listen: false);
    try {
      final response = await provider.sendCommand('/log/print');
      if (response != null && response.isNotEmpty) {
        setState(() {
          for (var entry in response) {
            if (entry.isNotEmpty && entry[0] == '!re') {
              String? message;
              String? time;
              String? topics;

              for (var item in entry) {
                if (item.startsWith('=message=')) message = item.substring(9);
                if (item.startsWith('=time=')) time = item.substring(6);
                if (item.startsWith('=topics=')) topics = item.substring(8);
              }

              if (message != null) {
                final logEntry =
                    '[${time ?? 'unknown'}] ${topics != null ? '($topics)' : ''} $message';
                _logs.add(logEntry);
              }
            }
          }
        });
      }
    } catch (e) {
      _showError('Error fetching logs: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  void _clearLogs() {
    setState(() => _logs.clear());
  }

  @override
  void dispose() {
    _logSubscription.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'System Logs',
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(_autoScroll ? Icons.lock_outline : Icons.lock_open),
            onPressed: () => setState(() => _autoScroll = !_autoScroll),
            tooltip: _autoScroll ? 'Disable auto-scroll' : 'Enable auto-scroll',
          ),
          IconButton(
            icon: Icon(CupertinoIcons.delete),
            onPressed: _clearLogs,
            tooltip: 'Clear logs',
          ),
        ],
      ),
      body: Consumer<RouterProvider>(
        builder: (context, provider, child) {
          if (!provider.isConnected) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Not connected to router',
                    style: GoogleFonts.titilliumWeb(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          if (_isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_logs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.doc_text, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No logs available',
                    style: GoogleFonts.titilliumWeb(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          return Container(
            decoration: BoxDecoration(
              color: discordBorder.withOpacity(0.1),
              border: Border.all(color: discordBorder.withOpacity(0.5)),
            ),
            child: ListView.builder(
              controller: _scrollController,
              itemCount: _logs.length,
              itemBuilder: (context, index) {
                final log = _logs[index];
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: discordBorder.withOpacity(0.5)),
                    ),
                  ),
                  child: Text(
                    log,
                    style: GoogleFonts.sourceCodePro(fontSize: 12, height: 1.5),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
