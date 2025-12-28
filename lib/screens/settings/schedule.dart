import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  bool _isLoading = false;

  Future<void> _executeAction(String command, String actionName) async {
    final confirmed = await _showConfirmDialog(actionName);
    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      final provider = context.read<RouterProvider>();
      if (!provider.isConnected) {
        _showMessage('Not connected to router', isError: true);
        return;
      }

      await provider.sendCommand(command);
      _showMessage('$actionName executed successfully');
    } catch (e) {
      _showMessage('Failed to execute $actionName', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _showConfirmDialog(String action) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Confirm Action', style: GoogleFonts.titilliumWeb()),
            content: Text(
              'Are you sure you want to $action the router?',
              style: GoogleFonts.titilliumWeb(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel', style: GoogleFonts.titilliumWeb()),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  action.toUpperCase(),
                  style: GoogleFonts.titilliumWeb(
                    color: action == 'shutdown' ? Colors.red : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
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
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        title: Text(
          'System Control',
          style: GoogleFonts.titilliumWeb(
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: Colors.grey[300]),
        ),
      ),
      body: Consumer<RouterProvider>(
        builder: (context, provider, _) {
          if (!provider.isConnected) {
            return _buildDisconnectedState();
          }

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildActionCard(
                  icon: Icons.restart_alt,
                  title: 'Restart Router',
                  description: 'Reboot the router system',
                  color: Colors.blue,
                  onTap: () => _executeAction('/system/reboot', 'restart'),
                ),
                const SizedBox(height: 16),
                _buildActionCard(
                  icon: Icons.power_settings_new,
                  title: 'Shutdown Router',
                  description: 'Power off the router system',
                  color: Colors.red,
                  onTap: () => _executeAction('/system/shutdown', 'shutdown'),
                ),
                const SizedBox(height: 16),
                _buildActionCard(
                  icon: Icons.play_arrow,
                  title: 'Run Script',
                  description: 'Execute custom router script',
                  color: Colors.green,
                  onTap: () =>
                      _executeAction('/system/script/run', 'run script'),
                ),
                if (_isLoading) ...[
                  const SizedBox(height: 32),
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Executing command...',
                    style: GoogleFonts.titilliumWeb(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.settings, color: Colors.blue[600], size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'System Management',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Control router system operations',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisconnectedState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Not Connected',
            style: GoogleFonts.titilliumWeb(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Connect to router to manage system',
            style: GoogleFonts.titilliumWeb(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          description,
          style: GoogleFonts.titilliumWeb(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          color: Colors.grey[400],
          size: 16,
        ),
        onTap: _isLoading ? null : onTap,
      ),
    );
  }
}
