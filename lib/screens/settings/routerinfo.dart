import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class RouterInfoScreen extends StatefulWidget {
  const RouterInfoScreen({super.key});

  @override
  State<RouterInfoScreen> createState() => _RouterInfoScreenState();
}

class _RouterInfoScreenState extends State<RouterInfoScreen> {
  bool isLoading = true;
  Map<String, String> routerInfo = {};

  @override
  void initState() {
    super.initState();
    _fetchRouterInfo();
  }

  Future<void> _fetchRouterInfo() async {
    setState(() => isLoading = true);

    try {
      final provider = Provider.of<RouterProvider>(context, listen: false);
      if (!provider.isConnected) {
        _showError('Not connected to router');
        return;
      }

      // Fetch system resource info
      final resourceResponse = await provider.sendCommand(
        '/system/resource/print',
      );
      if (resourceResponse != null && resourceResponse.isNotEmpty) {
        for (var sentence in resourceResponse) {
          if (sentence.isNotEmpty && sentence[0] == '!re') {
            for (var item in sentence) {
              if (item.startsWith('=architecture-name=')) {
                routerInfo['Architecture'] = item.substring(19);
              }
              if (item.startsWith('=board-name=')) {
                routerInfo['Board'] = item.substring(12);
              }
              if (item.startsWith('=cpu=')) {
                routerInfo['CPU'] = item.substring(5);
              }
              if (item.startsWith('=cpu-frequency=')) {
                routerInfo['CPU Frequency'] = '${item.substring(15)} MHz';
              }
              if (item.startsWith('=cpu-load=')) {
                routerInfo['CPU Load'] = '${item.substring(10)}%';
              }
              if (item.startsWith('=free-memory=')) {
                routerInfo['Free Memory'] = _formatBytes(item.substring(13));
              }
              if (item.startsWith('=total-memory=')) {
                routerInfo['Total Memory'] = _formatBytes(item.substring(14));
              }
              if (item.startsWith('=free-hdd-space=')) {
                routerInfo['Free Storage'] = _formatBytes(item.substring(15));
              }
              if (item.startsWith('=total-hdd-space=')) {
                routerInfo['Total Storage'] = _formatBytes(item.substring(16));
              }
              if (item.startsWith('=version=')) {
                routerInfo['RouterOS Version'] = item.substring(9);
              }
              if (item.startsWith('=uptime=')) {
                routerInfo['Uptime'] = _formatUptime(item.substring(8));
              }
            }
          }
        }
      }

      // Fetch identity
      final identityResponse = await provider.sendCommand(
        '/system/identity/print',
      );
      if (identityResponse != null && identityResponse.isNotEmpty) {
        for (var sentence in identityResponse) {
          if (sentence.isNotEmpty && sentence[0] == '!re') {
            for (var item in sentence) {
              if (item.startsWith('=name=')) {
                routerInfo['Router Name'] = item.substring(6);
              }
            }
          }
        }
      }

      setState(() {});
    } catch (e) {
      _showError('Error fetching router info: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  String _formatBytes(String bytes) {
    try {
      final bytesInt = int.parse(bytes);
      if (bytesInt >= 1024 * 1024 * 1024) {
        return '${(bytesInt / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
      } else if (bytesInt >= 1024 * 1024) {
        return '${(bytesInt / (1024 * 1024)).toStringAsFixed(2)} MB';
      } else if (bytesInt >= 1024) {
        return '${(bytesInt / 1024).toStringAsFixed(2)} KB';
      } else {
        return '$bytesInt B';
      }
    } catch (e) {
      return bytes;
    }
  }

  String _formatUptime(String uptime) {
    try {
      final parts = uptime.split(':');
      if (parts.length == 4) {
        final weeks = parts[0].replaceAll('w', '');
        final days = parts[1].replaceAll('d', '');
        final hours = parts[2].replaceAll('h', '');
        final minutes = parts[3].replaceAll('m', '');

        List<String> result = [];
        if (int.parse(weeks) > 0) result.add('$weeks weeks');
        if (int.parse(days) > 0) result.add('$days days');
        if (int.parse(hours) > 0) result.add('$hours hours');
        if (int.parse(minutes) > 0) result.add('$minutes minutes');

        return result.join(', ');
      }
      return uptime;
    } catch (e) {
      return uptime;
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Widget _buildInfoCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: discordBorder.withOpacity(0.1)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.titilliumWeb(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.titilliumWeb(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(CupertinoIcons.back),
        ),
        title: Text(
          'Router Information',
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: Colors.grey[300]),
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : _fetchRouterInfo,
            icon: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(CupertinoIcons.refresh),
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

          if (isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: _fetchRouterInfo,
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: routerInfo.length,
              itemBuilder: (context, index) {
                final entry = routerInfo.entries.elementAt(index);
                return _buildInfoCard(entry.key, entry.value);
              },
            ),
          );
        },
      ),
    );
  }
}
