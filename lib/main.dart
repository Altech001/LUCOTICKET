import 'package:flutter/material.dart';
import 'package:lucoticket/core/themeprovider.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:lucoticket/screens/home/users.dart';
import 'package:lucoticket/screens/hotspots/profiles.dart';
import 'package:lucoticket/screens/hotspots/users.dart';
import 'package:lucoticket/screens/hotspots/vouchers.dart';
import 'package:lucoticket/screens/navbar.dart';
import 'package:lucoticket/screens/splash.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => RouterProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'LucoTicket',
        theme: themeProvider.themeData,
        home: Splash(),
        routes: {
          '/home': (context) => const Navbar(),
          '/allusers': (context) => LucoUsers(),
          '/vouchers': (context) => VouchersTableScreen(),
          '/profiles': (context) => ProfilesViewScreen(),
          '/users': (context) => UsersTableScreen(),
        },
      ),
    );
  }
}
