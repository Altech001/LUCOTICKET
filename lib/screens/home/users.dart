import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/lucobutton.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class LucoUsers extends StatefulWidget {
  const LucoUsers({super.key});

  @override
  State<LucoUsers> createState() => _LucoUsersState();
}

class _LucoUsersState extends State<LucoUsers> {
  List<Map<String, String>> activeUsers = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchActiveUsers();
  }

  Future<void> _fetchActiveUsers() async {
    setState(() {
      isLoading = true;
    });

    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) {
      setState(() {
        activeUsers = [];
        isLoading = false;
      });
      return;
    }

    try {
      final response = await routerProvider.sendCommand(
        '/ip/hotspot/active/print',
      );

      if (response != null && response.isNotEmpty) {
        List<Map<String, String>> users = [];

        for (var sentence in response) {
          if (sentence.isNotEmpty && sentence[0] == '!re') {
            String? id,
                user,
                address,
                macAddress,
                uptime,
                bytesIn,
                bytesOut,
                server,
                device;

            for (var item in sentence) {
              if (item.startsWith('=.id=')) id = item.substring(5);
              if (item.startsWith('=user=')) user = item.substring(6);
              if (item.startsWith('=address=')) address = item.substring(9);
              if (item.startsWith('=mac-address=')) {
                macAddress = item.substring(13);
              }
              if (item.startsWith('=uptime=')) uptime = item.substring(8);
              if (item.startsWith('=bytes-in=')) bytesIn = item.substring(10);
              if (item.startsWith('=bytes-out=')) bytesOut = item.substring(11);
              if (item.startsWith('=server=')) server = item.substring(8);
              if (item.startsWith('=device=')) device = item.substring(8);
              if (item.startsWith('=os=')) device = item.substring(4);
              if (item.startsWith('=host=')) device = item.substring(6);
              if (item.startsWith('=comment=')) device = item.substring(9);
            }

            if (user != null && address != null) {
              users.add({
                'id': id ?? '',
                'username': user,
                'ip': address,
                'mac': macAddress ?? 'N/A',
                'uptime': _formatUptime(uptime ?? '0'),
                'download': _formatBytes(bytesIn ?? '0'),
                'upload': _formatBytes(bytesOut ?? '0'),
                'server': server ?? 'hotspot1',
                'device': device ?? 'Unknown',
              });
            }
          }
        }

        setState(() {
          activeUsers = users;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching active users: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  String _formatUptime(String uptime) {
    try {
      final seconds = int.parse(uptime);
      final hours = seconds ~/ 3600;
      final minutes = (seconds % 3600) ~/ 60;
      if (hours > 0) {
        return '${hours}h ${minutes}m';
      } else if (minutes > 0) {
        return '${minutes}m';
      } else {
        return '${seconds}s';
      }
    } catch (e) {
      return uptime;
    }
  }

  String _formatBytes(String bytes) {
    try {
      final bytesInt = int.parse(bytes);
      if (bytesInt >= 1024 * 1024 * 1024) {
        return '${(bytesInt / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
      } else if (bytesInt >= 1024 * 1024) {
        return '${(bytesInt / (1024 * 1024)).toStringAsFixed(1)} MB';
      } else if (bytesInt >= 1024) {
        return '${(bytesInt / 1024).toStringAsFixed(1)} KB';
      } else {
        return '$bytesInt B';
      }
    } catch (e) {
      return bytes;
    }
  }

  Future<void> _kickUser(String id, String username) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kick User'),
        content: Text('Are you sure you want to kick "$username"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kick', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final routerProvider = Provider.of<RouterProvider>(
          context,
          listen: false,
        );
        await routerProvider.sendCommand('/ip/hotspot/active/remove =.id=$id');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('User "$username" has been kicked'),
              backgroundColor: Colors.green,
            ),
          );
          _fetchActiveUsers(); // Refresh the list
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to kick user: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(CupertinoIcons.back),
        ),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Row(
          children: [
            Text(
              'Active Users',
              style: GoogleFonts.titilliumWeb(
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(width: 10),
            Container(
              margin: EdgeInsets.only(left: 6),
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: discordSuccess.withOpacity(0.1),
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: discordSuccess.withOpacity(0.5)),
              ),
              child: Text(
                '${activeUsers.length}',
                style: GoogleFonts.titilliumWeb(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : _fetchActiveUsers,
            icon: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey[300], height: 1),
        ),
      ),
      body: Consumer<RouterProvider>(
        builder: (context, routerProvider, child) {
          if (!routerProvider.isConnected) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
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
            return Center(
              child: CupertinoActivityIndicator(color: discordAccent),
            );
          }

          if (activeUsers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.people_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No active users',
                    style: GoogleFonts.titilliumWeb(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _fetchActiveUsers,
                    child: Text(
                      'Refresh',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 14,
                        color: discordLink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _fetchActiveUsers,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(discordBackground),
                  headingTextStyle: GoogleFonts.titilliumWeb(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  dataTextStyle: GoogleFonts.titilliumWeb(fontSize: 11),
                  columnSpacing: 20,
                  horizontalMargin: 10,
                  columns: const [
                    DataColumn(label: Text('Username')),
                    DataColumn(label: Text('IP Address')),
                    DataColumn(label: Text('MAC Address')),
                    DataColumn(label: Text('Uptime')),
                    DataColumn(label: Text('Download')),
                    DataColumn(label: Text('Upload')),
                    DataColumn(label: Text('Device')),
                    DataColumn(label: Text('Action')),
                  ],
                  rows: activeUsers.map((user) {
                    return DataRow(
                      cells: [
                        DataCell(
                          GestureDetector(
                            onTap: () => _showUserDetails(user),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: discordAccent,
                                    child: Text(
                                      user['username']![0].toUpperCase(),
                                      style: GoogleFonts.titilliumWeb(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    user['username']!,
                                    style: GoogleFonts.titilliumWeb(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text(user['ip']!)),
                        DataCell(Text(user['mac']!)),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              user['uptime']!,
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w500,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text(user['download']!)),
                        DataCell(Text(user['upload']!)),
                        DataCell(Text(user['device']!)),
                        DataCell(
                          IconButton(
                            icon: const Icon(
                              Icons.logout,
                              size: 18,
                              color: Colors.red,
                            ),
                            onPressed: () =>
                                _kickUser(user['id']!, user['username']!),
                            tooltip: 'Kick User',
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showUserDetails(Map<String, String> user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 10),

              // Header
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: discordAccent,
                    child: Text(
                      user['username']![0].toUpperCase(),
                      style: GoogleFonts.titilliumWeb(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      user['username']!.toUpperCase(),
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.green),
                    ),
                    child: Text(
                      'Active',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),

              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    _buildDetailRow(Icons.language, 'IP Address', user['ip']!),
                    _buildDetailRow(
                      Icons.fingerprint,
                      'MAC Address',
                      user['mac']!,
                    ),
                    _buildDetailRow(Icons.schedule, 'Uptime', user['uptime']!),
                    _buildDetailRow(
                      Icons.download,
                      'Downloaded',
                      user['download']!,
                    ),
                    _buildDetailRow(Icons.upload, 'Uploaded', user['upload']!),
                    _buildDetailRow(Icons.router, 'Server', user['server']!),
                    _buildDetailRow(
                      Icons.devices,
                      'Device/OS',
                      user['device']!,
                    ),
                    const SizedBox(height: 20),
                    Lucobtn(
                      onTap: () {
                        Navigator.pop(context);
                        _kickUser(user['id']!, user['username']!);
                      },
                      lucobtnColor: discordDestruction,
                      lucobtnText: 'Remove User',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.titilliumWeb(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.titilliumWeb(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
