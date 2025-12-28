import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

// Model class for sales records
class SaleRecord {
  final String date;
  final String time;
  final String username;
  final double price;
  final String profile;
  final String comment;

  SaleRecord({
    required this.date,
    required this.time,
    required this.username,
    required this.price,
    required this.profile,
    required this.comment,
  });
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool isLoading = true;
  bool isSearching = false;
  List<SaleRecord> salesRecords = [];
  Map<String, double> dailyTotal = {};
  Map<String, double> monthlyTotal = {};
  String _searchQuery = '';
  String _filterStatus = 'all'; // all, today, week, month
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchReports() async {
    setState(() => isLoading = true);

    try {
      final provider = Provider.of<RouterProvider>(context, listen: false);
      if (!provider.isConnected) {
        _showError('Not connected to router');
        return;
      }

      // Get active hotspot users
      print('Fetching active users...');
      final activeUsers = await provider.sendCommand(
        '/ip/hotspot/active/print',
        null,
      );
      final activeCount = activeUsers?.length ?? 0;

      // Get all hotspot users
      print('Fetching all users...');
      final allUsers = await provider.sendCommand(
        '/ip/hotspot/user/print',
        null,
      );
      final totalUsers = allUsers?.length ?? 0;

      // Initialize dailyTotal with active and total counts
      dailyTotal = {
        'active': activeCount.toDouble(),
        'total': totalUsers.toDouble(),
      };

      // Fetch voucher records
      print('Fetching scripts...');
      final response = await provider.sendCommand('/system/script/print', null);

      if (response == null) {
        _showError('Could not access router scripts');
        return;
      }

      print('Found ${response.length} responses');
      List<SaleRecord> records = [];

      for (var sentence in response) {
        if (sentence.isNotEmpty && sentence[0] == '!re') {
          print('Processing sentence: $sentence');
          String? name;
          for (var item in sentence) {
            if (item.startsWith('=name=')) {
              name = item.substring(6);
            }
          }
          if (name != null) {
            print('Processing script name: $name');
            try {
              final parts = name.split('-|-');
              if (parts.length >= 9) {
                records.add(
                  SaleRecord(
                    date: parts[0],
                    time: parts[1],
                    username: parts[2],
                    price: double.tryParse(parts[3]) ?? 0,
                    profile: parts[7],
                    comment: parts[8],
                  ),
                );
                print('Added record: ${parts[2]} - Price: ${parts[3]}');
              } else {
                print('Invalid parts length: ${parts.length}');
                print('Script content: $name');
              }
            } catch (e) {
              print('Error parsing script: $e');
            }
          }
        }
      }

      // Sort records by date and time
      records.sort((a, b) {
        try {
          int dateComp = b.date.compareTo(a.date);
          if (dateComp != 0) return dateComp;
          return b.time.compareTo(a.time);
        } catch (e) {
          return 0;
        }
      });

      // Calculate totals
      final savedActiveCount = dailyTotal['active'];
      final savedTotalUsers = dailyTotal['total'];
      dailyTotal.clear();
      monthlyTotal.clear();

      // Restore active and total user counts
      if (savedActiveCount != null) dailyTotal['active'] = savedActiveCount;
      if (savedTotalUsers != null) dailyTotal['total'] = savedTotalUsers;

      for (var record in records) {
        try {
          // Add sales data with a prefix to distinguish from user counts
          String salesKey = 'sales_${record.date}';
          dailyTotal[salesKey] = (dailyTotal[salesKey] ?? 0) + record.price;
          String month = record.date.substring(0, 7); // Get MMM/yyyy
          monthlyTotal[month] = (monthlyTotal[month] ?? 0) + record.price;
          print('Added to totals: ${record.date} - ${record.price}');
        } catch (e) {
          print('Error calculating totals: $e');
        }
      }

      setState(() {
        salesRecords = records;
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching reports: $e');
      _showError('Error fetching reports: $e');
      setState(() => isLoading = false);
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

  Future<void> _exportToCSV() async {
    try {
      final provider = Provider.of<RouterProvider>(context, listen: false);
      if (!provider.isConnected) {
        _showError('Not connected to router');
        return;
      }

      // Generate CSV content
      final buffer = StringBuffer();
      buffer.writeln('Date,Time,Username,Price,Profile,Comment');

      final filteredRecords = _getFilteredRecords();
      for (var record in filteredRecords) {
        buffer.writeln(
          '${record.date},${record.time},${record.username},${record.price},${record.profile},${record.comment}',
        );
      }

      // Get downloads directory
      final dir = await getDownloadsDirectory();
      if (dir == null) {
        _showError('Could not access downloads directory');
        return;
      }

      // Generate filename with current date
      final now = DateTime.now();
      final filename =
          'sales_report_${now.year}${now.month}${now.day}_${now.hour}${now.minute}.csv';
      final file = File('${dir.path}/$filename');

      // Write CSV file
      await file.writeAsString(buffer.toString());
      _showSuccess('Report exported to ${file.path}');
    } catch (e) {
      _showError('Error exporting report: $e');
    }
  }

  Future<void> _showDeleteDialog() async {
    String? selectedComment;

    // Get unique comments from sales records
    final uniqueComments =
        salesRecords
            .map((record) => record.comment)
            .where((comment) => comment.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    return showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: Text(
            'Clear Sales Records',
            style: GoogleFonts.poppins(fontSize: 18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Select a comment to delete specific records or cancel to keep all',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: discordBorder.withOpacity(0.5)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: selectedComment,
                    hint: Text(
                      'Select comment',
                      style: GoogleFonts.poppins(fontSize: 14),
                    ),
                    items: uniqueComments.map((comment) {
                      return DropdownMenuItem(
                        value: comment,
                        child: Text(
                          comment,
                          style: GoogleFonts.poppins(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedComment = value;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel', style: GoogleFonts.poppins()),
            ),
            ElevatedButton(
              onPressed: selectedComment == null
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      _deleteRecords(selectedComment!);
                    },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.red.withOpacity(0.3),
              ),
              child: Text('Delete', style: GoogleFonts.poppins()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteRecords(String comment) async {
    try {
      final provider = Provider.of<RouterProvider>(context, listen: false);
      if (!provider.isConnected) {
        _showError('Not connected to router');
        return;
      }

      setState(() => isLoading = true);

      if (comment.isEmpty) {
        // Delete all records with comment 'mikhmon'
        await provider.sendCommand('/system/script/remove', {
          'numbers': '*',
          '?comment': 'mikhmon',
        });
        _showSuccess('All sales records cleared');
      } else {
        // Find and delete records with matching comment
        final response = await provider.sendCommand('/system/script/print', {
          '?comment': 'mikhmon',
        });

        if (response != null) {
          for (var sentence in response) {
            if (sentence.isNotEmpty && sentence[0] == '!re') {
              String? id;
              String? name;

              for (var item in sentence) {
                if (item.startsWith('=.id=')) {
                  id = item.substring(5);
                }
                if (item.startsWith('=name=')) {
                  name = item.substring(6);
                }
              }

              if (id != null && name != null) {
                final parts = name.split('-|-');
                if (parts.length >= 9 && parts[8] == comment) {
                  await provider.sendCommand('/system/script/remove', {
                    'numbers': id,
                  });
                }
              }
            }
          }
          _showSuccess('Records with comment "$comment" cleared');
        }
      }

      // Refresh the list
      await _fetchReports();
    } catch (e) {
      _showError('Error deleting records: $e');
      setState(() => isLoading = false);
    }
  }

  List<SaleRecord> _getFilteredRecords() {
    var filtered = salesRecords;
    final now = DateTime.now();
    final today = DateFormat('MMM/dd/yyyy').format(now);

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (record) =>
                record.username.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                record.profile.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                record.comment.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ),
          )
          .toList();
    }

    // Apply date filter
    switch (_filterStatus) {
      case 'today':
        filtered = filtered.where((record) => record.date == today).toList();
        break;
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 7));
        filtered = filtered.where((record) {
          try {
            final recordDate = DateFormat('MMM/dd/yyyy').parse(record.date);
            return recordDate.isAfter(weekAgo);
          } catch (e) {
            return false;
          }
        }).toList();
        break;
      case 'month':
        final monthAgo = now.subtract(const Duration(days: 30));
        filtered = filtered.where((record) {
          try {
            final recordDate = DateFormat('MMM/dd/yyyy').parse(record.date);
            return recordDate.isAfter(monthAgo);
          } catch (e) {
            return false;
          }
        }).toList();
        break;
    }

    return filtered;
  }

  String _getFilterLabel(String filter) {
    switch (filter) {
      case 'today':
        return 'Today';
      case 'week':
        return 'Last 7 Days';
      case 'month':
        return 'Last 30 Days';
      default:
        return 'All Time';
    }
  }

  double _calculateTotalForFiltered() {
    final filtered = _getFilteredRecords();
    return filtered.fold(0.0, (sum, record) => sum + record.price);
  }

  PreferredSizeWidget _buildAppBar() {
    if (isSearching) {
      return AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          onPressed: () {
            setState(() {
              isSearching = false;
              _searchQuery = '';
              _searchController.clear();
            });
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search sales records...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.grey),
          ),
          style: GoogleFonts.poppins(color: Colors.black),
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
        ),
        actions: [
          if (_searchQuery.isNotEmpty)
            IconButton(
              onPressed: () {
                setState(() {
                  _searchQuery = '';
                  _searchController.clear();
                });
              },
              icon: const Icon(Icons.clear),
            ),
        ],
      );
    }

    return AppBar(
      centerTitle: true,
      leading: IconButton(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(CupertinoIcons.back),
      ),
      title: Text(
        'Sales Reports',
        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: Colors.grey[300]),
      ),
      actions: [
        IconButton(
          onPressed: () {
            setState(() {
              isSearching = true;
            });
          },
          icon: const Icon(Icons.search),
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            setState(() {
              _filterStatus = value;
            });
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'all', child: Text('All Time')),
            const PopupMenuItem(value: 'today', child: Text('Today')),
            const PopupMenuItem(value: 'week', child: Text('Last 7 Days')),
            const PopupMenuItem(value: 'month', child: Text('Last 30 Days')),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard() {
    final filteredTotal = _calculateTotalForFiltered();
    final filteredRecords = _getFilteredRecords();

    return Container(
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Icon(
                        Icons.wifi_tethering,
                        color: discordBackground,
                        size: 24,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Active Hotspots',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(dailyTotal['active'] ?? 0).toInt()}',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: discordBackground,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${((dailyTotal['active'] ?? 0) * 1000).toStringAsFixed(2)} UGX',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 50, color: Colors.grey[300]),
                Expanded(
                  child: _buildSummaryItem(
                    '${_getFilterLabel(_filterStatus)} Total',
                    '${filteredTotal.toStringAsFixed(2)} UGX',
                    Icons.analytics,
                    discordAccent,
                  ),
                ),
              ],
            ),
            if (_filterStatus != 'all' || _searchQuery.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  if (_filterStatus != 'all')
                    Chip(
                      label: Text(_getFilterLabel(_filterStatus)),
                      onDeleted: () {
                        setState(() {
                          _filterStatus = 'all';
                        });
                      },
                      deleteIconColor: Colors.grey,
                    ),
                  const Spacer(),
                  Text(
                    '${filteredRecords.length} records',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _exportToCSV,

                    // icon: const Icon(Icons.download, size: 15),
                    label: const Text('Export CSV'),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      backgroundColor: discordAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showDeleteDialog(),
                    icon: const Icon(CupertinoIcons.delete, size: 18),
                    label: const Text('Clear '),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          title,
          style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: color,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildSaleRecord(SaleRecord record) {
    return Container(
      decoration: BoxDecoration(
        color: discordBackground.withOpacity(0.01),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: discordBorder.withOpacity(0.1)),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: discordBackground.withOpacity(0.1),
          child: Icon(Icons.person, color: discordBackground, size: 20),
        ),
        title: Text(
          record.username,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w400, fontSize: 12),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.wifi, size: 14, color: discordBackground),
                const SizedBox(width: 4),
                Text(
                  record.profile,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.comment, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    record.comment,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.grey[600],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  '${record.date} ${record.time}',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${record.price.toStringAsFixed(2)}',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: discordBackground,
                fontSize: 14,
              ),
            ),
            Text(
              'UGX',
              style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Consumer<RouterProvider>(
        builder: (context, provider, child) {
          if (!provider.isConnected) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Not connected to router',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          if (isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final filteredRecords = _getFilteredRecords();

          if (salesRecords.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No Sales Records',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Sales data will appear here once transactions are made',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          if (filteredRecords.isEmpty &&
              (_searchQuery.isNotEmpty || _filterStatus != 'all')) {
            return Column(
              children: [
                _buildSummaryCard(),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Records Found',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'Try adjusting your search terms'
                              : 'No records match the current filter',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: _fetchReports,
            child: Column(
              children: [
                _buildSummaryCard(),
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredRecords.length,
                    itemBuilder: (context, index) {
                      return _buildSaleRecord(filteredRecords[index]);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
