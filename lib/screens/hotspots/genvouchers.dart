// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/labelinput.dart';
import 'package:lucoticket/components/lucobutton.dart';
import 'package:lucoticket/components/lucodrop.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';
import 'dart:math';

class GenerateUser extends StatefulWidget {
  const GenerateUser({super.key});

  @override
  State<GenerateUser> createState() => _GenerateUserState();
}

class _GenerateUserState extends State<GenerateUser> {
  bool isLoading = false;
  List<String> userProfiles = [];
  String? selectedUserProfile;
  final TextEditingController qtyController = TextEditingController();
  final TextEditingController serverController = TextEditingController();
  final TextEditingController nameLengthController = TextEditingController();
  final TextEditingController prefixController = TextEditingController();
  final TextEditingController uptimeLimitController = TextEditingController();
  final TextEditingController dataLimitController = TextEditingController();
  final TextEditingController commentController = TextEditingController();

  String userMode = 'Username & Password';
  String characterSet = 'Random abcd';

  @override
  void initState() {
    super.initState();
    qtyController.text = '1';
    nameLengthController.text = '4';
    serverController.text = 'hotspot1';
    _fetchUserProfiles();
  }

  @override
  void dispose() {
    qtyController.dispose();
    serverController.dispose();
    nameLengthController.dispose();
    prefixController.dispose();
    uptimeLimitController.dispose();
    dataLimitController.dispose();
    commentController.dispose();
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

  String _generateCode({
    int length = 8,
    String prefix = '',
    String chars = 'abcdefghijklmnopqrstuvwxyz0123456789',
  }) {
    final random = Random();
    return prefix +
        String.fromCharCodes(
          Iterable.generate(
            length,
            (_) => chars.codeUnitAt(random.nextInt(chars.length)),
          ),
        );
  }

  Future<void> _createUser() async {
    int quantity;
    try {
      quantity = int.parse(qtyController.text.trim());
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

      List<String> createdUsers = [];
      List<String> failedUsers = [];

      for (int i = 0; i < quantity; i++) {
        int nameLength = int.tryParse(nameLengthController.text.trim()) ?? 4;
        String username = _generateCode(
          length: nameLength,
          prefix: prefixController.text.trim(),
          chars: characterSet == 'Random abcd'
              ? 'abcd'
              : characterSet == 'Random abcd'
              ? 'abcd'
              : 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789',
        );
        String password = userMode == 'Username & Password'
            ? username
            : _generateCode(
                length: nameLength,
                prefix: prefixController.text.trim(),
                chars: characterSet == 'Random abcd'
                    ? 'abcd'
                    : characterSet == 'Random abcd'
                    ? 'abcd'
                    : 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789',
              );

        Map<String, String> arguments = {
          'name': username,
          'password': password,
          'profile': selectedUserProfile!,
          'server': serverController.text.trim().isNotEmpty
              ? serverController.text.trim()
              : 'all',
        };

        if (uptimeLimitController.text.trim().isNotEmpty) {
          String uptime = uptimeLimitController.text.trim();
          if (RegExp(r'^\d+$').hasMatch(uptime)) {
            arguments['limit-uptime'] = '${uptime}s';
          } else {
            arguments['limit-uptime'] = uptime;
          }
        }

        if (dataLimitController.text.trim().isNotEmpty) {
          arguments['limit-bytes-total'] = dataLimitController.text.trim();
        }

        if (commentController.text.trim().isNotEmpty) {
          arguments['comment'] = commentController.text.trim();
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
            createdUsers.add(username);
          } else {
            failedUsers.add(username);
          }
        } else {
          failedUsers.add(username);
        }
      }

      if (createdUsers.isNotEmpty) {
        _showSuccess('Successfully created ${createdUsers.length} users');
        if (failedUsers.isNotEmpty) {
          _showError('Failed to create ${failedUsers.length} users');
        }
      } else {
        _showError('Failed to create any users');
      }
    } catch (e) {
      _showError('Error creating users: $e');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(CupertinoIcons.back),
        ),
        title: Text(
          'Generate User',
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
            Row(
              children: [
                Expanded(
                  child: Labelnput(
                    hintText: 'Qty',
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Labelnput(
                    hintText: 'Server',
                    controller: serverController,
                    // initialValue: 'all',
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            LucoDrop(
              hintText: 'User Mode',
              controller: TextEditingController(text: userMode),
              // isDropdown: true,
              items: ['Username & Password', 'Username = Password'],
              onChanged: (value) => setState(() => userMode = value!),
            ),
            SizedBox(height: 16),
            Labelnput(
              hintText: 'Name Length',
              controller: nameLengthController,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 16),
            Labelnput(hintText: 'Prefix', controller: prefixController),
            SizedBox(height: 16),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'User Profile *',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w100,
                    ),
                  ),
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: discordBorder, width: 1),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedUserProfile,
                        hint: Text(
                          userProfiles.isEmpty
                              ? 'No profiles available'
                              : 'Select profile',
                          style: GoogleFonts.poppins(fontSize: 14),
                        ),
                        isExpanded: true,
                        icon: Icon(Icons.arrow_drop_down, color: discordAccent),
                        items: userProfiles
                            .map(
                              (profile) => DropdownMenuItem<String>(
                                value: profile,
                                child: Text(
                                  profile,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w100,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: userProfiles.isEmpty || isLoading
                            ? null
                            : (String? value) =>
                                  setState(() => selectedUserProfile = value),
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
                ],
              ),
            ),
            SizedBox(height: 16),
            Labelnput(
              hintText: 'Uptime Limit (optional)',
              controller: uptimeLimitController,
            ),
            SizedBox(height: 16),
            Labelnput(
              hintText: 'Data Limit (optional)',
              controller: dataLimitController,
            ),
            SizedBox(height: 16),
            Labelnput(
              hintText: 'Comment (optional)',
              controller: commentController,
            ),
            SizedBox(height: 24),
            Consumer<RouterProvider>(
              builder: (context, routerProvider, child) {
                return Lucobtn(
                  lucobtnColor: routerProvider.isConnected && !isLoading
                      ? discordAccent
                      : Colors.grey.shade400,
                  lucobtnText: isLoading ? 'Creating...' : 'Generate',
                  onTap: routerProvider.isConnected && !isLoading
                      ? _createUser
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
