import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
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
  List<Map<String, dynamic>> _dhcpLeases = [];
  List<Map<String, dynamic>> _trafficData = [];
  List<Map<String, dynamic>> _interfaces = [];

  // Traffic history for charts
  List<TrafficPoint> _trafficHistory = [];
  int _maxHistoryPoints = 20;

  // Loading states
  bool _isLoadingDhcp = false;
  bool _isLoadingTraffic = false;
  bool _isLoadingInterfaces = false;

  // Error states
  String _dhcpError = '';
  String _trafficError = '';
  String _interfaceError = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadDhcpLeases();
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
        if (_dhcpLeases.isEmpty && !_isLoadingDhcp) {
          _loadDhcpLeases();
        }
        break;
      case 1:
        if (_trafficData.isEmpty && !_isLoadingTraffic) {
          _loadTrafficData();
        }
        break;
      case 2:
        if (_interfaces.isEmpty && !_isLoadingInterfaces) {
          _loadInterfaceData();
        }
        break;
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

        // Add to traffic history for chart
        if (traffic.isNotEmpty) {
          final rxRate = int.tryParse(traffic.first['rx-rate'] ?? '0') ?? 0;
          final txRate = int.tryParse(traffic.first['tx-rate'] ?? '0') ?? 0;

          _trafficHistory.add(
            TrafficPoint(
              timestamp: DateTime.now(),
              rxRate: rxRate.toDouble(),
              txRate: txRate.toDouble(),
            ),
          );

          // Keep only the latest points
          if (_trafficHistory.length > _maxHistoryPoints) {
            _trafficHistory.removeAt(0);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 1,
        title: Text(
          'System Monitor',
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _isLoadingDhcp || _isLoadingTraffic || _isLoadingInterfaces
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onPressed:
                _isLoadingDhcp || _isLoadingTraffic || _isLoadingInterfaces
                ? null
                : () => _refreshCurrentTab(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: TabBar(
            
            controller: _tabController,
            labelColor: discordAccent,
            unselectedLabelColor: Colors.grey[600],
            indicatorColor: discordAccent,
            labelStyle: GoogleFonts.titilliumWeb(fontSize: 10),
            tabs: const [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.router, size: 20),
                    SizedBox(width: 6),
                    Text('Dhcp Leases'),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.traffic, size: 20),
                    SizedBox(width: 6),
                    Text('Traffic'),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.settings_ethernet, size: 20),
                    SizedBox(width: 6),
                    Text('Interfaces'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildDhcpTab(), _buildTrafficTab(), _buildInterfacesTab()],
      ),
    );
  }

  void _refreshCurrentTab() {
    switch (_tabController.index) {
      case 0:
        _loadDhcpLeases();
        break;
      case 1:
        _loadTrafficData();
        break;
      case 2:
        _loadInterfaceData();
        break;
    }
  }

  Widget _buildDhcpTab() {
    return Column(
      children: [
        // Header with stats
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: discordBorder.withOpacity(0.3),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DHCP Leases',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${_dhcpLeases.length} total leases',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 10,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              // Quick stats
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${_dhcpLeases.where((l) => l['status'] == 'bound').length} Active',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _loadDhcpLeases,
                icon: _isLoadingDhcp
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
        ),
        SizedBox(height: 15),
        Expanded(child: _buildDhcpContent()),
      ],
    );
  }

  Widget _buildTrafficTab() {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: discordBorder.withOpacity(0.3),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Network Traffic Monitor',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      'Real-time traffic analysis',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 10,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadTrafficData,
                icon: _isLoadingTraffic
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator.adaptive(strokeWidth: 2),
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
        // Header with stats
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: discordBorder.withOpacity(0.3),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Network Interfaces',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      '${_interfaces.length} total interfaces',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 10,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              // Status indicators
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_interfaces.where((i) => i['status'] == 'running').length}',
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_interfaces.where((i) => i['status'] != 'running').length}',
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _loadInterfaceData,
                icon: _isLoadingInterfaces
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
        ),
        SizedBox(height: 15),
        Expanded(child: _buildInterfacesContent()),
      ],
    );
  }

  Widget _buildTrafficContent() {
    if (_isLoadingTraffic) {
      return const Center(child: CupertinoActivityIndicator());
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
            // Current stats
            Row(
              children: [
                Expanded(
                  child: _buildTrafficStatCard(
                    'Download',
                    _trafficData.isNotEmpty
                        ? _formatBitRate(_trafficData.first['rx-rate'] ?? '0')
                        : '0 bps',
                    Icons.download,
                    discordAccent,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTrafficStatCard(
                    'Upload',
                    _trafficData.isNotEmpty
                        ? _formatBitRate(_trafficData.first['tx-rate'] ?? '0')
                        : '0 bps',
                    Icons.upload,
                    discordError,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Traffic chart
            if (_trafficHistory.length > 1) ...[
              Container(
                height: 300,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Traffic History',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: BarChart(
                        BarChartData(
                          gridData: FlGridData(show: true),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    _formatBitRateShort(value.toInt()),
                                    style: GoogleFonts.titilliumWeb(
                                      fontSize: 10,
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: _trafficHistory.asMap().entries.map((
                            entry,
                          ) {
                            final index = entry.key;
                            final data = entry.value;
                            return BarChartGroupData(
                              x: index,
                              barRods: [
                                BarChartRodData(
                                  toY: data.rxRate,
                                  color: Colors.blue,
                                  width: 8,
                                  borderRadius: BorderRadius.zero,
                                ),
                                BarChartRodData(
                                  toY: data.txRate,
                                  color: Colors.green,
                                  width: 8,
                                  borderRadius: BorderRadius.zero,
                                ),
                              ],
                            );
                          }).toList(),
                          alignment: BarChartAlignment.spaceEvenly,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.trending_up, size: 48, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        'Collecting traffic data...',
                        style: GoogleFonts.titilliumWeb(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                      Text(
                        'Charts will appear after collecting data points',
                        style: GoogleFonts.titilliumWeb(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTrafficStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
        color: color.withOpacity(0.05),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Icon(Icons.trending_up, color: color, size: 16),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: GoogleFonts.titilliumWeb(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.titilliumWeb(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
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

  Widget _buildDhcpContent() {
    if (_isLoadingDhcp) {
      return const Center(child: CupertinoActivityIndicator());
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

  Widget _buildInterfacesContent() {
    if (_isLoadingInterfaces) {
      return const Center(child: CupertinoActivityIndicator());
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
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
        color: isActive ? discordSuccess.withOpacity(0.03) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isActive ? Colors.green[50] : Colors.grey[50],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.computer,
                  color: isActive ? Colors.green[600] : Colors.grey[600],
                  size: 20,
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
                        fontSize: 14,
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isDynamic
                      ? discordAccent.withOpacity(0.1)
                      : Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isDynamic ? discordAccent : Colors.orange,
                    width: 1,
                  ),
                ),
                child: Text(
                  isDynamic ? 'Dynamic' : 'Static',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 10,
                    color: isDynamic ? discordAccent : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (lease['mac-address']?.isNotEmpty == true) ...[
            Row(
              children: [
                Icon(Icons.wifi, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  lease['mac-address'],
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 12,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],
          if (lease['server']?.isNotEmpty == true) ...[
            Row(
              children: [
                Icon(Icons.dns, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  'Server: ${lease['server']}',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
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
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
        color: isRunning
            ? Colors.green.withOpacity(0.02)
            : Colors.red.withOpacity(0.01),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isRunning
                      ? discordAccent.withOpacity(0.8)
                      : Colors.red[50],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  _getInterfaceIcon(interface['type']?.toString() ?? ''),
                  color: isRunning
                      ? discordText.withOpacity(0.9)
                      : Colors.red[600],
                  size: 20,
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isRunning
                      ? discordAccent.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(
                    color: isRunning ? discordAccent : Colors.red,
                    width: 1,
                  ),
                ),
                child: Text(
                  isRunning ? 'Up' : 'down',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 10,
                    color: isRunning ? discordAccent : Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: discordMuted.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildDataStat(
                    'Download',
                    _formatBytes(rxBytes.toString()),
                    Icons.download,
                    Colors.blue,
                  ),
                ),
                Container(width: 1, height: 40, color: Colors.grey[300]),
                Expanded(
                  child: _buildDataStat(
                    'Upload',
                    _formatBytes(txBytes.toString()),
                    Icons.upload,
                    Colors.green,
                  ),
                ),
                Container(width: 1, height: 40, color: Colors.grey[300]),
                Expanded(
                  child: _buildDataStat(
                    'Total',
                    _formatBytes((rxBytes + txBytes).toString()),
                    Icons.data_usage,
                    Colors.purple,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataStat(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, size: 16, color: color),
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

  String _formatBitRateShort(int bitsPerSecond) {
    if (bitsPerSecond < 1000) return '${bitsPerSecond}';
    if (bitsPerSecond < 1000000)
      return '${(bitsPerSecond / 1000).toStringAsFixed(0)}K';
    if (bitsPerSecond < 1000000000)
      return '${(bitsPerSecond / 1000000).toStringAsFixed(0)}M';
    return '${(bitsPerSecond / 1000000000).toStringAsFixed(0)}G';
  }
}

class TrafficPoint {
  final DateTime timestamp;
  final double rxRate;
  final double txRate;

  TrafficPoint({
    required this.timestamp,
    required this.rxRate,
    required this.txRate,
  });
}
