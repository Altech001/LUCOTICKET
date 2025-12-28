import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/labelinput.dart';
import 'package:lucoticket/components/lucobutton.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class CreateProfile extends StatefulWidget {
  const CreateProfile({super.key});

  @override
  State<CreateProfile> createState() => _CreateProfileState();
}

class _CreateProfileState extends State<CreateProfile> {
  bool isLoading = false;
  final TextEditingController profileNameController = TextEditingController();
  final TextEditingController rateLimitController = TextEditingController();
  final TextEditingController sessionTimeoutController =
      TextEditingController();
  final TextEditingController idleTimeoutController = TextEditingController();
  final TextEditingController sharedUsersController = TextEditingController();

  @override
  void initState() {
    super.initState();
    sharedUsersController.text = '1';
  }

  @override
  void dispose() {
    profileNameController.dispose();
    rateLimitController.dispose();
    sessionTimeoutController.dispose();
    idleTimeoutController.dispose();
    sharedUsersController.dispose();
    super.dispose();
  }

  Future<void> _createUserProfile() async {
    if (profileNameController.text.trim().isEmpty) {
      _showError('Profile name is required');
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
        'name': profileNameController.text.trim(),
      };

      if (rateLimitController.text.trim().isNotEmpty) {
        arguments['rate-limit'] = rateLimitController.text.trim();
      }

      if (sessionTimeoutController.text.trim().isNotEmpty) {
        String timeout = sessionTimeoutController.text.trim();
        if (RegExp(r'^\d+$').hasMatch(timeout)) {
          int seconds = int.parse(timeout);
          if (seconds > 0) {
            arguments['session-timeout'] = '${seconds}s';
          }
        } else {
          arguments['session-timeout'] = timeout;
        }
      }

      if (idleTimeoutController.text.trim().isNotEmpty) {
        String timeout = idleTimeoutController.text.trim();
        if (RegExp(r'^\d+$').hasMatch(timeout)) {
          int seconds = int.parse(timeout);
          if (seconds > 0) {
            arguments['idle-timeout'] = '${seconds}s';
          }
        } else {
          arguments['idle-timeout'] = timeout;
        }
      }

      if (sharedUsersController.text.trim().isNotEmpty) {
        arguments['shared-users'] = sharedUsersController.text.trim();
      }

      final response = await routerProvider.sendCommand(
        '/ip/hotspot/user/profile/add',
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
          _showSuccess('User profile created successfully!');
          _clearForm();
        } else {
          _showError(
            'Failed to create profile: ${errorMessage ?? 'Unknown error'}',
          );
        }
      } else {
        _showError('No response from router');
      }
    } catch (e) {
      _showError('Error creating profile: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _clearForm() {
    profileNameController.clear();
    rateLimitController.clear();
    sessionTimeoutController.clear();
    idleTimeoutController.clear();
    sharedUsersController.text = '1';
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
          'Create Profile',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w400),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        child: Column(
          children: [
            Padding(
              padding:const EdgeInsets.all(16.0),
              child: Center(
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
                      hintText: 'Profile Name *',
                      controller: profileNameController,
                    ),
                    SizedBox(height: 10),
                    Labelnput(
                      hintText: 'Rate Limit (optional)',
                      controller: rateLimitController,
                      // hintTextSub: 'e.g., 10M/10M, 1M/512k',
                    ),
                    SizedBox(height: 10),
                    Labelnput(
                      hintText: 'Session Timeout (optional)',
                      controller: sessionTimeoutController,
                      // hintTextSub: 'e.g., 3600 (1 hour), 0 (no limit)',
                    ),
                    SizedBox(height: 10),
                    Labelnput(
                      hintText: 'Idle Timeout (optional)',
                      controller: idleTimeoutController,
                      // hintTextSub: 'e.g., 300 (5 minutes), 0 (no limit)',
                    ),
                    SizedBox(height: 10),
                    Labelnput(
                      hintText: 'Shared Users (optional)',
                      controller: sharedUsersController,
                      // hintTextSub: '1 (prevents reuse)',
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
                              : 'Create Profile',
                          onTap: routerProvider.isConnected && !isLoading
                              ? _createUserProfile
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
