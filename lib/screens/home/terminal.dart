import 'dart:convert';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/inputfield.dart';
import 'package:lucoticket/components/labelinput.dart';
// Assuming Labelnput is here
import 'package:lucoticket/constants/constants.dart';
import 'package:xterm/xterm.dart';

class MikroTikTerminal extends StatefulWidget {
  const MikroTikTerminal({super.key});

  @override
  State<MikroTikTerminal> createState() => _MikroTikTerminalState();
}

class _MikroTikTerminalState extends State<MikroTikTerminal> {
  final terminal = Terminal();
  SSHClient? sshClient;
  SSHSession? sshSession;

  final TextEditingController hostController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isConnected = false;

  Future<void> _connectSSH() async {
    try {
      final socket = await SSHSocket.connect(hostController.text, 22);

      sshClient = SSHClient(
        socket,
        username: usernameController.text,
        onPasswordRequest: () => passwordController.text,
      );

      await sshClient!.authenticated;

      final session = await sshClient!.shell(
        pty: const SSHPtyConfig(type: 'xterm', width: 80, height: 24),
      );

      session.stdout.cast<List<int>>().listen((data) {
        terminal.write(String.fromCharCodes(data));
      });

      terminal.onOutput = (data) {
        session.write(utf8.encode(data));
      };

      terminal.write('Connected to MikroTik via SSH\n');

      sshSession = session;
      setState(() {
        isConnected = true;
      });
    } catch (e) {
      terminal.write('SSH connection failed: $e\n');
    }
  }

  void _disconnectSSH() {
    sshSession?.close();
    sshClient?.close();
    terminal.write('Disconnected from MikroTik\n');
    setState(() {
      isConnected = false;
    });
  }

  void _showLoginDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: Text(
          "Make Connection",
          style: GoogleFonts.titilliumWeb(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Your mikrotik router credinals required ",
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                fontWeight: FontWeight.w100,
              ),
              textAlign: TextAlign.center,
            ),
            Labelnput(hintText: 'Host (10.x.x.1)', controller: hostController),
            Labelnput(hintText: 'Username', controller: usernameController),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Inputfield(
                prefix: CupertinoIcons.lock,
                hintext: 'Password',
                controller: passwordController,
                obscure: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _connectSSH();
            },
            child: Text(
              "Connect",
              style: GoogleFonts.titilliumWeb(
                fontSize: 16,
                color: discordAccent,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    sshSession?.close();
    sshClient?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () {
            Navigator.maybePop(context);
          },
          icon: Icon(CupertinoIcons.back, color: discordText),
        ),
        title: Text(
          "Secure SSH Terminal",
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            color: discordText,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.grey.shade800,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Connect',
            icon: Icon(
              isConnected
                  ? CupertinoIcons.signature
                  : CupertinoIcons.lock_slash,
              color: discordText,
            ),
            onPressed: () {
              if (isConnected) {
                _disconnectSSH();
              } else {
                _showLoginDialog();
              }
            },
          ),
        ],
      ),
      body: TerminalView(
        terminal,
        alwaysShowCursor: true,
        autoResize: true,
        autofocus: true,
      ),
    );
  }
}
