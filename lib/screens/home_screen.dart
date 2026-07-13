import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/screens/job_detail_screen.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';

final List<Map<String, String>> statusFlow = [
  {'id': 'started', 'label': 'Trip Start'},
  {'id': 'loading', 'label': 'Loading'},
  {'id': 'departed', 'label': 'Departed'},
  {'id': 'reached', 'label': 'Reached'},
  {'id': 'offloading', 'label': 'Offloading'},
  {'id': 'returning', 'label': 'Returning'},
  {'id': 'completed', 'label': 'Completed'},
];

class HomeScreen extends StatefulWidget {
  final AuthState authState;

  const HomeScreen({super.key, required this.authState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _navigateToDetail(Trip trip) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => JobDetailScreen(
          trip: trip,
          authState: widget.authState,
        ),
      ),
    );
  }

  void _handleLogout() {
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
                  style: GoogleFonts.dmSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.asphalt,
                  ),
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
                          widget.authState.logout();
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
    final driver = widget.authState.driver;
    final activeTrip = widget.authState.activeTrip;

    final String initial = (driver?.name.isNotEmpty ?? false) ? driver!.name[0].toUpperCase() : 'D';
    final String name = driver?.name ?? 'Driver';

    final String currentStatus = activeTrip?.tripStatus.toLowerCase() ?? 'pending';
    final int currentIdx = statusFlow.indexWhere((step) => step['id'] == currentStatus);
    final Map<String, String>? nextStep = currentStatus == 'pending' || currentIdx == -1
        ? statusFlow[0]
        : (currentIdx + 1 < statusFlow.length ? statusFlow[currentIdx + 1] : null);

    return Scaffold(
      backgroundColor: AppColors.asphalt,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Profile Avatar and Name
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.teal,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.teal.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: GoogleFonts.dmSans(
                        color: AppColors.asphalt,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, $name',
                          style: GoogleFonts.dmSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.paper,
                          ),
                        ),
                        Text(
                          'FLEET DRIVER',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            color: AppColors.teal,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _handleLogout,
                    icon: Icon(Icons.logout_rounded, color: AppColors.paper.withValues(alpha: 0.5)),
                    tooltip: 'Log out',
                  )
                ],
              ),
              const SizedBox(height: 22),

              if (activeTrip != null)
                _buildActiveJobCard(activeTrip, currentStatus, currentIdx, nextStep)
              else
                _buildEmptyState(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveJobCard(
    Trip activeTrip,
    String currentStatus,
    int currentIdx,
    Map<String, String>? nextStep,
  ) {
    final bool isDone = currentStatus == 'completed';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _navigateToDetail(activeTrip),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ACTIVE JOB',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.asphalt.withValues(alpha: 0.4),
                      letterSpacing: 1.4,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDone ? AppColors.tealDeep : AppColors.teal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      currentStatus.toUpperCase(),
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: isDone ? Colors.white : AppColors.tealDeep,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Route: ${activeTrip.pickupLocations[0].city} → ${activeTrip.dropoffLocations[0].city}',
                style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.asphalt),
              ),
              Text(
                'Commodity: ${activeTrip.cargoDetails.commodity} (${activeTrip.cargoDetails.weight})',
                style: GoogleFonts.dmSans(fontSize: 12, color: AppColors.asphalt.withValues(alpha: 0.55)),
              ),
              const SizedBox(height: 18),

              // Route progress line
              Row(
                children: List.generate(statusFlow.length, (index) {
                  final bool isCompleted = index <= currentIdx;
                  final bool isCurrent = index == currentIdx;
                  return Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: isCurrent ? 12 : 9,
                          height: isCurrent ? 12 : 9,
                          decoration: BoxDecoration(
                            color: isCompleted ? AppColors.teal : AppColors.asphalt.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: isCurrent ? Border.all(color: AppColors.tealDeep, width: 2) : null,
                          ),
                        ),
                        if (index < statusFlow.length - 1)
                          Expanded(
                            child: Container(
                              height: 2.5,
                              color: index < currentIdx ? AppColors.teal : AppColors.asphalt.withValues(alpha: 0.10),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _navigateToDetail(activeTrip),
                  icon: Icon(
                    nextStep != null ? Icons.arrow_forward_rounded : Icons.check_circle,
                    size: 18,
                  ),
                  label: Text(
                    nextStep != null
                        ? 'NEXT: ${nextStep['label']!.toUpperCase()}'
                        : 'TRIP COMPLETED',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 12.5, letterSpacing: 0.4),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: nextStep != null ? AppColors.teal : AppColors.tealDeep,
                    foregroundColor: nextStep != null ? AppColors.asphalt : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: AppColors.asphaltPanel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.14)),
      ),
      child: Column(
        children: [
          Icon(Icons.local_shipping_outlined, color: AppColors.teal.withValues(alpha: 0.6), size: 32),
          const SizedBox(height: 14),
          Text(
            'No active job',
            style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.paper),
          ),
          const SizedBox(height: 6),
          Text(
            'Dispatch hasn\'t assigned your next route yet. Check back soon.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(fontSize: 12.5, color: AppColors.paper.withValues(alpha: 0.5)),
          ),
        ],
      ),
    );
  }
}
