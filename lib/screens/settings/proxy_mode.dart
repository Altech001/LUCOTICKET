import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class ProxyModeSwitch extends StatefulWidget {
  @override
  State<ProxyModeSwitch> createState() => _ProxyModeSwitchState();
}

class _ProxyModeSwitchState extends State<ProxyModeSwitch> {
  bool _proxyEnabled = false;
  bool _loading = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _fetchProxyStatus();
  }

  Future<void> _fetchProxyStatus() async {
    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) return;
    setState(() => _loading = true);
    try {
      final responses = await routerProvider.sendCommand('/ip/proxy/print');
      if (responses != null) {
        for (var response in responses) {
          if (response.isNotEmpty && response[0] == '!re') {
            for (String item in response) {
              if (item.startsWith('=enabled=')) {
                String enabled = item.replaceFirst('=enabled=', '');
                setState(() {
                  _proxyEnabled = enabled == 'true';
                });
                break;
              }
            }
          }
        }
      }
    } catch (e) {
      setState(() => _error = 'Failed to fetch proxy status');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleProxy() async {
    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) {
      setState(() => _error = 'Not connected to router.');
      return;
    }
    setState(() => _loading = true);
    try {
      if (_proxyEnabled) {
        await routerProvider.sendCommand('/ip/proxy/set', {
          'numbers': '0',
          'enabled': 'no',
        });
      } else {
        await routerProvider.sendCommand('/ip/proxy/set', {
          'numbers': '0',
          'enabled': 'yes',
        });
      }
      setState(() {
        _proxyEnabled = !_proxyEnabled;
        _error = '';
      });
    } catch (e) {
      setState(() => _error = 'Failed to toggle proxy: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.signal_cellular_alt, size: 20),
      title: Text(
        'Proxy Mode',
        style: GoogleFonts.titilliumWeb(
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
      ),
      subtitle: Text(
        _error.isNotEmpty ? _error : 'Configure the proxy patent',
        style: GoogleFonts.titilliumWeb(
          fontSize: 12,
          color: _error.isNotEmpty ? Colors.red : null,
        ),
      ),
      trailing: Switch(
        value: _proxyEnabled,
        onChanged: _loading ? null : (val) => _toggleProxy(),
        activeColor: discordAccent,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: _loading ? null : _toggleProxy,
    );
  }
}
