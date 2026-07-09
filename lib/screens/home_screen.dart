import 'package:flutter/material.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/screens/job_detail_screen.dart';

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
  bool _isUpdating = false;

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

  String formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      final date = DateTime.parse(dateStr);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return "${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]}";
    } catch (_) {
      return dateStr;
    }
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEE2E2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout, color: Color(0xFFEF4444), size: 36),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Logout',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Are you sure you want to logout?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF64748B),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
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
                          backgroundColor: const Color(0xFFEF4444),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                        child: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w700)),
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
    final trips = widget.authState.trips;
    final activeTrip = widget.authState.activeTrip;

    // Driver Profile Info
    final String initial = (driver?.name.isNotEmpty ?? false) ? driver!.name[0].toUpperCase() : 'D';
    final String name = driver?.name ?? 'Driver';

    // Summary calculation
    int completedCount = trips.where((t) => t.tripStatus == 'completed').length;
    double earnings = trips.where((t) => t.tripStatus == 'completed').fold(0.0, (sum, t) => sum + t.finalAmount);

    // Active trip status logic
    final String currentStatus = activeTrip?.tripStatus.toLowerCase() ?? 'pending';
    final int currentIdx = statusFlow.indexWhere((step) => step['id'] == currentStatus);
    final Map<String, String>? nextStep = currentStatus == 'pending' || currentIdx == -1
        ? statusFlow[0]
        : (currentIdx + 1 < statusFlow.length ? statusFlow[currentIdx + 1] : null);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // #f1f5f9
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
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
                      color: const Color(0xFFF97316),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF97316).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, $name!',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const Text(
                          'Fleet Driver',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF94A3B8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _handleLogout,
                    icon: const Icon(Icons.logout_rounded, color: Color(0xFF64748B)),
                    tooltip: 'Logout',
                  )
                ],
              ),
              const SizedBox(height: 16),

              // Active Job status updater section (React Native status tracking logic integrated)
              if (activeTrip != null) ...[
                Card(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  elevation: 0,
                  child: InkWell(
                    onTap: () => _navigateToDetail(activeTrip),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Active Job',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: currentStatus == 'completed'
                                    ? const Color(0xFFF0FDF4)
                                    : const Color(0xFFEDE9FE),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                currentStatus.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: currentStatus == 'completed'
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFF4F46E5),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Route: ${activeTrip.pickupLocations[0].city} ➜ ${activeTrip.dropoffLocations[0].city}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                        Text(
                          'Commodity: ${activeTrip.cargoDetails.commodity} (${activeTrip.cargoDetails.weight})',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 16),

                        // Visual Status Line Indicator
                        Row(
                          children: List.generate(statusFlow.length, (index) {
                            final bool isCompleted = index <= currentIdx;
                            final bool isCurrent = index == currentIdx;
                            return Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: isCompleted
                                          ? (isCurrent ? const Color(0xFF4F46E5) : const Color(0xFF10B981))
                                          : const Color(0xFFE2E8F0),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  if (index < statusFlow.length - 1)
                                    Expanded(
                                      child: Container(
                                        height: 3,
                                        color: index < currentIdx ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 16),

                        // Action Button to update status step-by-step
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () => _navigateToDetail(activeTrip),
                            icon: Icon(
                              nextStep != null ? Icons.navigation : Icons.check_circle,
                              color: Colors.white,
                              size: 18,
                            ),
                            label: Text(
                              nextStep != null
                                  ? 'TAP TO UPDATE: ${nextStep['label']!.toUpperCase()}'
                                  : 'TRIP COMPLETED',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF97316),
                              disabledBackgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: nextStep != null ? 3 : 0,
                              shadowColor: const Color(0xFFF97316).withOpacity(0.35),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

  Widget _buildSummaryStat(String label, String val, Color valColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: valColor),
        ),
      ],
    );
  }

  void _showJobDetails(BuildContext context, Trip trip) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      trip.tripId,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    )
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                _buildPopupDetailRow('Status', trip.tripStatus.toUpperCase()),
                _buildPopupDetailRow('Commodity', trip.cargoDetails.commodity),
                _buildPopupDetailRow('Weight', trip.cargoDetails.weight),
                _buildPopupDetailRow('Loading Date', formatDate(trip.cargoDetails.loadingDate)),
                _buildPopupDetailRow('Pickup Address', trip.pickupLocations[0].address),
                _buildPopupDetailRow('Dropoff Address', trip.dropoffLocations[0].address),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPopupDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF64748B), fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0F172A), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
