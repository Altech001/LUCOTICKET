import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/screens/hotspots/bulkyvoucher.dart';
import 'package:lucoticket/screens/hotspots/genvouchers.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';

class VouchersTableScreen extends StatefulWidget {
  const VouchersTableScreen({super.key});

  @override
  State<VouchersTableScreen> createState() => _VouchersTableScreenState();
}

class _VouchersTableScreenState extends State<VouchersTableScreen> {
  List<Map<String, String>> vouchers = [];
  List<Map<String, String>> filteredVouchers = [];
  bool isLoading = false;
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchVouchers();
  }

  Future<void> _fetchVouchers() async {
    setState(() {
      isLoading = true;
    });

    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) {
      setState(() {
        vouchers = [];
        filteredVouchers = [];
        isLoading = false;
      });
      return;
    }

    try {
      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/print',
      );

      if (response != null && response.isNotEmpty) {
        List<Map<String, String>> fetchedVouchers = [];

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

            // Only include vouchers (where name == password)
            if ((name?.isNotEmpty ?? false) &&
                (id?.isNotEmpty ?? false) &&
                name == password) {
              String status = (disabled == 'true') ? 'Used' : 'Available';

              fetchedVouchers.add({
                'id': id ?? 'N/A',
                'code': name ?? 'Unknown',
                'profile': profile ?? 'default',
                'status': status,
                'uptime_limit': limitUptime ?? 'Unlimited',
                'data_limit': limitBytesTotal ?? 'Unlimited',
              });
            }
          }
        }

        setState(() {
          vouchers = fetchedVouchers;
          filteredVouchers = fetchedVouchers;
        });
      }
    } catch (e) {
      _showError('Error fetching vouchers: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _filterVouchers(String query) {
    setState(() {
      searchQuery = query;
      if (query.isEmpty) {
        filteredVouchers = vouchers;
      } else {
        filteredVouchers = vouchers
            .where(
              (voucher) =>
                  voucher['code']!.toLowerCase().contains(
                    query.toLowerCase(),
                  ) ||
                  voucher['profile']!.toLowerCase().contains(
                    query.toLowerCase(),
                  ),
            )
            .toList();
      }
    });
  }

  Future<void> _deleteVoucher(String id, String code) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Voucher'),
        content: Text('Are you sure you want to delete voucher "$code"?'),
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
        _showSuccess('Voucher "$code" deleted successfully');
        _fetchVouchers();
      } catch (e) {
        _showError('Error deleting voucher: $e');
      }
    }
  }

  Future<void> _shareVoucher(Map<String, String> voucher) async {
    String shareText =
        '''
Voucher Code: ${voucher['code']}
Profile: ${voucher['profile']}
Status: ${voucher['status']}
Time Limit: ${voucher['uptime_limit']}
Data Limit: ${_formatBytes(voucher['data_limit']!)}
''';
    await Share.share(shareText, subject: 'Voucher Code - ${voucher['code']}');
  }

  Future<void> _downloadSingleVoucher(Map<String, String> voucher) async {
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
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: _getPdfPlanColor(voucher['profile']!),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'Luco Voucher',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          voucher['status']!,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 20),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: voucher['code']!,
                    width: 120,
                    height: 120,
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    'Voucher Code',
                    style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                  ),
                  pw.Text(
                    voucher['code']!,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 15),
                  pw.Text(
                    'Profile: ${voucher['profile']}',
                    style: pw.TextStyle(fontSize: 14),
                  ),
                  if (voucher['uptime_limit'] != 'Unlimited')
                    pw.Text(
                      'Time Limit: ${voucher['uptime_limit']}',
                      style: pw.TextStyle(fontSize: 12),
                    ),
                  if (voucher['data_limit'] != 'Unlimited')
                    pw.Text(
                      'Data Limit: ${_formatBytes(voucher['data_limit']!)}',
                      style: pw.TextStyle(fontSize: 12),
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
      name: 'voucher_${voucher['code']}.pdf',
    );
  }

  Future<void> _downloadAllVouchers() async {
    if (filteredVouchers.isEmpty) {
      _showError('No vouchers to download');
      return;
    }

    final pdf = pw.Document();

    // Split vouchers into chunks of 6 per page (2x3 grid)
    for (int i = 0; i < filteredVouchers.length; i += 6) {
      final chunk = filteredVouchers.skip(i).take(6).toList();

      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'Luco Vouchers Collection',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Wrap(
                  spacing: 15,
                  runSpacing: 15,
                  children: chunk.map((voucher) {
                    return pw.Container(
                      width: 160,
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(width: 1),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Column(
                        mainAxisSize: pw.MainAxisSize.min,
                        children: [
                          pw.Container(
                            width: double.infinity,
                            padding: const pw.EdgeInsets.all(6),
                            decoration: pw.BoxDecoration(
                              color: _getPdfPlanColor(voucher['profile']!),
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Column(
                              children: [
                                pw.Text(
                                  'Luco Voucher',
                                  style: pw.TextStyle(
                                    color: PdfColors.white,
                                    fontSize: 10,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.Text(
                                  voucher['status']!,
                                  style: pw.TextStyle(
                                    color: PdfColors.black,
                                    fontSize: 8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          pw.BarcodeWidget(
                            barcode: pw.Barcode.qrCode(),
                            data: voucher['code']!,
                            width: 60,
                            height: 60,
                          ),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            voucher['code']!,
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                            textAlign: pw.TextAlign.center,
                          ),
                          pw.Text(
                            voucher['profile']!,
                            style: pw.TextStyle(fontSize: 8),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            );
          },
        ),
      );
    }

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'all_vouchers_collection.pdf',
    );

    _showSuccess('${filteredVouchers.length} vouchers downloaded successfully');
  }

  void _showVoucherDetails(Map<String, String> voucher) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Voucher Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 120,
              height: 120,
              child: QrImageView(
                data: voucher['code']!,
                version: QrVersions.auto,
                size: 120,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Code: ${voucher['code']}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Profile: ${voucher['profile']}'),
            Text('Status: ${voucher['status']}'),
            Text('Time Limit: ${voucher['uptime_limit']}'),
            Text('Data Limit: ${_formatBytes(voucher['data_limit']!)}'),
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

  PdfColor _getPdfPlanColor(String plan) {
    switch (plan.toLowerCase()) {
      case 'premium':
        return PdfColors.purple;
      case 'basic':
        return PdfColors.blue;
      case 'standard':
        return PdfColors.green;
      default:
        return PdfColors.grey;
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
              'Vouchers',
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
                '${filteredVouchers.length}',
                style: GoogleFonts.titilliumWeb(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : _fetchVouchers,
            icon: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(CupertinoIcons.refresh),
          ),
          IconButton(
            onPressed: filteredVouchers.isNotEmpty
                ? _downloadAllVouchers
                : null,
            icon: Icon(CupertinoIcons.cloud_download),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(60),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterVouchers,
              decoration: InputDecoration(
                hintText: 'Search vouchers...',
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

          if (filteredVouchers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.ticket, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    searchQuery.isNotEmpty
                        ? 'No vouchers found for "$searchQuery"'
                        : 'No vouchers found',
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
            onRefresh: _fetchVouchers,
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
                    DataColumn(label: Text('QR Code')),
                    DataColumn(label: Text('Voucher Code')),
                    DataColumn(label: Text('Profile')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Time Limit')),
                    DataColumn(label: Text('Data Limit')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filteredVouchers.map((voucher) {
                    return DataRow(
                      cells: [
                        DataCell(
                          GestureDetector(
                            onTap: () => _showVoucherDetails(voucher),
                            child: Container(
                              width: 40,
                              height: 40,
                              child: QrImageView(
                                data: voucher['code']!,
                                version: QrVersions.auto,
                                size: 40,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: voucher['code']!),
                              );
                              _showSuccess('Voucher code copied to clipboard');
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  voucher['code']!,
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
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
                        DataCell(Text(voucher['profile']!)),
                        DataCell(
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: voucher['status'] == 'Available'
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              voucher['status']!,
                              style: TextStyle(
                                color: voucher['status'] == 'Available'
                                    ? Colors.green
                                    : Colors.orange,
                                fontWeight: FontWeight.w500,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text(voucher['uptime_limit']!)),
                        DataCell(Text(_formatBytes(voucher['data_limit']!))),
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
                                onPressed: () => _shareVoucher(voucher),
                                tooltip: 'Share',
                              ),
                              IconButton(
                                icon: Icon(
                                  CupertinoIcons.cloud_download,
                                  size: 16,
                                  color: Colors.green,
                                ),
                                onPressed: () =>
                                    _downloadSingleVoucher(voucher),
                                tooltip: 'Download',
                              ),
                              IconButton(
                                icon: Icon(
                                  CupertinoIcons.trash,
                                  size: 16,
                                  color: Colors.red,
                                ),
                                onPressed: () => _deleteVoucher(
                                  voucher['id']!,
                                  voucher['code']!,
                                ),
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
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: FloatingActionButton.small(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => Bulkyvouchers()),
                );
              },
              backgroundColor: discordBorder,
              child: Icon(CupertinoIcons.ticket, color: discordText),
            ),
          ),
          FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => GenerateUser()),
              );
            },
            backgroundColor: discordBorder,
            child: Icon(CupertinoIcons.tickets, color: discordText),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
