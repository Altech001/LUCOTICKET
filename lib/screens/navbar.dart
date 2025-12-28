import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/screens/homescreen.dart';
import 'package:lucoticket/screens/hotspots/Tickets.dart';
import 'package:lucoticket/screens/monitor/monitor.dart';
import 'package:lucoticket/screens/settings.dart';

class Navbar extends StatefulWidget {
  const Navbar({super.key});

  @override
  State<Navbar> createState() => _NavbarState();
}

class _NavbarState extends State<Navbar> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [Homescreen(), Tickets(), Monitor(), Settings()],
      ),
      bottomNavigationBar: BottomNavigationBar(
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: discordAccent,
        unselectedItemColor: discordTextSecondary,
        showUnselectedLabels: true,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        iconSize: 20,
        selectedLabelStyle: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        items: [
          BottomNavigationBarItem(
            activeIcon: Icon(Icons.home_max, color: discordAccent),
            label: 'Home',
            icon: Icon(Icons.broadcast_on_home_rounded),
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.tickets),
            label: 'Tickets',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home_max_sharp),
            label: 'Monitor',
          ),
          BottomNavigationBarItem(
            icon: Icon(CupertinoIcons.settings_solid),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
