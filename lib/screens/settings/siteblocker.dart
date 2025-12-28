// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/labelinput.dart';
import 'package:lucoticket/components/lucobutton.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:lucoticket/screens/settings/proxy_mode.dart';
import 'package:provider/provider.dart';

class BlockedSite {
  final String id;
  final String host;
  final bool isEnabled;

  BlockedSite({required this.id, required this.host, required this.isEnabled});

  factory BlockedSite.fromResponse(List<String> response) {
    String id = '', host = '';
    bool isEnabled = true;

    for (String item in response) {
      if (item.startsWith('=.id='))
        id = item.substring(5);
      else if (item.startsWith('=dst-host='))
        host = item.substring(10);
      else if (item.startsWith('=disabled='))
        isEnabled = item.substring(11) != 'true';
    }

    return BlockedSite(id: id, host: host, isEnabled: isEnabled);
  }
}

class Siteblocker extends StatefulWidget {
  const Siteblocker({super.key});

  @override
  State<Siteblocker> createState() => _SiteblockerState();
}

class _SiteblockerState extends State<Siteblocker> {
  final TextEditingController _siteController = TextEditingController();
  List<BlockedSite> _blockedSites = [];
  bool _isLoading = false;
  bool _proxyEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _siteController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) {
      _showMessage('Connect to router first', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _checkProxyStatus();
      await _loadBlockedSites();
    } catch (e) {
      _showMessage('Error: ${e.toString()}', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _checkProxyStatus() async {
    final provider = context.read<RouterProvider>();
    final responses = await provider.sendCommand('/ip/proxy/print');

    if (responses != null) {
      for (var response in responses) {
        if (response.isNotEmpty && response[0] == '!re') {
          for (String item in response) {
            if (item.startsWith('=enabled=')) {
              setState(() => _proxyEnabled = item.substring(9) == 'true');
              return;
            }
          }
        }
      }
    }
    setState(() => _proxyEnabled = false);
  }

  Future<void> _loadBlockedSites() async {
    final provider = context.read<RouterProvider>();
    final responses = await provider.sendCommand('/ip/proxy/access/print');

    if (responses == null) return;

    final sites = responses
        .where((response) => response.isNotEmpty && response[0] == '!re')
        .map((response) => BlockedSite.fromResponse(response))
        .where((site) => site.host.isNotEmpty && !site.host.startsWith('!'))
        .toList();

    setState(() => _blockedSites = sites);
  }

  // Future<void> _toggleProxy() async {
  //   final provider = context.read<RouterProvider>();
  //   setState(() => _isLoading = true);

  //   try {
  //     await provider.sendCommand('/ip/proxy/set', {
  //       'numbers': '0',
  //       'enabled': _proxyEnabled ? 'no' : 'yes',
  //     });

  //     setState(() => _proxyEnabled = !_proxyEnabled);
  //     _showMessage('Proxy ${_proxyEnabled ? 'enabled' : 'disabled'}');
  //   } catch (e) {
  //     _showMessage('Failed to toggle proxy', isError: true);
  //   } finally {
  //     setState(() => _isLoading = false);
  //   }
  // }

  Future<void> _blockSite() async {
    final site = _siteController.text.trim();
    if (site.isEmpty) {
      _showMessage('Enter a website to block', isError: true);
      return;
    }

    final provider = context.read<RouterProvider>();
    setState(() => _isLoading = true);

    try {
      await provider.sendCommand('/ip/proxy/access/add', {
        'dst-host': site,
        'action': 'deny',
      });

      _siteController.clear();
      await _loadBlockedSites();
      _showMessage('Blocked: $site');
    } catch (e) {
      _showMessage('Failed to block site', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _unblockSite(BlockedSite site) async {
    final confirmed = await _showConfirmDialog(
      'Unblock Site',
      'Unblock ${site.host}?',
    );

    if (!confirmed) return;

    final provider = context.read<RouterProvider>();

    try {
      await provider.sendCommand('/ip/proxy/access/remove', {
        'numbers': site.id,
      });

      await _loadBlockedSites();
      _showMessage('Unblocked: ${site.host}');
    } catch (e) {
      _showMessage('Failed to unblock site', isError: true);
    }
  }

  Future<void> _toggleSite(BlockedSite site) async {
    final provider = context.read<RouterProvider>();

    try {
      await provider.sendCommand('/ip/proxy/access/set', {
        'numbers': site.id,
        'disabled': site.isEnabled ? 'yes' : 'no',
      });

      await _loadBlockedSites();
      _showMessage('${site.host} ${site.isEnabled ? 'disabled' : 'enabled'}');
    } catch (e) {
      _showMessage('Failed to toggle site', isError: true);
    }
  }

  Future<bool> _showConfirmDialog(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title, style: GoogleFonts.titilliumWeb()),
            content: Text(message, style: GoogleFonts.titilliumWeb()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel', style: GoogleFonts.titilliumWeb()),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  'Confirm',
                  style: GoogleFonts.titilliumWeb(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.titilliumWeb(color: Colors.white),
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            SliverToBoxAdapter(child: _buildStatusCard()),
            SliverToBoxAdapter(child: _buildProxyToggle()),
            SliverToBoxAdapter(child: _buildAddSiteSection()),
            _buildSitesList(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      // backgroundColor: Colors.white,
      centerTitle: true,
      title: Text(
        'Site Blocker',
        style: GoogleFonts.titilliumWeb(
          fontSize: 18,
          fontWeight: FontWeight.w500,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(CupertinoIcons.refresh),
          onPressed: _isLoading ? null : _loadData,
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Text(
        'Block websites through your router\'s proxy',
        style: GoogleFonts.titilliumWeb(fontSize: 16, color: Colors.grey[600]),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildStatusCard() {
    return Consumer<RouterProvider>(
      builder: (context, provider, _) {
        final isConnected = provider.isConnected;
        return Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            // color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isConnected ? Colors.green.shade200 : Colors.red.shade200,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (isConnected ? Colors.green : Colors.red).shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isConnected
                          ? CupertinoIcons.wifi
                          : CupertinoIcons.wifi_slash,
                      color: isConnected
                          ? Colors.green.shade600
                          : Colors.red.shade600,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isConnected ? 'Router Connected' : 'Not Connected',
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isConnected
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                        if (isConnected)
                          Text(
                            'Proxy: ${provider.getConnectionStatus().toString()}',
                            style: GoogleFonts.titilliumWeb(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProxyToggle() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: ProxyModeSwitch(),
    );
  }

  Widget _buildAddSiteSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        // color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.5))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Block New Site',
            style: GoogleFonts.titilliumWeb(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Labelnput(hintText: 'eg. xnxx.com & more...',
          controller: _siteController,
          ),
          const SizedBox(height: 12),
          Lucobtn(
            lucobtnColor: discordAccent,
            lucobtnText: 'Block Site',
            onTap: _blockSite,
          ),
        ],
      ),
    );
  }

  Widget _buildSitesList() {
    if (_blockedSites.isEmpty) {
      return SliverToBoxAdapter(child: _buildEmptyState());
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildSiteCard(_blockedSites[index]),
          childCount: _blockedSites.length,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.5))
      ),
      child: Column(
        children: [
          Icon(CupertinoIcons.shield_slash, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No blocked sites',
            style: GoogleFonts.titilliumWeb(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add websites to block them',
            style: GoogleFonts.titilliumWeb(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSiteCard(BlockedSite site) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.5))
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: site.isEnabled ? Colors.red.shade50 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            site.isEnabled
                ? CupertinoIcons.shield_slash_fill
                : CupertinoIcons.shield_slash,
            color: site.isEnabled ? Colors.red.shade600 : Colors.grey.shade600,
            size: 20,
          ),
        ),
        title: Text(
          site.host,
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: site.isEnabled ? Colors.black87 : Colors.grey[600],
          ),
        ),
        subtitle: Text(
          site.isEnabled ? 'Blocked' : 'Disabled',
          style: GoogleFonts.titilliumWeb(
            fontSize: 14,
            color: site.isEnabled ? Colors.red[600] : Colors.grey[500],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                site.isEnabled
                    ? CupertinoIcons.pause_circle
                    : CupertinoIcons.play_circle,
                size: 20,
              ),
              onPressed: () => _toggleSite(site),
              color: Colors.blue.shade600,
            ),
            IconButton(
              icon: const Icon(CupertinoIcons.delete, size: 20),
              onPressed: () => _unblockSite(site),
              color: Colors.red.shade600,
            ),
          ],
        ),
      ),
    );
  }
}
