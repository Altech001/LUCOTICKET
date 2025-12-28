import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';

// ignore: must_be_immutable
class Inputfield extends StatelessWidget {
  final String hintext;
  final IconData? prefix;
  bool obscure = false;
  final TextInputType keyboardType;

  final TextEditingController? controller;
  Inputfield({
    super.key,
    this.controller,
    this.keyboardType = TextInputType.text,
    required this.hintext,
    this.prefix,
    required this.obscure,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      cursorColor: discordAccent,
      obscureText: obscure,
      keyboardType: keyboardType,
      obscuringCharacter: '*',
      decoration: InputDecoration(
        hintText: hintext,
        hintStyle: GoogleFonts.titilliumWeb(
          fontSize: 12,
          fontWeight: FontWeight.w200,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: discordBorder.withOpacity(0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: discordBorder.withOpacity(0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: discordAccent),
        ),
        prefixIcon: Icon(prefix, color: Colors.grey[600], size: 20),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        isDense: true,
      ),
      style: GoogleFonts.titilliumWeb(
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
    );
  }
}
