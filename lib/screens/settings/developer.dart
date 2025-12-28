import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:url_launcher/url_launcher.dart';

class Developer extends StatelessWidget {
  const Developer({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Developer',
          style: GoogleFonts.titilliumWeb(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey[200], height: 1),
        ),
        actions: [
          IconButton(onPressed: () {}, icon: Icon(Icons.coffee_outlined)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.blue[100],
                    child: ClipOval(
                      child: Image.network(
                        'https://avatars.githubusercontent.com/u/164334496?s=96&v=4',
                        height: 100,
                        width: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Albert Abaasa'.toUpperCase(),
                    style: GoogleFonts.titilliumWeb(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Altech Logictics',
                    style: GoogleFonts.titilliumWeb(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    'Software Engineering Student',
                    style: GoogleFonts.titilliumWeb(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: Icon(
                CupertinoIcons.heart_fill,
                color: Colors.red[400],
                size: 30,
              ),
              title: Text(
                'Thanks for Support',
                style: GoogleFonts.titilliumWeb(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                'Donate to help keep this project going!',
                style: GoogleFonts.titilliumWeb(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              onTap: () async {
                // Placeholder for donation action
                const url =
                    'https://github.com/Altech001'; // Replace with your donation link
                if (await canLaunchUrl(Uri.parse(url))) {
                  await launchUrl(Uri.parse(url));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not open donation link'),
                    ),
                  );
                }
              },
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Divider(
                height: 0.8,
                color: discordBorder.withOpacity(0.5),
              ),
            ),
            Text(
              'About Me',
              style: GoogleFonts.titilliumWeb(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Altech Logics is a passionate software engineering student building tools like LucoTicket a MikroTik configuration app to simplify network management.',
              style: GoogleFonts.titilliumWeb(
                fontSize: 14,
                color: Colors.grey[700],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10.0),
              child: Divider(
                height: 0.8,
                color: discordBorder.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Albert is a mobile app and web app developer with the passion to make a free to reliable technology.',
              style: GoogleFonts.titilliumWeb(
                fontSize: 14,
                color: Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
