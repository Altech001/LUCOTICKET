import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:lucome/components/lucoawse.dart';

import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:lucoticket/screens/settings/routerinfo.dart';
import 'package:provider/provider.dart';

class Lucoaccount extends StatefulWidget {
  const Lucoaccount({super.key});

  @override
  State<Lucoaccount> createState() => _LucoaccountState();
}

class _LucoaccountState extends State<Lucoaccount> {
  String username = 'Luco';
  String email = 'lucohotspot@gmail.com';
  String role = 'Controller';
  bool notificationsEnabled = true;
  bool coolDownEnabled = false;

  // Controllers for edit profile
  late TextEditingController usernameController;
  late TextEditingController emailController;

  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController(text: username);
    emailController = TextEditingController(text: email);
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(CupertinoIcons.back),
        ),
        title: Text(
          'Account',
          style: GoogleFonts.titilliumWeb(
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(height: 1, color: Colors.grey[300]),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Section
            Consumer<RouterProvider>(
              builder: (context, routerProvider, child) {
                return Container(
                  margin: const EdgeInsets.all(16),

                  // padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Profile Avatar
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: discordAccent,
                        child: Text(
                          username[0].toUpperCase(),
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // User Info
                      Text(
                        username,
                        style: GoogleFonts.titilliumWeb(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: GoogleFonts.titilliumWeb(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: discordAccent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          routerProvider.isConnected
                              ? routerProvider.routerIdentity
                              : role,
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Router Connection Status
            Consumer<RouterProvider>(
              builder: (context, routerProvider, child) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: routerProvider.isConnected
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: routerProvider.isConnected
                          ? Colors.green.withOpacity(0.3)
                          : Colors.red.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        routerProvider.isConnected
                            ? Icons.wifi
                            : Icons.wifi_off,
                        color: routerProvider.isConnected
                            ? Colors.green
                            : Colors.red,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Router Connection',
                              style: GoogleFonts.titilliumWeb(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              routerProvider.getConnectionStatus(),
                              style: GoogleFonts.titilliumWeb(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (routerProvider.isConnected) ...[
                              Text(
                                'Duration: ${routerProvider.getConnectionDuration()}',
                                style: GoogleFonts.titilliumWeb(
                                  fontSize: 10,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Settings Section
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                // color: Colors.grey[50],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildSettingsItem(
                    icon: Icons.perm_device_info,
                    title: 'Router Information',
                    subtitle: 'Know more about the mikrotik',
                    iconColor: Colors.red,
                    titleColor: Colors.red,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (ctx) => RouterInfoScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // App Version
            Text(
              'Lucoticket v1.0',
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                color: Colors.grey[400],
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? Colors.grey[600], size: 20),
      title: Text(
        title,
        style: GoogleFonts.titilliumWeb(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: titleColor,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.titilliumWeb(fontSize: 14, color: Colors.grey[600]),
      ),
      trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
      onTap: onTap,
    );
  }

  Widget _buildSettingsToggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey[600]),
      title: Text(
        title,
        style: GoogleFonts.titilliumWeb(
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.titilliumWeb(fontSize: 14, color: Colors.grey[600]),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: discordAccent,
      ),
    );
  }
}
