import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';

// ignore: must_be_immutable
class Lucobtn extends StatelessWidget {
  final Color lucobtnColor;
  final String lucobtnText;
  void Function()? onTap;

  Lucobtn({
    super.key,
    required this.lucobtnColor,
    required this.lucobtnText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.all(10.0),
        padding: EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: lucobtnColor,
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Center(
          child: Text(
            lucobtnText,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: discordText,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}