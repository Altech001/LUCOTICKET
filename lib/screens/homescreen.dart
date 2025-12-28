import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/routercard.dart';
import 'package:lucoticket/components/toolscontainers.dart';
import 'package:lucoticket/components/toolsgrid.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:lucoticket/screens/auth/auth.dart';
import 'package:lucoticket/screens/home/report.dart';
import 'package:provider/provider.dart';

class Homescreen extends StatelessWidget {
  const Homescreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RouterProvider>(
      builder: (context, routerProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'LucoTicket',
              style: GoogleFonts.titilliumWeb(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Report',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ReportScreen()),
                  );
                },
                icon: const Icon(
                  CupertinoIcons.envelope,
                ),
              ),
              IconButton(
                tooltip: 'Connect',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const Routerauth()),
                  );
                },
                icon: const Icon(
                  CupertinoIcons.rectangle_stack_badge_person_crop,
                ),
              ),


            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: Colors.grey[300]),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // Banner for router connection
                routerProvider.isConnected
                    ?
                      // Welcome text
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              'Welcome back, ${routerProvider.routerIdentity}',
                              style: GoogleFonts.titilliumWeb(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      )
                    : MaterialBanner(
                        dividerColor: discordBorder,
                        backgroundColor: discordBackground,
                        contentTextStyle: GoogleFonts.titilliumWeb(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                        leading: Icon(CupertinoIcons.exclamationmark_bubble),
                        content: Text(
                          'No router connected. Tap to connect your router.',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w200,
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const Routerauth(),
                                ),
                              );
                            },
                            child: const Text('Connect'),
                          ),
                        ],
                      ),
                // Router widget
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Lucorouter(),
                ),

                Padding(
                  padding: const EdgeInsets.all(18.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: TextSpan(
                          text: 'Hotspots & Hosts\n',
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color,
                          ),
                          children: [
                            TextSpan(
                              text: 'Explore and manage your hotspots',
                              style: GoogleFonts.titilliumWeb(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      //
                      TextButton(
                        onPressed: () {},
                        child: Text(
                          'More',
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            // color: discordBorder,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                FeatureGrid(),

                //
                Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: Row(
                    children: [
                      RichText(
                        text: TextSpan(
                          text: 'Tools\n',
                          style: GoogleFonts.titilliumWeb(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(
                              context,
                            ).textTheme.bodyMedium?.color,
                          ),
                          children: [
                            TextSpan(
                              text: 'Run pings, commands and more',
                              style: GoogleFonts.titilliumWeb(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                FeatureCards(),
              ],
            ),
          ),
        );
      },
    );
  }
}
