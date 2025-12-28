import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';

class Labelnput extends StatelessWidget {
  final TextEditingController? controller;
  final String hintText;
  final TextInputType keyboardType;
  final bool isPassword;
  final bool enabled;
  final String? Function(String?)? validator;
  final int? maxLines;

  const Labelnput({
    super.key,
    this.controller,
    required this.hintText,
    this.keyboardType = TextInputType.text,
    this.isPassword = false,
    this.enabled = true,
    this.validator,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: isPassword, // Handles password visibility
        enabled: enabled, // Controls whether the field is editable
        autocorrect: true,
        cursorColor: discordAccent,
        cursorHeight: 14,
        maxLines: maxLines,
        style: GoogleFonts.titilliumWeb(
          color: discordBackground,
          fontSize: 14,
          fontWeight: FontWeight.w200,
        ),
        decoration: InputDecoration(
          labelText: hintText,
          labelStyle: GoogleFonts.titilliumWeb(
            color: discordTextSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w200,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: discordBorder.withOpacity(0.5)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: discordAccent),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: discordBorder.withOpacity(0.5)),
          ),
          disabledBorder: OutlineInputBorder(
            // Added for disabled state
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: discordBorder.withOpacity(0.3)),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
