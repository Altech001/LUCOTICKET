import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class Lucosheet extends StatefulWidget {
  const Lucosheet({super.key});

  @override
  State<Lucosheet> createState() => _LucosheetState();
}

class _LucosheetState extends State<Lucosheet> {
  bool isLoadingRouterInfo = true;
  Map<String, String> routerInfo = {};

  @override
  void initState() {
    super.initState();
    _fetchRouterInfo();
  }

  Future<void> _fetchRouterInfo() async {
    setState(() => isLoadingRouterInfo = true);

    try {
      final provider = Provider.of<RouterProvider>(context, listen: false);
      if (!provider.isConnected) {
        setState(() => isLoadingRouterInfo = false);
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
              if (item.startsWith('=version=')) {
                routerInfo['RouterOS'] = item.substring(9);
              }
              if (item.startsWith('=uptime=')) {
                routerInfo['Uptime'] = _formatUptime(item.substring(8));
              }
            }
          }
        }
      }

      // Fetch identity for router name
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
      // Handle error silently or show snackbar
      print('Error fetching router info: $e');
    } finally {
      setState(() => isLoadingRouterInfo = false);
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
        if (int.parse(weeks) > 0) result.add('${weeks}w');
        if (int.parse(days) > 0) result.add('${days}d');
        if (int.parse(hours) > 0) result.add('${hours}h');
        if (int.parse(minutes) > 0) result.add('${minutes}m');

        return result.join(' ');
      }
      return uptime;
    } catch (e) {
      return uptime;
    }
  }

  Widget _buildRouterInfoCard() {
    return Container(
      margin: EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                CupertinoIcons.info_circle,
                size: 20,
                color: Colors.blue[600],
              ),
              const SizedBox(width: 8),
              Center(
                child: Text(
                  'Router Information',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
              ),
              const Spacer(),
              if (isLoadingRouterInfo)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                GestureDetector(
                  onTap: _fetchRouterInfo,
                  child: Icon(
                    CupertinoIcons.refresh,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (isLoadingRouterInfo)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              ),
            )
          else if (routerInfo.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(
                      CupertinoIcons.wifi_slash,
                      size: 48,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Router not connected',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.5,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: routerInfo.length,
              itemBuilder: (context, index) {
                final entry = routerInfo.entries.elementAt(index);
                return _buildInfoGridItem(entry.key, entry.value);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildInfoGridItem(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.titilliumWeb(
              fontSize: 10,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.titilliumWeb(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Router Information Card
            _buildRouterInfoCard(),
          ],
        ),
      ),
    );
  }
}
