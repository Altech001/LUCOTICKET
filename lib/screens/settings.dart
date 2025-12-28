// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/core/themeprovider.dart';
import 'package:lucoticket/screens/settings/developer.dart';
import 'package:lucoticket/screens/settings/filescreen.dart';
import 'package:lucoticket/screens/settings/logscreen.dart';
import 'package:lucoticket/screens/settings/lucoaccount.dart';
import 'package:lucoticket/screens/settings/notify.dart';
import 'package:lucoticket/screens/settings/reports.dart';
import 'package:lucoticket/screens/settings/routerinfo.dart';
import 'package:lucoticket/screens/settings/schedule.dart';
import 'package:lucoticket/screens/settings/siteblocker.dart';
import 'package:provider/provider.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) => Scaffold(
        appBar: _buildAppBar(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildRouterSection(context),
              const SizedBox(height: 24),
              _buildReportSection(context),
              const SizedBox(height: 24),
              _buildPreferencesSection(context),
              const SizedBox(height: 24),
              _buildSystemSection(context),
              const SizedBox(height: 24),
              _buildAboutSection(context),
            ],
          ),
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
        'Settings',
        style: GoogleFonts.titilliumWeb(
          fontSize: 18,
          fontWeight: FontWeight.w400,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(
            CupertinoIcons.qrcode_viewfinder,
            // color: Colors.black87,
          ),
          onPressed: () {},
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: Colors.grey[300]),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        border: Border.all(width: 1, color: discordBorder.withOpacity(.2)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: discordAccent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.settings, color: discordAccent, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Router Management',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Configure your router settings',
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

  Widget _buildRouterSection(BuildContext context) {
    return _buildSection(
      title: 'Router',
      items: [
        _SettingsItem(
          icon: Icons.router_outlined,
          title: 'Router Config',
          subtitle: 'View all router info',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => RouterInfoScreen()),
            );
          },
        ),
        _SettingsItem(
          icon: Icons.vpn_lock_outlined,
          title: 'Block Sites',
          subtitle: 'Manage blocked websites',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => Siteblocker()),
            );
          },
        ),
        _SettingsItem(
          icon: CupertinoIcons.folder_badge_plus,
          title: 'Files',
          subtitle: 'View router files',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => Filesscreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildReportSection(BuildContext context) {
    return _buildSection(
      title: 'Reports',
      items: [
        _SettingsItem(
          icon: Icons.router_outlined,
          title: 'Daily Report',
          subtitle: 'View daily usage report',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => ReportsScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPreferencesSection(BuildContext context) {
    return _buildSection(
      title: 'Preferences',
      items: [
        _SettingsItem(
          icon: Icons.notifications,
          title: 'Notifications',
          subtitle: 'Manage alerts',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => NotifyScreen()),
            );
          },
        ),
        _SettingsItem(
          icon: CupertinoIcons.person,
          title: 'Account',
          subtitle: 'Manage your account',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => Lucoaccount()),
            );
          },
        ),
        Consumer<ThemeProvider>(
          builder: (context, themeProvider, child) => _SettingsToggleItem(
            onChanged: (value) {
              themeProvider.toggleTheme();
            },
            icon: themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
            title: 'Dark Mode',
            subtitle: themeProvider.isDarkMode
                ? 'Switch to light mode'
                : 'Switch to dark mode',
            value: themeProvider.isDarkMode,
          ),
        ),
      ],
    );
  }

  Widget _buildSystemSection(BuildContext context) {
    return _buildSection(
      title: 'System',
      items: [
        _SettingsItem(
          icon: CupertinoIcons.drop,
          title: 'Logs',
          subtitle: 'View system logs',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => LogScreen()),
            );
          },
        ),
        _SettingsItem(
          icon: CupertinoIcons.bolt_horizontal_circle,
          title: 'Schedule',
          subtitle: 'Reboot and shutdown options',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => ScheduleScreen()),
            );
          },
        ),
        _SettingsToggleItem(
          icon: Icons.mobile_friendly,
          title: 'Auto Updates',
          subtitle: 'Automatic app updates',
          value: true,
          onChanged: (value) {},
        ),
      ],
    );
  }

  Widget _buildAboutSection(BuildContext context) {
    return _buildSection(
      title: 'About',
      items: [
        _SettingsItem(
          icon: CupertinoIcons.person,
          title: 'Developer',
          subtitle: 'App information',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (ctx) => Developer()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSection({required String title, required List<Widget> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            title,
            style: GoogleFonts.titilliumWeb(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            border: Border.all(width: 1, color: discordBorder.withOpacity(.2)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: items.map((item) {
              final isLast = item == items.last;
              return Column(
                children: [
                  item,
                  if (!isLast)
                    Divider(
                      height: 0.8,
                      indent: 56,
                      color: discordBorder.withOpacity(.1),
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(width: 1, color: discordBorder.withOpacity(.5)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: Colors.grey[700]),
      ),
      title: Text(
        title,
        style: GoogleFonts.titilliumWeb(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.titilliumWeb(fontSize: 13, color: Colors.grey[600]),
      ),
      trailing: Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
      onTap: onTap,
    );
  }
}

class _SettingsToggleItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggleItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(width: 1, color: discordBorder.withOpacity(.5)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: Colors.grey[700]),
      ),
      title: Text(
        title,
        style: GoogleFonts.titilliumWeb(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.titilliumWeb(fontSize: 13, color: Colors.grey[600]),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: discordAccent,

        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
