// ignore_for_file: unnecessary_brace_in_string_interps, deprecated_member_use

import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

class Tickets extends StatefulWidget {
  const Tickets({super.key});

  @override
  State<Tickets> createState() => _TicketsState();
}

class _TicketsState extends State<Tickets> {
  List<Map<String, String>> tickets = [];
  bool isLoading = false;
  String filterType = 'all';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchHotspotUsers();
  }

  Future<void> _fetchHotspotUsers() async {
    setState(() {
      isLoading = true;
    });

    final routerProvider = Provider.of<RouterProvider>(context, listen: false);
    if (!routerProvider.isConnected) {
      setState(() {
        tickets = [];
        isLoading = false;
      });
      _showError('Not connected to router');
      return;
    }

    try {
      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/print',
      );

      if (response != null && response.isNotEmpty) {
        List<Map<String, String>> fetchedTickets = [];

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

            if ((name?.isNotEmpty ?? false) && (id?.isNotEmpty ?? false)) {
              bool isVoucher = name == password;
              String status = (disabled == 'true') ? 'Disabled' : 'Active';

              fetchedTickets.add({
                'id': id ?? 'N/A',
                'name': name ?? 'Unknown',
                'password': password ?? 'N/A',
                'profile': profile ?? 'default',
                'type': isVoucher ? 'Voucher' : 'User',
                'status': status,
                'uptime_limit': limitUptime ?? 'Unlimited',
                'data_limit': limitBytesTotal ?? 'Unlimited',
              });
            }
          }
        }

        setState(() {
          tickets = fetchedTickets;
        });
      }
    } catch (e) {
      setState(() {
        tickets = [];
      });
      _showError('Error fetching hotspot users: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _deleteUser(String id, String name) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(
          'Confirm Delete',
          style: GoogleFonts.titilliumWeb(
            color: discordBackground,
            fontSize: 20,
          ),
        ),
        content: Text(
          'Are you sure you want to delete "$name"?',
          style: GoogleFonts.titilliumWeb(
            color: discordBackground,
            fontSize: 18,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: GoogleFonts.titilliumWeb(
                  color: discordBackground,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Delete',
                style: GoogleFonts.titilliumWeb(
                  color: discordDestructive,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final routerProvider = Provider.of<RouterProvider>(
        context,
        listen: false,
      );
      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/remove',
        {'numbers': id},
      );

      if (response != null && response.isNotEmpty) {
        bool success = false;
        for (var sentence in response) {
          if (sentence.isNotEmpty && sentence[0] == '!done') {
            success = true;
            break;
          }
        }

        if (success) {
          _showSuccess('User "$name" deleted successfully');
          _fetchHotspotUsers();
        } else {
          _showError('Failed to delete user');
        }
      }
    } catch (e) {
      _showError('Error deleting user: $e');
    }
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

  Future<void> _printSingleTicket(Map<String, String> ticket) async {
    final pdf = pw.Document();
    bool isVoucher = ticket['type'] == 'Voucher';

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Container(
              width: 300,
              padding: const pw.EdgeInsets.all(20),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 2),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(4),
                    decoration: pw.BoxDecoration(
                      color: _getPdfPlanColor(ticket['profile']!),
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'Luco ${isVoucher ? 'Voucher' : 'User'}',
                          style: pw.TextStyle(
                            color: PdfColor.fromHex('#FFFFFF'),
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'ID: ${ticket['id']}',
                          style: pw.TextStyle(
                            color: PdfColor.fromHex('#B0BEC5'),
                            fontSize: 12,
                          ),
                        ),
                        pw.Text(
                          'Status: ${ticket['status']}',
                          style: pw.TextStyle(
                            color: PdfColor.fromHex('#B0BEC5'),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 20),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: isVoucher
                        ? ticket['name']!
                        : '${ticket['name']}:${ticket['password']}',
                    width: 120,
                    height: 120,
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    '${isVoucher ? 'Voucher Code' : 'Username'}: ${ticket['name']}',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (!isVoucher) ...[
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Password: ${ticket['password']}',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Plan: ${ticket['profile']}',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                  if (ticket['uptime_limit'] != 'Unlimited') ...[
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Time Limit: ${ticket['uptime_limit']}',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  ],
                  if (ticket['data_limit'] != 'Unlimited') ...[
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Data Limit: ${_formatBytes(ticket['data_limit']!)}',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: '${isVoucher ? 'voucher' : 'user'}_${ticket['name']}.pdf',
    );
    _showSuccess(
      '${isVoucher ? 'Voucher' : 'User'} "${ticket['name']}" printed successfully!',
    );
  }

  Future<void> _printAllTickets() async {
    final pdf = pw.Document();
    final ticketsToPrint = tickets
        .where(
          (ticket) =>
              filterType == 'all' || ticket['type'] == filterType.capitalize(),
        )
        .toList();

    if (ticketsToPrint.isEmpty) {
      _showError('No tickets to print');
      return;
    }

    for (int i = 0; i < ticketsToPrint.length; i += 4) {
      final chunk = ticketsToPrint.skip(i).take(4).toList();

      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'Luco Hotspot ${filterType.toUpperCase()}',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: chunk.map((ticket) {
                    bool isVoucher = ticket['type'] == 'Voucher';
                    return pw.Container(
                      width: 180,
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
                            padding: const pw.EdgeInsets.all(8),
                            decoration: pw.BoxDecoration(
                              color: _getPdfPlanColor(ticket['profile']!),
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Column(
                              children: [
                                pw.Text(
                                  'Luco ${isVoucher ? 'Voucher' : 'User'}',
                                  style: pw.TextStyle(
                                    color: PdfColor.fromHex('#FFFFFF'),
                                    fontSize: 10,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.Text(
                                  ticket['status']!,
                                  style: pw.TextStyle(
                                    color: PdfColor.fromHex('#B0BEC5'),
                                    fontSize: 8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          pw.BarcodeWidget(
                            barcode: pw.Barcode.qrCode(),
                            data: isVoucher
                                ? ticket['name']!
                                : '${ticket['name']}:${ticket['password']}',
                            width: 60,
                            height: 60,
                          ),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            ticket['name']!,
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                            textAlign: pw.TextAlign.center,
                          ),
                          if (!isVoucher)
                            pw.Text(
                              'Pass: ${ticket['password']}',
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                          pw.Text(
                            ticket['profile']!,
                            style: const pw.TextStyle(fontSize: 8),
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
      name: 'luco_${filterType}_tickets.pdf',
    );
    _showSuccess(
      '${ticketsToPrint.length} ${filterType} printed successfully!',
    );
  }

  PdfColor _getPdfPlanColor(String plan) {
    switch (plan.toLowerCase()) {
      case 'premium':
        return PdfColor.fromHex('#AB47BC');
      case 'basic':
        return PdfColor.fromHex('#2196F3');
      case '':
        return PdfColor.fromHex('#4CAF50');
      default:
        return PdfColor.fromHex('#9E9E9E');
    }
  }

  Color _getPlanColor(String plan, bool isActive) {
    final colors = [
      discordAccent,
      discordBorder,
      // discordDestructive,
      discordWarning,
      discordInfo,
      discordBackground,
      discordMuted,
      discordSuccess,
    ];
    final random = Random(plan.hashCode);
    final baseColor = colors[random.nextInt(colors.length)];
    return isActive ? baseColor : baseColor.withOpacity(0.5);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surface,
          centerTitle: true,
          title: Text(
            'Users & Vouchers',
            style: GoogleFonts.titilliumWeb(
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(40),
            child: Column(
              children: [
                TabBar(
                  labelStyle: GoogleFonts.titilliumWeb(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                  onTap: (index) {
                    setState(() {
                      filterType = ['all', 'vouchers', 'users'][index];
                    });
                  },
                  tabs: [
                    Tab(text: 'All'),
                    Tab(text: 'Vouchers'),
                    Tab(text: 'Users'),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            IconButton(
              onPressed: isLoading ? null : _fetchHotspotUsers,
              icon: isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CupertinoActivityIndicator(radius: 10),
                    )
                  : Icon(CupertinoIcons.refresh),
              tooltip: 'Refresh',
            ),
            IconButton(
              onPressed:
                  tickets
                      .where(
                        (ticket) =>
                            filterType == 'all' ||
                            ticket['type'] == filterType.capitalize(),
                      )
                      .isNotEmpty
                  ? _printAllTickets
                  : null,
              icon: Icon(CupertinoIcons.printer),
              tooltip: 'Print All',
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _buildTicketList(),
            _buildTicketList(type: 'Voucher'),
            _buildTicketList(type: 'User'),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketList({String type = 'all'}) {
    final filteredTickets = tickets
        .where((ticket) => type == 'all' || ticket['type'] == type)
        .where(
          (ticket) =>
              ticket['name']!.toLowerCase().contains(
                _searchController.text.toLowerCase(),
              ) ||
              ticket['profile']!.toLowerCase().contains(
                _searchController.text.toLowerCase(),
              ),
        )
        .toList();

    return Consumer<RouterProvider>(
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
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: CupertinoActivityIndicator(
                radius: 20,
                color: discordAccent,
              ),
            ),
          );
        }

        if (filteredTickets.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.ticket, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  _searchController.text.isNotEmpty
                      ? 'No matching ${type == 'all' ? 'users or vouchers' : type}'
                      : 'No ${type == 'all' ? 'users or vouchers' : type} found',
                  style: GoogleFonts.titilliumWeb(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 8),
                TextButton(
                  onPressed: _fetchHotspotUsers,
                  child: Text('Refresh'),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _fetchHotspotUsers,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth;
                int crossAxisCount = 1;
                if (width >= 900)
                  crossAxisCount = 4;
                else if (width >= 600)
                  crossAxisCount = 3;
                else
                  crossAxisCount = 2;
                return GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: filteredTickets.length,
                  itemBuilder: (context, index) =>
                      _buildTicket(filteredTickets[index]),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildTicket(Map<String, String> ticket) {
    bool isVoucher = ticket['type'] == 'Voucher';
    bool isActive = ticket['status'] == 'Active';

    return Container(
      decoration: BoxDecoration(
        // color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: discordBorder.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: BoxDecoration(
              color: _getPlanColor(ticket['profile']!, isActive),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Luco ${isVoucher ? 'Voucher' : 'User'}'.toUpperCase(),
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Center(
                        child: Text(
                          ticket['status']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  ticket['id']!,
                  style: const TextStyle(color: Colors.black, fontSize: 10),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  Flexible(
                    flex: 3,
                    child: QrImageView(
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                      data: isVoucher
                          ? ticket['name']!
                          : '${ticket['name']}:${ticket['password']}',
                      version: QrVersions.auto,
                      size: 60,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    flex: 3,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          ticket['name']!,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!isVoucher)
                          Text(
                            'Pass: ${ticket['password']}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        Text(
                          ticket['profile']!,
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[600],
                          ),
                        ),
                        if (ticket['uptime_limit'] != 'Unlimited')
                          Text(
                            'Time: ${ticket['uptime_limit']}',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.grey[600],
                            ),
                          ),
                        if (ticket['data_limit'] != 'Unlimited')
                          Text(
                            'Data: ${_formatBytes(ticket['data_limit']!)}',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.grey[600],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        onPressed: () =>
                            _deleteUser(ticket['id']!, ticket['name']!),
                        icon: Icon(
                          CupertinoIcons.trash,
                          size: 16,
                          color: Colors.red,
                        ),
                        tooltip: 'Delete',
                        padding: EdgeInsets.all(4),
                        constraints: BoxConstraints(
                          minWidth: 24,
                          minHeight: 24,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _printSingleTicket(ticket),
                        icon: Icon(Icons.print, size: 16, color: Colors.blue),
                        tooltip: 'Print',
                        padding: EdgeInsets.all(4),
                        constraints: BoxConstraints(
                          minWidth: 24,
                          minHeight: 24,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${this.substring(1).toLowerCase()}";
  }
}
