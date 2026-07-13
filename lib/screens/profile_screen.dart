import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';

class ProfileScreen extends StatelessWidget {
  final AuthState authState;

  const ProfileScreen({super.key, required this.authState});

  void _handleLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
          backgroundColor: AppColors.paper,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFBE4E8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout, color: AppColors.warn, size: 36),
                ),
                const SizedBox(height: 16),
                Text(
                  'Log out',
                  style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.asphalt),
                ),
                const SizedBox(height: 8),
                Text(
                  'End your shift and sign out?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.asphalt.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.asphalt.withValues(alpha: 0.5),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text('Cancel', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          authState.logout();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.warn,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                        child: Text('Log out', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final driver = authState.driver;
    final String initial = (driver?.name.isNotEmpty ?? false) ? driver!.name[0].toUpperCase() : 'D';
    final String name = driver?.name ?? 'Driver';
    final String phone = driver?.phone ?? '—';
    final String license = driver?.licenseNumber ?? '—';
    final String displayId = (driver?.id.isNotEmpty ?? false)
        ? (driver!.id.length > 8 ? driver.id.substring(driver.id.length - 8).toUpperCase() : driver.id.toUpperCase())
        : '—';

    return Scaffold(
      backgroundColor: AppColors.asphalt,
      body: Column(
        children: [
          // Avatar Top Section
          Container(
            width: double.infinity,
            color: AppColors.asphalt,
            padding: const EdgeInsets.only(top: 64, bottom: 32),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.teal,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.teal.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: GoogleFonts.dmSans(color: AppColors.asphalt, fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: GoogleFonts.dmSans(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.paper),
                ),
                const SizedBox(height: 4),
                Text(
                  'FLEET DRIVER',
                  style: GoogleFonts.jetBrainsMono(fontSize: 11, color: AppColors.teal, letterSpacing: 1.4, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),

          // Detail list Card
          Container(
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.teal.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                )
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                children: [
                  _buildInfoRow('Phone', phone),
                  _buildInfoRow('License', license),
                  _buildInfoRow('ID', displayId, isLast: true),
                ],
              ),
            ),
          ),

          // Logout Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () => _handleLogout(context),
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBE4E8),
                  foregroundColor: AppColors.warn,
                  side: BorderSide(color: AppColors.warn.withValues(alpha: 0.3)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('Log out', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isLast = false}) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isLast ? Colors.transparent : AppColors.asphalt.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.jetBrainsMono(fontSize: 11.5, color: AppColors.asphalt.withValues(alpha: 0.4), fontWeight: FontWeight.w600, letterSpacing: 0.6),
          ),
          Text(
            value,
            style: GoogleFonts.dmSans(fontSize: 13.5, color: AppColors.asphalt, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
