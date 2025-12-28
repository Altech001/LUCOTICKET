// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';

class LucoDrop extends StatelessWidget {
  final String hintText;
  final TextEditingController controller;
  final List<String> items;
  final Function(String?) onChanged;

  const LucoDrop({
    super.key,
    required this.hintText,
    required this.controller,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hintText,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w100,
            ),
          ),
          SizedBox(height: 4),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: discordBorder.withOpacity(0.5)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: controller.text.isNotEmpty ? controller.text : null,
                hint: Text(
                  'Select $hintText',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                isExpanded: true,
                icon: Icon(Icons.arrow_drop_down, color: discordAccent),
                items: items.map((item) {
                  return DropdownMenuItem<String>(
                    value: item,
                    child: Text(
                      item,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w200,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: onChanged,
                iconEnabledColor: discordBackground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
