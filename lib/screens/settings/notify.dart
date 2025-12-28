import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class NotifyScreen extends StatefulWidget {
  const NotifyScreen({super.key});

  @override
  State<NotifyScreen> createState() => _NotifyScreenState();
}

class _NotifyScreenState extends State<NotifyScreen> {
  Timer? _pollingTimer;
  List<Map<String, String>> _notifications = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _startMonitoring();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _startMonitoring() async {
    await _fetchNotifications();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _fetchNotifications(),
    );
  }

  Future<void> _fetchNotifications() async {
    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) return;

    if (mounted) setState(() => _isLoading = true);

    try {
      final responses = await provider
          .sendCommand('/ip/hotspot/active/print')
          .timeout(const Duration(seconds: 15));

      if (responses == null) return;

      final notifications = <Map<String, String>>[];

      for (var response in responses) {
        if (response.isNotEmpty && response[0] == '!re') {
          final data = <String, String>{};

          for (String item in response) {
            if (item.startsWith('=user='))
              data['user'] = item.substring(6);
            else if (item.startsWith('=uptime='))
              data['uptime'] = item.substring(8);
            else if (item.startsWith('=bytes-in='))
              data['bytesIn'] = item.substring(10);
            else if (item.startsWith('=bytes-out='))
              data['bytesOut'] = item.substring(11);
          }

          if (data['user']?.isNotEmpty == true) {
            data['timestamp'] = DateTime.now().toString();
            notifications.add(data);
          }
        }
      }

      if (mounted) setState(() => _notifications = notifications);
    } catch (e) {
      // Silent fail for background polling
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 1,
        title: Text(
          'Notifications',
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: Colors.grey[300]),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _fetchNotifications,
            ),
        ],
      ),
      body: Consumer<RouterProvider>(
        builder: (context, provider, _) {
          if (!provider.isConnected) {
            return _buildEmptyState(
              icon: Icons.wifi_off,
              title: 'Not Connected',
              subtitle: 'Connect to router to monitor users',
            );
          }

          if (_notifications.isEmpty) {
            return _buildEmptyState(
              icon: Icons.people_outline,
              title: 'No Active Users',
              subtitle: 'No vouchers currently in use',
            );
          }

          return RefreshIndicator(
            onRefresh: _fetchNotifications,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _notifications.length,
              itemBuilder: (context, index) =>
                  _buildUserCard(_notifications[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.titilliumWeb(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: GoogleFonts.titilliumWeb(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(Map<String, String> user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: discordBorder.withOpacity(0.1))
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(Icons.person, color: Colors.blue[600], size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['user'] ?? 'Unknown',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Online for ${user['uptime'] ?? 'N/A'}',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  '${_formatBytes(user['bytesIn'] ?? '0')} ↓ • ${_formatBytes(user['bytesOut'] ?? '0')} ↑',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  String _formatBytes(String bytes) {
    final value = int.tryParse(bytes) ?? 0;
    if (value < 1024) return '${value}B';
    if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)}KB';
    return '${(value / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}
