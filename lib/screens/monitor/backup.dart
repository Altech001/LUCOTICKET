import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';

class Monitor extends StatefulWidget {
  const Monitor({super.key});

  @override
  State<Monitor> createState() => _MonitorState();
}

class _MonitorState extends State<Monitor> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Data states
  Map<String, dynamic>? _systemResources;
  List<Map<String, dynamic>> _dhcpLeases = [];
  List<Map<String, dynamic>> _trafficData = [];
  List<Map<String, dynamic>> _interfaces = [];
  List<Map<String, dynamic>> _activeSessions = [];

  // Loading states
  bool _isLoadingOverview = false;
  bool _isLoadingDhcp = false;
  bool _isLoadingTraffic = false;
  bool _isLoadingInterfaces = false;
  bool _isLoadingSessions = false;

  // Error states
  String _errorMessage = '';
  String _dhcpError = '';
  String _trafficError = '';
  String _interfaceError = '';
  String _sessionError = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadOverviewData();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    switch (_tabController.index) {
      case 0:
        if (_systemResources == null && !_isLoadingOverview) {
          _loadOverviewData();
        }
        break;
      case 1:
        if (_dhcpLeases.isEmpty && !_isLoadingDhcp) {
          _loadDhcpLeases();
        }
        break;
      case 2:
        if (_trafficData.isEmpty && !_isLoadingTraffic) {
          _loadTrafficData();
        }
        break;
      case 3:
        if (_interfaces.isEmpty && !_isLoadingInterfaces) {
          _loadInterfaceData();
        }
        break;
    }
  }

  Future<void> _loadOverviewData() async {
    setState(() {
      _isLoadingOverview = true;
      _errorMessage = '';
    });

    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) {
      setState(() {
        _errorMessage = 'Not connected to router';
        _isLoadingOverview = false;
      });
      return;
    }

    try {
      // Load system resources
      final responses = await provider.sendCommand('/system/resource/print');
      if (responses != null && responses.isNotEmpty) {
        final data = <String, dynamic>{};
        for (var response in responses) {
          if (response.isNotEmpty && response[0] == '!re') {
            for (String item in response) {
              if (item.startsWith('=version=')) {
                data['version'] = item.substring(9);
              } else if (item.startsWith('=board-name=')) {
                data['board-name'] = item.substring(12);
              } else if (item.startsWith('=uptime=')) {
                data['uptime'] = item.substring(8);
              } else if (item.startsWith('=cpu-load=')) {
                data['cpu-load'] = item.substring(10);
              } else if (item.startsWith('=free-memory=')) {
                data['free-memory'] = item.substring(13);
              } else if (item.startsWith('=total-memory=')) {
                data['total-memory'] = item.substring(14);
              }
            }
          }
        }
        _systemResources = data;
      }

      // Load active sessions count
      await _loadActiveSessions();

      setState(() => _isLoadingOverview = false);
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading system data: $e';
        _isLoadingOverview = false;
      });
    }
  }

  Future<void> _loadDhcpLeases() async {
    setState(() {
      _isLoadingDhcp = true;
      _dhcpError = '';
    });

    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) {
      setState(() {
        _dhcpError = 'Not connected to router';
        _isLoadingDhcp = false;
      });
      return;
    }

    try {
      final responses = await provider.sendCommand(
        '/ip/dhcp-server/lease/print',
      );
      if (responses != null) {
        final leases = <Map<String, dynamic>>[];
        for (var response in responses) {
          if (response.isNotEmpty && response[0] == '!re') {
            final data = <String, dynamic>{};
            for (String item in response) {
              if (item.startsWith('=address=')) {
                data['address'] = item.substring(9);
              } else if (item.startsWith('=mac-address=')) {
                data['mac-address'] = item.substring(13);
              } else if (item.startsWith('=server=')) {
                data['server'] = item.substring(8);
              } else if (item.startsWith('=active-address=')) {
                data['active-address'] = item.substring(16);
              } else if (item.startsWith('=active-mac-address=')) {
                data['active-mac-address'] = item.substring(20);
              } else if (item.startsWith('=host-name=')) {
                data['host-name'] = item.substring(11);
              } else if (item.startsWith('=status=')) {
                data['status'] = item.substring(8);
              } else if (item.startsWith('=dynamic=')) {
                data['dynamic'] = item.substring(9);
              }
            }
            if (data['address']?.isNotEmpty == true) {
              leases.add(data);
            }
          }
        }
        setState(() {
          _dhcpLeases = leases;
          _isLoadingDhcp = false;
        });
      }
    } catch (e) {
      setState(() {
        _dhcpError = 'Error loading DHCP leases: $e';
        _isLoadingDhcp = false;
      });
    }
  }

  Future<void> _loadTrafficData() async {
    setState(() {
      _isLoadingTraffic = true;
      _trafficError = '';
    });

    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) {
      setState(() {
        _trafficError = 'Not connected to router';
        _isLoadingTraffic = false;
      });
      return;
    }

    try {
      final responses = await provider.sendCommand(
        '/interface/monitor-traffic',
        {'interface': 'ether1', 'duration': '2'},
      );
      if (responses != null) {
        final traffic = <Map<String, dynamic>>[];
        for (var response in responses) {
          if (response.isNotEmpty && response[0] == '!re') {
            final data = <String, dynamic>{};
            for (String item in response) {
              if (item.startsWith('=rx-bits-per-second=')) {
                data['rx-rate'] = item.substring(20);
              } else if (item.startsWith('=tx-bits-per-second=')) {
                data['tx-rate'] = item.substring(20);
              } else if (item.startsWith('=rx-packets-per-second=')) {
                data['rx-pps'] = item.substring(23);
              } else if (item.startsWith('=tx-packets-per-second=')) {
                data['tx-pps'] = item.substring(23);
              }
            }
            traffic.add(data);
          }
        }
        setState(() {
          _trafficData = traffic;
          _isLoadingTraffic = false;
        });
      }
    } catch (e) {
      setState(() {
        _trafficError = 'Error loading traffic data: $e';
        _isLoadingTraffic = false;
      });
    }
  }

  Future<void> _loadInterfaceData() async {
    setState(() {
      _isLoadingInterfaces = true;
      _interfaceError = '';
    });

    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) {
      setState(() {
        _interfaceError = 'Not connected to router';
        _isLoadingInterfaces = false;
      });
      return;
    }

    try {
      final responses = await provider.sendCommand('/interface/print');
      if (responses != null) {
        final interfaces = <Map<String, dynamic>>[];
        for (var response in responses) {
          if (response.isNotEmpty && response[0] == '!re') {
            final data = <String, dynamic>{};
            for (String item in response) {
              if (item.startsWith('=name=')) {
                data['name'] = item.substring(6);
              } else if (item.startsWith('=type=')) {
                data['type'] = item.substring(6);
              } else if (item.startsWith('=running=')) {
                data['running'] = item.substring(9);
              } else if (item.startsWith('=disabled=')) {
                data['disabled'] = item.substring(10);
              } else if (item.startsWith('=rx-byte=')) {
                data['rx-bytes'] = item.substring(9);
              } else if (item.startsWith('=tx-byte=')) {
                data['tx-bytes'] = item.substring(9);
              }
            }
            if (data['name']?.isNotEmpty == true) {
              data['status'] =
                  (data['running'] == 'true' && data['disabled'] != 'true')
                  ? 'running'
                  : 'stopped';
              interfaces.add(data);
            }
          }
        }
        setState(() {
          _interfaces = interfaces;
          _isLoadingInterfaces = false;
        });
      }
    } catch (e) {
      setState(() {
        _interfaceError = 'Error loading interfaces: $e';
        _isLoadingInterfaces = false;
      });
    }
  }

  Future<void> _loadActiveSessions() async {
    setState(() => _isLoadingSessions = true);

    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) {
      setState(() => _isLoadingSessions = false);
      return;
    }

    try {
      final responses = await provider.sendCommand('/ip/hotspot/active/print');
      if (responses != null) {
        final sessions = <Map<String, dynamic>>[];
        for (var response in responses) {
          if (response.isNotEmpty && response[0] == '!re') {
            final data = <String, dynamic>{};
            for (String item in response) {
              if (item.startsWith('=user=')) {
                data['user'] = item.substring(6);
              } else if (item.startsWith('=address=')) {
                data['address'] = item.substring(9);
              } else if (item.startsWith('=uptime=')) {
                data['uptime'] = item.substring(8);
              } else if (item.startsWith('=bytes-in=')) {
                data['bytes-in'] = item.substring(10);
              } else if (item.startsWith('=bytes-out=')) {
                data['bytes-out'] = item.substring(11);
              }
            }
            if (data['user']?.isNotEmpty == true) {
              sessions.add(data);
            }
          }
        }
        setState(() {
          _activeSessions = sessions;
          _isLoadingSessions = false;
        });
      }
    } catch (e) {
      setState(() => _isLoadingSessions = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 1,
        title: Text(
          'System Monitor',
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _isLoadingOverview
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onPressed: _isLoadingOverview ? null : () => _refreshCurrentTab(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: discordAccent,
          unselectedLabelColor: Colors.grey[600],
          indicatorColor: Colors.blue[600],
          labelStyle: GoogleFonts.titilliumWeb(fontSize: 12),
          tabs: const [
            Tab(text: 'Overview', icon: Icon(Icons.dashboard)),
            Tab(text: 'DHCP Lease', icon: Icon(Icons.router)),
            Tab(text: 'Traffic', icon: Icon(Icons.traffic)),
            Tab(text: 'Interfaces', icon: Icon(Icons.settings_ethernet)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildDhcpTab(),
          _buildTrafficTab(),
          _buildInterfacesTab(),
        ],
      ),
    );
  }

  void _refreshCurrentTab() {
    switch (_tabController.index) {
      case 0:
        _loadOverviewData();
        break;
      case 1:
        _loadDhcpLeases();
        break;
      case 2:
        _loadTrafficData();
        break;
      case 3:
        _loadInterfaceData();
        break;
    }
  }

  Widget _buildOverviewTab() {
    if (_isLoadingOverview) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage.isNotEmpty) {
      return _buildErrorView(_errorMessage, _loadOverviewData);
    }

    return RefreshIndicator(
      onRefresh: _loadOverviewData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // System Status Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: discordBorder.withOpacity(0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.router,
                          color: Colors.green,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'System Status',
                              style: GoogleFonts.titilliumWeb(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'RouterOS ${_systemResources?['version'] ?? 'Unknown'}',
                              style: GoogleFonts.titilliumWeb(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.green, width: 0.8),
                        ),
                        child: Text(
                          'Online',
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 10,
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                          'Board',
                          _systemResources?['board-name'] ?? 'Unknown',
                          Icons.memory,
                        ),
                      ),
                      Expanded(
                        child: _buildInfoItem(
                          'Uptime',
                          _formatUptime(_systemResources?['uptime'] ?? '0'),
                          Icons.timer,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Stats Grid
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'CPU Usage',
                    '${_systemResources?['cpu-load'] ?? '0'}%',
                    Colors.blue,
                    Icons.speed,
                    int.tryParse(
                          _systemResources?['cpu-load']?.toString() ?? '0',
                        ) ??
                        0,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Memory',
                    _formatMemoryUsage(),
                    Colors.orange,
                    Icons.memory,
                    _getMemoryPercentage().toInt(),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Active Sessions',
                    _activeSessions.length.toString(),
                    Colors.green,
                    Icons.people,
                    null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'DHCP Leases',
                    _dhcpLeases.length.toString(),
                    Colors.purple,
                    Icons.router,
                    null,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Interface Status Overview
            _buildInterfaceStatusOverview(),
          ],
        ),
      ),
    );
  }

  Widget _buildDhcpTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_dhcpLeases.length} DHCP Leases',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                onPressed: _loadDhcpLeases,
                icon: _isLoadingDhcp
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
        ),
        Expanded(child: _buildDhcpContent()),
      ],
    );
  }

  Widget _buildTrafficTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Network Traffic Monitor',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                onPressed: _loadTrafficData,
                icon: _isLoadingTraffic
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
        ),
        Expanded(child: _buildTrafficContent()),
      ],
    );
  }

  Widget _buildInterfacesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_interfaces.length} Network Interfaces',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                onPressed: _loadInterfaceData,
                icon: _isLoadingInterfaces
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
        ),
        Expanded(child: _buildInterfacesContent()),
      ],
    );
  }

  Widget _buildErrorView(String error, VoidCallback onRetry) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error, color: Colors.red, size: 64),
          const SizedBox(height: 16),
          Text(
            'Error Loading Data',
            style: GoogleFonts.titilliumWeb(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: GoogleFonts.titilliumWeb(color: Colors.red),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: discordAccent,
              foregroundColor: Colors.white,
            ),
            child: Text('Retry', style: GoogleFonts.titilliumWeb()),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color color,
    IconData icon,
    int? percentage,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.titilliumWeb(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.titilliumWeb(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          if (percentage != null) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: percentage / 100,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            Text(
              value,
              style: GoogleFonts.titilliumWeb(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInterfaceStatusOverview() {
    if (_interfaces.isEmpty) return const SizedBox.shrink();

    final runningCount = _interfaces
        .where((i) => i['status'] == 'running')
        .length;
    final stoppedCount = _interfaces.length - runningCount;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Interface Status',
            style: GoogleFonts.titilliumWeb(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatusItem('Running', runningCount, Colors.green),
              ),
              Expanded(
                child: _buildStatusItem('Stopped', stoppedCount, Colors.red),
              ),
              Expanded(
                child: _buildStatusItem(
                  'Total',
                  _interfaces.length,
                  Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusItem(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              count.toString(),
              style: GoogleFonts.titilliumWeb(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: GoogleFonts.titilliumWeb(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildDhcpContent() {
    if (_isLoadingDhcp) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_dhcpError.isNotEmpty) {
      return _buildErrorView(_dhcpError, _loadDhcpLeases);
    }

    if (_dhcpLeases.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.router, color: Colors.grey, size: 64),
            const SizedBox(height: 16),
            Text(
              'No DHCP leases found',
              style: GoogleFonts.titilliumWeb(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDhcpLeases,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _dhcpLeases.length,
        itemBuilder: (context, index) =>
            _buildDhcpLeaseCard(_dhcpLeases[index]),
      ),
    );
  }

  Widget _buildTrafficContent() {
    if (_isLoadingTraffic) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_trafficError.isNotEmpty) {
      return _buildErrorView(_trafficError, _loadTrafficData);
    }

    return RefreshIndicator(
      onRefresh: _loadTrafficData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: discordBorder.withOpacity(0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Real-time Traffic Monitor',
                    style: GoogleFonts.titilliumWeb(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_trafficData.isNotEmpty) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _buildTrafficStat(
                            'RX Rate',
                            _formatBitRate(
                              _trafficData.first['rx-rate'] ?? '0',
                            ),
                            Icons.download,
                            Colors.blue,
                          ),
                        ),
                        Expanded(
                          child: _buildTrafficStat(
                            'TX Rate',
                            _formatBitRate(
                              _trafficData.first['tx-rate'] ?? '0',
                            ),
                            Icons.upload,
                            Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Center(
                      child: Text(
                        'No traffic data available',
                        style: GoogleFonts.titilliumWeb(
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterfacesContent() {
    if (_isLoadingInterfaces) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_interfaceError.isNotEmpty) {
      return _buildErrorView(_interfaceError, _loadInterfaceData);
    }

    if (_interfaces.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.settings_ethernet, color: Colors.grey, size: 64),
            const SizedBox(height: 16),
            Text(
              'No interfaces found',
              style: GoogleFonts.titilliumWeb(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInterfaceData,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _interfaces.length,
        itemBuilder: (context, index) =>
            _buildInterfaceCard(_interfaces[index]),
      ),
    );
  }

  Widget _buildDhcpLeaseCard(Map<String, dynamic> lease) {
    final isActive = lease['status'] == 'bound';
    final isDynamic = lease['dynamic'] == 'true';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isActive ? Colors.green[50] : Colors.grey[50],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.computer,
                  color: isActive ? Colors.green[600] : Colors.grey[600],
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lease['address'] ?? 'Unknown IP',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (lease['host-name']?.isNotEmpty == true)
                      Text(
                        lease['host-name'],
                        style: GoogleFonts.titilliumWeb(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDynamic
                      ? Colors.blue.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isDynamic ? Colors.blue : Colors.orange,
                    width: 1,
                  ),
                ),
                child: Text(
                  isDynamic ? 'Dynamic' : 'Static',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 10,
                    color: isDynamic ? Colors.blue : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (lease['mac-address']?.isNotEmpty == true)
            Text(
              'MAC: ${lease['mac-address']}',
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          if (lease['server']?.isNotEmpty == true)
            Text(
              'Server: ${lease['server']}',
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? Colors.green : Colors.grey,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                lease['status'] ?? 'Unknown',
                style: GoogleFonts.titilliumWeb(
                  fontSize: 12,
                  color: isActive ? Colors.green : Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInterfaceCard(Map<String, dynamic> interface) {
    final isRunning = interface['status'] == 'running';
    final rxBytes = int.tryParse(interface['rx-bytes']?.toString() ?? '0') ?? 0;
    final txBytes = int.tryParse(interface['tx-bytes']?.toString() ?? '0') ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isRunning ? Colors.green[50] : Colors.red[50],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _getInterfaceIcon(interface['type']?.toString() ?? ''),
                  color: isRunning ? Colors.green[600] : Colors.red[600],
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      interface['name'] ?? 'Unknown',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Type: ${interface['type'] ?? 'N/A'}',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isRunning
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isRunning ? Colors.green : Colors.red,
                    width: 1,
                  ),
                ),
                child: Text(
                  isRunning ? 'Running' : 'Stopped',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 10,
                    color: isRunning ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildDataStat(
                  'RX',
                  _formatBytes(rxBytes.toString()),
                  Icons.download,
                ),
              ),
              Expanded(
                child: _buildDataStat(
                  'TX',
                  _formatBytes(txBytes.toString()),
                  Icons.upload,
                ),
              ),
              Expanded(
                child: _buildDataStat(
                  'Total',
                  _formatBytes((rxBytes + txBytes).toString()),
                  Icons.data_usage,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrafficStat(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.titilliumWeb(
            fontSize: 12,
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildDataStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.titilliumWeb(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.titilliumWeb(
            fontSize: 10,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  IconData _getInterfaceIcon(String type) {
    switch (type.toLowerCase()) {
      case 'ether':
      case 'ethernet':
        return Icons.settings_ethernet;
      case 'wlan':
      case 'wifi':
        return Icons.wifi;
      case 'bridge':
        return Icons.router;
      case 'pppoe':
        return Icons.vpn_lock;
      default:
        return Icons.device_hub;
    }
  }

  String _formatMemoryUsage() {
    if (_systemResources == null) return '0MB / 0MB';
    final free = _systemResources!['free-memory'] ?? '0MB';
    final total = _systemResources!['total-memory'] ?? '0MB';
    return '$free free / $total total';
  }

  double _getMemoryPercentage() {
    if (_systemResources == null) return 0;
    final freeStr = _systemResources!['free-memory'] ?? '0MB';
    final totalStr = _systemResources!['total-memory'] ?? '0MB';

    final free = int.tryParse(freeStr.replaceAll('MB', '')) ?? 0;
    final total = int.tryParse(totalStr.replaceAll('MB', '')) ?? 0;

    if (total == 0) return 0;
    return ((total - free) / total) * 100;
  }

  String _formatUptime(String uptime) {
    try {
      // Parse RouterOS uptime format (e.g., "1w2d3h4m5s")
      final regex = RegExp(r'(\d+w)?(\d+d)?(\d+h)?(\d+m)?(\d+s)?');
      final match = regex.firstMatch(uptime);

      if (match != null) {
        final weeks =
            int.tryParse(match.group(1)?.replaceAll('w', '') ?? '0') ?? 0;
        final days =
            int.tryParse(match.group(2)?.replaceAll('d', '') ?? '0') ?? 0;
        final hours =
            int.tryParse(match.group(3)?.replaceAll('h', '') ?? '0') ?? 0;

        if (weeks > 0) {
          return '${weeks}w ${days}d';
        } else if (days > 0) {
          return '${days}d ${hours}h';
        } else if (hours > 0) {
          return '${hours}h';
        }
      }

      return uptime;
    } catch (e) {
      return uptime;
    }
  }

  String _formatBytes(String bytes) {
    final value = int.tryParse(bytes) ?? 0;
    if (value < 1024) return '${value}B';
    if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)}KB';
    if (value < 1024 * 1024 * 1024) {
      return '${(value / (1024 * 1024)).toStringAsFixed(1)}MB';
    }
    return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  String _formatBitRate(String bitsPerSecond) {
    final value = int.tryParse(bitsPerSecond) ?? 0;
    if (value < 1000) return '${value} bps';
    if (value < 1000000) return '${(value / 1000).toStringAsFixed(1)} Kbps';
    if (value < 1000000000)
      return '${(value / 1000000).toStringAsFixed(1)} Mbps';
    return '${(value / 1000000000).toStringAsFixed(1)} Gbps';
  }
}
