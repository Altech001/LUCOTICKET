// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';

class FeatureGrid extends StatelessWidget {
  const FeatureGrid({super.key});

  final List<FeatureItem> features = const [
    FeatureItem(
      icon: Icons.qr_code_scanner,
      title: 'Vouchers',
      subtitle: 'View available vouchers',
      route: '/vouchers',
    ),
    FeatureItem(
      icon: Icons.people_alt_outlined,
      title: 'Active Users',
      subtitle: 'View and manage users',
      route: '/allusers',
    ),
    FeatureItem(
      icon: Icons.event_note_outlined,
      title: 'Profiles',
      subtitle: 'Create and manage profiles',
      route: '/profiles',
    ),
    FeatureItem(
      icon: Icons.edit_outlined,
      title: 'Users',
      subtitle: 'Add and remove available users',
      route: '/users',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate responsive columns based on screen width
        int columns = constraints.maxWidth > 600 ? 4 : 2;
        double itemWidth =
            (constraints.maxWidth - 32 - (columns - 1) * 12) / columns;

        return Padding(
          padding: const EdgeInsets.all(1),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: features
                .map(
                  (feature) => SizedBox(
                    width: itemWidth,
                    child: FeatureCard(feature: feature),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}

class FeatureCard extends StatelessWidget {
  final FeatureItem feature;

  const FeatureCard({super.key, required this.feature});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, feature.route),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: discordBorder, width: 0.5),
            boxShadow: [
              BoxShadow(
                color: discordBorder.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: discordBorder.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  feature.icon,
                  size: 24,
                  // color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                feature.title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                feature.subtitle,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey.shade600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FeatureItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  const FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });
}
