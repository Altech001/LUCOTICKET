import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/labelinput.dart';
import 'package:lucoticket/components/lucobutton.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';
import 'dart:math';

class Bulkyvouchers extends StatefulWidget {
  const Bulkyvouchers({super.key});

  @override
  State<Bulkyvouchers> createState() => _BulkyvouchersState();
}

class _BulkyvouchersState extends State<Bulkyvouchers> {
  bool isLoading = false;
  List<String> userProfiles = [];
  String? selectedUserProfile;
  final TextEditingController voucherCodeController = TextEditingController();
  final TextEditingController uptimeLimitController = TextEditingController();
  final TextEditingController bytesLimitController = TextEditingController();
  final TextEditingController commentController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  // New variables for bulk generation
  bool isBulkGeneration = false;
  final TextEditingController quantityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUserProfiles();
  }

  @override
  void dispose() {
    voucherCodeController.dispose();
    uptimeLimitController.dispose();
    bytesLimitController.dispose();
    commentController.dispose();
    quantityController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserProfiles() async {
    setState(() {
      isLoading = true;
    });

    try {
      final routerProvider = Provider.of<RouterProvider>(
        context,
        listen: false,
      );
      if (!routerProvider.isConnected) {
        _showError('Not connected to router');
        return;
      }

      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/profile/print',
      );
      if (response != null && response.isNotEmpty) {
        List<String> profiles = [];
        for (var sentence in response) {
          if (sentence.isNotEmpty && sentence[0] == '!re') {
            String? profileName;
            for (var item in sentence) {
              if (item.startsWith('=name=')) {
                profileName = item.substring(6);
                break;
              }
            }
            if (profileName != null && profileName.isNotEmpty) {
              profiles.add(profileName);
            }
          }
        }
        setState(() {
          userProfiles = profiles;
          if (profiles.isNotEmpty && selectedUserProfile == null) {
            selectedUserProfile = profiles.first;
          }
        });
      } else {
        _showError('No user profiles found or failed to fetch');
      }
    } catch (e) {
      _showError('Error fetching user profiles: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  String _generateVoucherCode({int length = 6}) {
    const chars = 'LucoABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  Future<void> _createVoucher() async {
    String voucherCode = voucherCodeController.text.trim();
    if (voucherCode.isEmpty) {
      voucherCode = _generateVoucherCode();
      voucherCodeController.text = voucherCode;
    }

    if (selectedUserProfile == null) {
      _showError('Please select a user profile');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final routerProvider = Provider.of<RouterProvider>(
        context,
        listen: false,
      );
      if (!routerProvider.isConnected) {
        _showError('Not connected to router');
        return;
      }

      Map<String, String> arguments = {
        'name': voucherCode,
        'password': voucherCode,
        'profile': selectedUserProfile!,
      };

      if (uptimeLimitController.text.trim().isNotEmpty) {
        String uptime = uptimeLimitController.text.trim();
        if (RegExp(r'^\d+$').hasMatch(uptime)) {
          arguments['limit-uptime'] = '${uptime}s';
        } else {
          arguments['limit-uptime'] = uptime;
        }
      }

      if (bytesLimitController.text.trim().isNotEmpty) {
        arguments['limit-bytes-total'] = bytesLimitController.text.trim();
      }

      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/add',
        arguments,
      );
      if (response != null && response.isNotEmpty) {
        bool success = false;
        String? errorMessage;
        for (var sentence in response) {
          if (sentence.isNotEmpty) {
            if (sentence[0] == '!done') {
              success = true;
              break;
            } else if (sentence[0] == '!trap') {
              for (var item in sentence) {
                if (item.startsWith('=message=')) {
                  errorMessage = item.substring(9);
                  break;
                }
              }
            }
          }
        }
        if (success) {
          _showSuccess('Voucher "$voucherCode" created successfully!');
          _clearForm();
        } else {
          _showError(
            'Failed to create voucher: ${errorMessage ?? 'Unknown error'}',
          );
        }
      } else {
        _showError('No response from router');
      }
    } catch (e) {
      _showError('Error creating voucher: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  // New method for bulk voucher creation
  Future<void> _createBulkVouchers() async {
    int quantity;
    try {
      quantity = int.parse(quantityController.text.trim());
      if (quantity <= 0 || quantity > 1000) {
        _showError('Please enter a valid quantity (1-1000)');
        return;
      }
    } catch (e) {
      _showError('Please enter a valid number');
      return;
    }

    if (selectedUserProfile == null) {
      _showError('Please select a user profile');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final routerProvider = Provider.of<RouterProvider>(
        context,
        listen: false,
      );
      if (!routerProvider.isConnected) {
        _showError('Not connected to router');
        return;
      }

      List<String> createdVouchers = [];
      List<String> failedVouchers = [];

      for (int i = 0; i < quantity; i++) {
        String voucherCode = _generateVoucherCode();

        Map<String, String> arguments = {
          'name': voucherCode,
          'password': voucherCode,
          'profile': selectedUserProfile!,
        };

        // Add comment if provided
        if (commentController.text.trim().isNotEmpty) {
          arguments['comment'] = commentController.text.trim();
        }

        // Add comment if provided
        if (commentController.text.trim().isNotEmpty) {
          arguments['comment'] = commentController.text.trim();
        }

        if (uptimeLimitController.text.trim().isNotEmpty) {
          String uptime = uptimeLimitController.text.trim();
          if (RegExp(r'^\d+$').hasMatch(uptime)) {
            arguments['limit-uptime'] = '${uptime}s';
          } else {
            arguments['limit-uptime'] = uptime;
          }
        }

        if (bytesLimitController.text.trim().isNotEmpty) {
          arguments['limit-bytes-total'] = bytesLimitController.text.trim();
        }

        final response = await routerProvider.sendCommand(
          '/ip/hotspot/user/add',
          arguments,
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
            createdVouchers.add(voucherCode);
          } else {
            failedVouchers.add(voucherCode);
          }
        } else {
          failedVouchers.add(voucherCode);
        }
      }

      if (createdVouchers.isNotEmpty) {
        _showSuccess('Successfully created ${createdVouchers.length} vouchers');
        if (failedVouchers.isNotEmpty) {
          _showError('Failed to create ${failedVouchers.length} vouchers');
        }
        _clearForm();
      } else {
        _showError('Failed to create any vouchers');
      }
    } catch (e) {
      _showError('Error creating bulk vouchers: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _clearForm() {
    voucherCodeController.clear();
    uptimeLimitController.clear();
    bytesLimitController.clear();
    commentController.clear();
    quantityController.clear();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(CupertinoIcons.back),
        ),
        title: Text(
          'Generate Voucher',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w400),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(height: 1, color: Colors.grey[300]),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Connection Status
            Consumer<RouterProvider>(
              builder: (context, routerProvider, child) {
                if (!routerProvider.isConnected) {
                  return Container(
                    margin: EdgeInsets.only(bottom: 16),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning, color: Colors.red.shade700),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Not connected to router. Please connect first.',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.red.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return SizedBox.shrink();
              },
            ),

            // Bulk Generation Toggle
            Container(
              margin: EdgeInsets.only(bottom: 16),
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bulk Generation',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: discordBackground,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        isBulkGeneration
                            ? 'Generate multiple random vouchers'
                            : 'Generate single voucher',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    value: isBulkGeneration,
                    onChanged: (value) {
                      setState(() {
                        isBulkGeneration = value;
                        if (value) {
                          // Clear single voucher code when switching to bulk
                          voucherCodeController.clear();
                        }
                      });
                    },
                    activeColor: discordAccent,
                  ),
                ],
              ),
            ),

            // Quantity Input (only show for bulk generation)
            if (isBulkGeneration) ...[
              Text(
                'Number of Vouchers *',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  // color: discordBackground,
                ),
              ),
              SizedBox(height: 8),
              Labelnput(
                hintText: 'Enter quantity (e.g., 10, 50, 100)',
                controller: quantityController,
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 16),
            ],

            // Voucher Code (only show for single generation)
            if (!isBulkGeneration) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Voucher Code',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      // color: discordBackground,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      voucherCodeController.text = _generateVoucherCode();
                    },
                    child: Text(
                      'Generate',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Labelnput(
                hintText: 'Leave empty to auto-generate',
                controller: voucherCodeController,
              ),
              SizedBox(height: 16),
            ],

            // User Profile
            Text(
              'User Profile *',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                // color: discordBackground,
              ),
            ),
            SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.all(4.0),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: discordBorder.withOpacity(.5)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedUserProfile,
                    hint: Text(
                      userProfiles.isEmpty
                          ? 'No profiles available'
                          : 'Select profile',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        // color: Colors.grey.shade600,
                      ),
                    ),
                    isExpanded: true,
                    icon: Icon(Icons.arrow_drop_down, color: discordAccent),
                    items: userProfiles.map((profile) {
                      return DropdownMenuItem<String>(
                        value: profile,
                        child: Text(
                          profile,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: userProfiles.isEmpty || isLoading
                        ? null
                        : (String? value) {
                            setState(() {
                              selectedUserProfile = value;
                            });
                          },
                  ),
                ),
              ),
            ),
            if (isLoading)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CupertinoActivityIndicator(
                        radius: 2,
                        color: discordAccent,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Loading profiles...',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(height: 16),

            // Uptime Limit
            Text(
              'Uptime Limit (optional)',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                // color: discordBackground,
              ),
            ),
            SizedBox(height: 8),
            Labelnput(
              hintText: 'e.g., 1h, 3600s, 60m',
              controller: uptimeLimitController,
            ),
            SizedBox(height: 16),

            // Data Limit
            Text(
              'Data Limit (optional)',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                // color: discordBackground,
              ),
            ),
            SizedBox(height: 8),
            Labelnput(
              hintText: 'e.g., 10737418240 (10GB)',
              controller: bytesLimitController,
            ),
            SizedBox(height: 24),
            // Data Limit
            Text(
              'Comment (optional)',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                // color: discordBackground,
              ),
            ),
            SizedBox(height: 8),
            Labelnput(
              hintText: 'e.g., luco-day-today',
              controller: commentController,
            ),
            SizedBox(height: 24),

            // Generate Button
            Consumer<RouterProvider>(
              builder: (context, routerProvider, child) {
                return Lucobtn(
                  lucobtnColor: routerProvider.isConnected && !isLoading
                      ? discordAccent
                      : Colors.grey.shade400,
                  lucobtnText: isLoading
                      ? (isBulkGeneration
                            ? 'Creating Vouchers...'
                            : 'Creating...')
                      : (isBulkGeneration
                            ? 'Create Vouchers'
                            : 'Create Voucher'),
                  onTap: routerProvider.isConnected && !isLoading
                      ? (isBulkGeneration
                            ? _createBulkVouchers
                            : _createVoucher)
                      : null,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
