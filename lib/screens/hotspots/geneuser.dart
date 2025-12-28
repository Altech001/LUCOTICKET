import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/labelinput.dart';
import 'package:lucoticket/components/lucobutton.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';
import 'dart:math';

class CreateUser extends StatefulWidget {
  const CreateUser({super.key});

  @override
  State<CreateUser> createState() => _CreateUserState();
}

class _CreateUserState extends State<CreateUser> {
  bool isLoading = false;
  List<String> userProfiles = [];
  String? selectedUserProfile;
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController uptimeLimitController = TextEditingController();
  final TextEditingController dataLimitController = TextEditingController();
  bool autoPassword = false;

  @override
  void initState() {
    super.initState();
    _fetchUserProfiles();
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    uptimeLimitController.dispose();
    dataLimitController.dispose();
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

  String _generateCode({int length = 8}) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  Future<void> _createUser() async {
    if (selectedUserProfile == null) {
      _showError('Please select a user profile');
      return;
    }

    if (usernameController.text.trim().isEmpty) {
      _showError('Username is required');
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

      String username = usernameController.text.trim();
      String password = autoPassword
          ? _generateCode()
          : passwordController.text.trim();

      Map<String, String> arguments = {
        'name': username,
        'password': password,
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

      if (dataLimitController.text.trim().isNotEmpty) {
        arguments['limit-bytes-total'] = dataLimitController.text.trim();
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
          _showSuccess('Successfully created user "$username"');
        } else {
          _showError('Failed to create user "$username"');
        }
      } else {
        _showError('Failed to create user "$username"');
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

  Widget _buildUserProfileDropdown() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'User Profile *',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w100,
                ),
              ),
              if (isLoading) ...[
                SizedBox(width: 8),
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CupertinoActivityIndicator(
                    radius: 2,
                    color: discordAccent,
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border.all(color: discordBorder.withOpacity(0.5)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                focusColor: Colors.transparent,

                value: selectedUserProfile,
                hint: Text(
                  'Select user profile',
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                ),
                isExpanded: true,
                items: userProfiles.isEmpty
                    ? []
                    : userProfiles.map((profile) {
                        return DropdownMenuItem<String>(
                          value: profile,
                          child: Text(
                            profile,
                            style: GoogleFonts.poppins(fontSize: 12),
                          ),
                        );
                      }).toList(),
                onChanged: userProfiles.isEmpty
                    ? null
                    : (String? value) {
                        setState(() => selectedUserProfile = value);
                      },
              ),
            ),
          ),
        ],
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
          'Create User',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w400),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: isLoading ? null : _fetchUserProfiles,
            icon: Icon(CupertinoIcons.refresh),
            tooltip: 'Refresh User Profiles',
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                // padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Consumer<RouterProvider>(
                      builder: (context, routerProvider, child) {
                        if (!routerProvider.isConnected) {
                          return Container(
                            padding: EdgeInsets.all(12),
                            margin: EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.warning, color: Colors.red),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Not connected to router. Please connect first.',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.red,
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
                    Labelnput(
                      hintText: 'Username',
                      controller: usernameController,
                    ),
                    SizedBox(height: 10),
                    Labelnput(
                      hintText: 'Password',
                      controller: passwordController,
                      enabled: !autoPassword,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Auto',
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                                Switch(
                                  inactiveThumbColor: discordBorder,
                                  // inactiveTrackColor: discordBorder,
                                  trackOutlineColor: MaterialStateProperty.all(
                                    discordBorder,
                                  ),
                                  value: autoPassword,
                                  onChanged: (value) =>
                                      setState(() => autoPassword = value),
                                  activeColor: discordAccent,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    _buildUserProfileDropdown(),
                    SizedBox(height: 10),
                    Labelnput(
                      hintText: 'Uptime Limit (optional)',
                      controller: uptimeLimitController,
                    ),
                    SizedBox(height: 10),
                    Labelnput(
                      hintText: 'Data Limit in Bytes (optional)',
                      controller: dataLimitController,
                    ),
                    SizedBox(height: 20),
                    Consumer<RouterProvider>(
                      builder: (context, routerProvider, child) {
                        return Lucobtn(
                          lucobtnColor: routerProvider.isConnected && !isLoading
                              ? discordAccent
                              : Colors.grey,
                          lucobtnText: isLoading
                              ? 'Creating...'
                              : 'Create User',
                          onTap: routerProvider.isConnected && !isLoading
                              ? _createUser
                              : null,
                        );
                      },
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
}
