import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/screens/hotspots/genprofile.dart';
import 'package:provider/provider.dart';

import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';

class ProfilesViewScreen extends StatefulWidget {
  const ProfilesViewScreen({super.key});

  @override
  State<ProfilesViewScreen> createState() => _ProfilesViewScreenState();
}

class _ProfilesViewScreenState extends State<ProfilesViewScreen> {
  List<Map<String, String>> profiles = [];
  List<Map<String, String>> filteredProfiles = [];
  bool isLoading = false;
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchProfiles();
  }

  Future<void> _deleteProfile(String profileName) async {
    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) {
      _showError('Not connected to router');
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Profile'),
        content: Text('Are you sure you want to delete "$profileName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => isLoading = true);

    try {
      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/profile/remove',
        {'numbers': profileName},
      );

      if (response != null) {
        bool success = false;
        for (var sentence in response) {
          if (sentence.isNotEmpty && sentence[0] == '!done') {
            success = true;
            break;
          }
        }

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Profile "$profileName" deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _fetchProfiles(); // Refresh the list
        } else {
          _showError('Failed to delete profile "$profileName"');
        }
      }
    } catch (e) {
      _showError('Error deleting profile: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchProfiles() async {
    setState(() {
      isLoading = true;
    });

    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) {
      setState(() {
        profiles = [];
        filteredProfiles = [];
        isLoading = false;
      });
      return;
    }

    try {
      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/profile/print',
      );

      if (response != null && response.isNotEmpty) {
        List<Map<String, String>> fetchedProfiles = [];

        for (var sentence in response) {
          if (sentence.isNotEmpty && sentence[0] == '!re') {
            String? name, rateLimit, sessionTimeout, idleTimeout, sharedUsers;

            for (var item in sentence) {
              if (item.startsWith('=name=')) name = item.substring(6);
              if (item.startsWith('=rate-limit='))
                rateLimit = item.substring(12);
              if (item.startsWith('=session-timeout='))
                sessionTimeout = item.substring(17);
              if (item.startsWith('=idle-timeout='))
                idleTimeout = item.substring(14);
              if (item.startsWith('=shared-users='))
                sharedUsers = item.substring(14);
            }

            if (name != null && name.isNotEmpty) {
              fetchedProfiles.add({
                'name': name,
                'rate_limit': rateLimit ?? 'Unlimited',
                'session_timeout': sessionTimeout ?? 'Unlimited',
                'idle_timeout': idleTimeout ?? 'Unlimited',
                'shared_users': sharedUsers ?? '1',
              });
            }
          }
        }

        setState(() {
          profiles = fetchedProfiles;
          filteredProfiles = fetchedProfiles;
        });
      }
    } catch (e) {
      _showError('Error fetching profiles: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _filterProfiles(String query) {
    setState(() {
      searchQuery = query;
      if (query.isEmpty) {
        filteredProfiles = profiles;
      } else {
        filteredProfiles = profiles
            .where(
              (profile) =>
                  profile['name']!.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();
      }
    });
  }

  String _formatTimeout(String timeout) {
    if (timeout == '0' || timeout.isEmpty) return 'Unlimited';

    try {
      int seconds = int.parse(timeout.replaceAll('s', ''));
      if (seconds >= 3600) {
        int hours = seconds ~/ 3600;
        int minutes = (seconds % 3600) ~/ 60;
        return hours > 0
            ? '${hours}h ${minutes > 0 ? '${minutes}m' : ''}'
            : '${minutes}m';
      } else if (seconds >= 60) {
        return '${seconds ~/ 60}m';
      } else {
        return '${seconds}s';
      }
    } catch (e) {
      return timeout;
    }
  }

  Color _getProfileColor(String profileName) {
    final colors = [
      discordAccent,
      discordDestructive,
      Colors.green,
      Colors.orange,
      discordSurface,
      Colors.purple,
      Colors.teal,
    ];
    return colors[profileName.hashCode.abs() % colors.length];
  }

  void _showProfileDetails(Map<String, String> profile) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              CupertinoIcons.person_circle,
              color: _getProfileColor(profile['name']!),
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                profile['name']!.toUpperCase(),
                style: GoogleFonts.titilliumWeb(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Rate Limit', profile['rate_limit']!),
            _buildDetailRow(
              'Session Timeout',
              _formatTimeout(profile['session_timeout']!),
            ),
            _buildDetailRow(
              'Idle Timeout',
              _formatTimeout(profile['idle_timeout']!),
            ),
            _buildDetailRow('Shared Users', profile['shared_users']!),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(CupertinoIcons.back),
        ),
        title: Row(
          children: [
            Text(
              'Active Profiles',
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
                '${filteredProfiles.length}',
                style: GoogleFonts.titilliumWeb(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: isLoading ? null : _fetchProfiles,
            icon: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(CupertinoIcons.refresh),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(60),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterProfiles,
              cursorColor: discordAccent,
              decoration: InputDecoration(
                hintText: 'Search profiles...',
                prefixIcon: Icon(CupertinoIcons.search, size: 20),

                hintStyle: GoogleFonts.titilliumWeb(
                  fontSize: 12,
                  fontWeight: FontWeight.w200,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: discordBorder.withOpacity(0.5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: discordBorder.withOpacity(0.5)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: discordAccent),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Consumer<RouterProvider>(
        builder: (context, routerProvider, child) {
          if (!routerProvider.isConnected) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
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
            return Center(child: CircularProgressIndicator());
          }

          if (filteredProfiles.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.person_3, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    searchQuery.isNotEmpty
                        ? 'No profiles found for "$searchQuery"'
                        : 'No profiles found',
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
            onRefresh: _fetchProfiles,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  int crossAxisCount = 2;
                  if (constraints.maxWidth >= 900) {
                    crossAxisCount = 3;
                  } else if (constraints.maxWidth >= 600) {
                    crossAxisCount = 2;
                  }

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.70,
                    ),
                    itemCount: filteredProfiles.length,
                    itemBuilder: (context, index) =>
                        _buildProfileCard(filteredProfiles[index]),
                  );
                },
              ),
            ),
          );
        },
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.all(8.0),
        child: FloatingActionButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (cxt) => CreateProfile()),
            );
          },
          backgroundColor: discordBorder,
          child: Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildProfileCard(Map<String, String> profile) {
    final profileColor = _getProfileColor(profile['name']!);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: discordBorder.withOpacity(0.5)),
      ),
      child: InkWell(
        onTap: () => _showProfileDetails(profile),
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: [
            // Header
            Stack(
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: profileColor,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        CupertinoIcons.person_circle,
                        color: Colors.white,
                        size: 24,
                      ),
                      SizedBox(height: 8),
                      Text(
                        profile['name']!,
                        style: GoogleFonts.titilliumWeb(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: Material(
                    color: Colors.transparent,
                    child: IconButton(
                      icon: Icon(CupertinoIcons.delete, color: Colors.white),
                      onPressed: () => _deleteProfile(profile['name']!),
                      tooltip: 'Delete Profile',
                    ),
                  ),
                ),
              ],
            ),

            // Content
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCardDetailRow(
                      Icons.speed,
                      'Rate',
                      profile['rate_limit']!,
                    ),
                    SizedBox(height: 8),
                    _buildCardDetailRow(
                      Icons.timer,
                      'Session',
                      _formatTimeout(profile['session_timeout']!),
                    ),
                    SizedBox(height: 8),
                    _buildCardDetailRow(
                      Icons.timer_off,
                      'Idle',
                      _formatTimeout(profile['idle_timeout']!),
                    ),
                    SizedBox(height: 8),
                    _buildCardDetailRow(
                      Icons.group,
                      'Users',
                      profile['shared_users']!,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[600]),
        SizedBox(width: 6),
        Text(
          '$label:',
          style: GoogleFonts.titilliumWeb(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.titilliumWeb(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
