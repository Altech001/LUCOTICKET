// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/components/lucobottom.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';

class Lucorouter extends StatefulWidget {
  const Lucorouter({super.key});

  @override
  State<Lucorouter> createState() => _LucorouterState();
}

class _LucorouterState extends State<Lucorouter>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    // Start pulsing animation for online status
    _animationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isTablet = screenWidth > 600;

    return Consumer<RouterProvider>(
      builder: (context, routerProvider, child) {
        final bool isConnected = routerProvider.isConnected;
        final Color primaryColor = isConnected ? discordSuccess : discordDestructive;
        final Color backgroundColor = isConnected 
            ? discordSuccess.withOpacity(0.08) 
            : discordDestructive.withOpacity(0.08);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.0, vertical: 1),
          child: Material(
            elevation: isConnected ? 1 : 2,
            borderRadius: BorderRadius.circular(16),
            // shadowColor: primaryColor.withOpacity(0.3),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    backgroundColor,
                    backgroundColor.withOpacity(0.5),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: primaryColor.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  HapticFeedback.lightImpact();
                  showModalBottomSheet(
                    context: context,
                    showDragHandle: true,
                    enableDrag: true,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      child: const Lucosheet(),
                    ),
                  );
                },
                child: Padding(
                  padding: EdgeInsets.all(isTablet ? 20 : 16),
                  child: Row(
                    children: [
                      // Enhanced Icon Section
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          // Background circle with gradient
                          Container(
                            width: isTablet ? 70 : 56,
                            height: isTablet ? 70 : 56,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  primaryColor.withOpacity(0.2),
                                  primaryColor.withOpacity(0.05),
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: primaryColor.withOpacity(0.3),
                                width: 2,
                              ),
                            ),
                          ),
                          // Router icon/image
                          Container(
                            width: isTablet ? 40 : 32,
                            height: isTablet ? 40 : 32,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: isConnected
                                ? Icon(
                                    Icons.router,
                                    color: primaryColor,
                                    size: isTablet ? 24 : 20,
                                  )
                                : Icon(
                                    Icons.router_outlined,
                                    color: primaryColor,
                                    size: isTablet ? 24 : 20,
                                  ),
                          ),
                          // Signal strength indicator
                          if (isConnected)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.wifi,
                                  color: primaryColor,
                                  size: 14,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(width: 16),

                      // Enhanced Text Section
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Router name with improved typography
                            Text(
                              isConnected
                                  ? '${routerProvider.routerIdentity.isNotEmpty ? routerProvider.routerIdentity : 'MikroTik Router'}'
                                  : 'Disconnected',
                              style: GoogleFonts.poppins(
                                fontSize: isTablet ? 18 : 16,
                                fontWeight: FontWeight.w600,
                                color: isConnected
                                    ? Theme.of(context).textTheme.bodyLarge?.color
                                    : discordDestructive,
                                letterSpacing: -0.3,
                              ),
                            ),
                            
                            const SizedBox(height: 6),
                            
                            // Connection details with icons
                            Row(
                              children: [
                                Icon(
                                  Icons.language,
                                  size: 14,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    isConnected
                                        ? routerProvider.routerIp
                                        : '192.x.x.x',
                                    style: GoogleFonts.poppins(
                                      fontSize: isTablet ? 14 : 13,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            
                            if (isConnected) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time,
                                    size: 14,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    routerProvider.getConnectionDuration(),
                                    style: GoogleFonts.poppins(
                                      fontSize: isTablet ? 13 : 12,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(width: 16),

                      // Enhanced Status Section
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Status badge with improved design
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isTablet ? 16 : 12,
                              vertical: isTablet ? 8 : 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  primaryColor.withOpacity(0.1),
                                  primaryColor.withOpacity(0.05),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: primaryColor.withOpacity(0.4),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedBuilder(
                                  animation: _pulseAnimation,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: isConnected ? _pulseAnimation.value : 1.0,
                                      child: Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: primaryColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isConnected ? 'Online' : 'Offline',
                                  style: GoogleFonts.poppins(
                                    fontSize: isTablet ? 12 : 11,
                                    color: primaryColor,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Connection strength indicator
                          if (isConnected)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (int i = 0; i < 4; i++)
                                  Container(
                                    width: 3,
                                    height: (i + 1) * 3.0 + 6,
                                    margin: const EdgeInsets.symmetric(horizontal: 1),
                                    decoration: BoxDecoration(
                                      color: i < 3 ? primaryColor : primaryColor.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(1.5),
                                    ),
                                  ),
                              ],
                            )
                          else
                            Icon(
                              Icons.signal_wifi_off,
                              size: 16,
                              color: primaryColor.withOpacity(0.7),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Add this import at the top if not already present
// import 'package:flutter/services.dart';