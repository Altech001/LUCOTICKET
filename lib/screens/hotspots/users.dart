// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/screens/hotspots/geneuser.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';

class UsersTableScreen extends StatefulWidget {
  const UsersTableScreen({super.key});

  @override
  State<UsersTableScreen> createState() => _UsersTableScreenState();
}

class _UsersTableScreenState extends State<UsersTableScreen> {
  List<Map<String, String>> users = [];
  List<Map<String, String>> filteredUsers = [];
  bool isLoading = false;
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() {
      isLoading = true;
    });

    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) {
      setState(() {
        users = [];
        filteredUsers = [];
        isLoading = false;
      });
      return;
    }

    try {
      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/print',
      );

      if (response != null && response.isNotEmpty) {
        List<Map<String, String>> fetchedUsers = [];

        for (var sentence in response) {
          if (sentence.isNotEmpty && sentence[0] == '!re') {
            String? name,
                password,
                profile,
                id,
                disabled,
                limitUptime,
                limitBytesTotal;

            for (var item in sentence) {
              if (item.startsWith('=.id=')) id = item.substring(5);
              if (item.startsWith('=name=')) name = item.substring(6);
              if (item.startsWith('=password=')) password = item.substring(10);
              if (item.startsWith('=profile=')) profile = item.substring(9);
              if (item.startsWith('=disabled=')) disabled = item.substring(10);
              if (item.startsWith('=limit-uptime='))
                limitUptime = item.substring(15);
              if (item.startsWith('=limit-bytes-total='))
                limitBytesTotal = item.substring(20);
            }

            if ((name?.isNotEmpty ?? false) &&
                (id?.isNotEmpty ?? false) &&
                name != password) {
              String status = (disabled == 'true') ? 'Disabled' : 'Active';

              fetchedUsers.add({
                'id': id ?? 'N/A',
                'name': name ?? 'Unknown',
                'password': password ?? 'N/A',
                'profile': profile ?? 'default',
                'status': status,
                'uptime_limit': limitUptime ?? 'Unlimited',
                'data_limit': limitBytesTotal ?? 'Unlimited',
              });
            }
          }
        }

        setState(() {
          users = fetchedUsers;
          filteredUsers = fetchedUsers;
        });
      }
    } catch (e) {
      _showError('Error fetching users: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _filterUsers(String query) {
    setState(() {
      searchQuery = query;
      if (query.isEmpty) {
        filteredUsers = users;
      } else {
        filteredUsers = users
            .where(
              (user) =>
                  user['name']!.toLowerCase().contains(query.toLowerCase()) ||
                  user['profile']!.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();
      }
    });
  }

  Future<void> _deleteUser(String id, String name) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete User'),
        content: Text('Are you sure you want to delete "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: Colors.red)),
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
        await routerProvider.sendCommand('/ip/hotspot/user/remove', {
          'numbers': id,
        });
        _showSuccess('User "$name" deleted successfully');
        _fetchUsers();
      } catch (e) {
        _showError('Error deleting user: $e');
      }
    }
  }

  Future<void> _shareUser(Map<String, String> user) async {
    String shareText =
        '''
Username: ${user['name']}
Password: ${user['password']}
Profile: ${user['profile']}
Status: ${user['status']}
Time Limit: ${user['uptime_limit']}
Data Limit: ${_formatBytes(user['data_limit']!)}
''';
    await Share.share(shareText, subject: 'User Credentials - ${user['name']}');
  }

  Future<void> _downloadSingleUser(Map<String, String> user) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Container(
              width: 300,
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 2),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text(
                    'Luco User Credentials',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    'Username: ${user['name']}',
                    style: pw.TextStyle(fontSize: 16),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'Password: ${user['password']}',
                    style: pw.TextStyle(fontSize: 16),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'Profile: ${user['profile']}',
                    style: pw.TextStyle(fontSize: 14),
                  ),
                  pw.Text(
                    'Status: ${user['status']}',
                    style: pw.TextStyle(fontSize: 14),
                  ),
                  if (user['uptime_limit'] != 'Unlimited')
                    pw.Text(
                      'Time Limit: ${user['uptime_limit']}',
                      style: pw.TextStyle(fontSize: 14),
                    ),
                  if (user['data_limit'] != 'Unlimited')
                    pw.Text(
                      'Data Limit: ${_formatBytes(user['data_limit']!)}',
                      style: pw.TextStyle(fontSize: 14),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'user_${user['name']}.pdf',
    );
  }

  Future<void> _downloadAllUsers() async {
    if (filteredUsers.isEmpty) {
      _showError('No users to download');
      return;
    }

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Luco Users Report',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Table(
                border: pw.TableBorder.all(),
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      pw.Padding(
                        padding: pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Username',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Password',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Profile',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.Padding(
                        padding: pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Status',
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  ...filteredUsers.map(
                    (user) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: pw.EdgeInsets.all(8),
                          child: pw.Text(user['name']!),
                        ),
                        pw.Padding(
                          padding: pw.EdgeInsets.all(8),
                          child: pw.Text(user['password']!),
                        ),
                        pw.Padding(
                          padding: pw.EdgeInsets.all(8),
                          child: pw.Text(user['profile']!),
                        ),
                        pw.Padding(
                          padding: pw.EdgeInsets.all(8),
                          child: pw.Text(user['status']!),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'all_users_report.pdf',
    );

    _showSuccess('${filteredUsers.length} users downloaded successfully');
  }

  String _formatBytes(String bytes) {
    try {
      int bytesInt = int.parse(bytes);
      if (bytesInt >= 1024 * 1024 * 1024) {
        return '${(bytesInt / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
      } else if (bytesInt >= 1024 * 1024) {
        return '${(bytesInt / (1024 * 1024)).toStringAsFixed(1)}MB';
      } else if (bytesInt >= 1024) {
        return '${(bytesInt / 1024).toStringAsFixed(1)}KB';
      } else {
        return '${bytesInt}B';
      }
    } catch (e) {
      return bytes;
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Row(
          children: [
            Text(
              ' Avaliable Users ',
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
                '${filteredUsers.length}',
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
            onPressed: isLoading ? null : _fetchUsers,
            icon: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(CupertinoIcons.refresh),
          ),
          IconButton(
            onPressed: filteredUsers.isNotEmpty ? _downloadAllUsers : null,
            icon: Icon(CupertinoIcons.printer),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(60),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterUsers,
              decoration: InputDecoration(
                hintText: 'Search users...',
                hintStyle: GoogleFonts.titilliumWeb(
                  fontSize: 12,
                  fontWeight: FontWeight.w200,
                ),
                prefixIcon: Icon(CupertinoIcons.search),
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
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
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

          if (filteredUsers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.person, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    searchQuery.isNotEmpty
                        ? 'No users found for "$searchQuery"'
                        : 'No users found',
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
            onRefresh: _fetchUsers,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  headingRowColor: MaterialStateProperty.all(discordBackground),
                  headingTextStyle: GoogleFonts.titilliumWeb(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                  dataTextStyle: GoogleFonts.titilliumWeb(fontSize: 12),
                  columns: [
                    DataColumn(label: Text('Username')),
                    DataColumn(label: Text('Password')),
                    DataColumn(label: Text('Profile')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Time Limit')),
                    DataColumn(label: Text('Data Limit')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filteredUsers.map((user) {
                    return DataRow(
                      cells: [
                        DataCell(Text(user['name']!)),
                        DataCell(
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: user['password']!),
                              );
                              _showSuccess('Password copied to clipboard');
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(user['password']!),
                                SizedBox(width: 4),
                                Icon(
                                  CupertinoIcons.doc_on_clipboard,
                                  size: 14,
                                  color: Colors.blue,
                                ),
                              ],
                            ),
                          ),
                        ),
                        DataCell(Text(user['profile']!)),
                        DataCell(
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: user['status'] == 'Active'
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              user['status']!,
                              style: TextStyle(
                                color: user['status'] == 'Active'
                                    ? Colors.green
                                    : Colors.red,
                                fontWeight: FontWeight.w500,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text(user['uptime_limit']!)),
                        DataCell(Text(_formatBytes(user['data_limit']!))),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  CupertinoIcons.share,
                                  size: 16,
                                  color: Colors.blue,
                                ),
                                onPressed: () => _shareUser(user),
                                tooltip: 'Share',
                              ),
                              IconButton(
                                icon: Icon(
                                  CupertinoIcons.cloud_download,
                                  size: 16,
                                  color: Colors.green,
                                ),
                                onPressed: () => _downloadSingleUser(user),
                                tooltip: 'Download',
                              ),
                              IconButton(
                                icon: Icon(
                                  CupertinoIcons.trash,
                                  size: 16,
                                  color: Colors.red,
                                ),
                                onPressed: () =>
                                    _deleteUser(user['id']!, user['name']!),
                                tooltip: 'Delete',
                              ),
                            ],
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

      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => CreateUser()),
          );
        },
        backgroundColor: discordBorder,
        child: Icon(Icons.person_add_alt_sharp, color: discordText),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
