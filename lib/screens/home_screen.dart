import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';
import 'package:logistic_driverapk_flutter/theme/app_text.dart';
import 'package:logistic_driverapk_flutter/widgets/offloading_sheet.dart';
import 'package:logistic_driverapk_flutter/widgets/trip_stepper.dart';

/// The driver's one screen: their current job, its steps, and its stops.
class HomeScreen extends StatefulWidget {
  final AuthState authState;

  const HomeScreen({super.key, required this.authState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _busyStepId;

  Future<void> _onStepTap(Trip trip, TripStep step) async {
    if (_busyStepId != null) return;

    // The receipt only at the LAST drop, as on the web; earlier drops confirm.
    if (isLastOffloadingStep(trip, step.id)) {
      await showOffloadingSheet(context, trip: trip, statusId: step.id, authState: widget.authState);
      return;
    }

    final confirmed = await _confirmStep(trip, step);
    if (confirmed != true || !mounted) return;

    setState(() => _busyStepId = step.id);
    final error = await widget.authState.updateTripStatus(trip.id, step.id);
    if (!mounted) return;
    setState(() => _busyStepId = null);
    if (error != null) _showMessage(error);
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text, style: AppText.body(size: 13, color: Colors.white)),
      backgroundColor: AppColors.slate900,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  Future<bool?> _confirmStep(Trip trip, TripStep step) {
    return _dialog(
      icon: stepIcon(step.id),
      iconBg: AppColors.orange50,
      iconColor: AppColors.orange600,
      title: step.label,
      message: confirmStepMessage(trip, step),
      confirmLabel: 'CONFIRM',
      confirmColor: AppColors.orange500,
    );
  }

  Future<void> _logout() async {
    final confirmed = await _dialog(
      icon: Icons.logout_rounded,
      iconBg: AppColors.primaryLight,
      iconColor: AppColors.primary,
      title: 'Log out',
      message: 'End your shift and sign out?',
      confirmLabel: 'LOG OUT',
      confirmColor: AppColors.primary,
    );
    if (confirmed == true) await widget.authState.logout();
  }

  Future<bool?> _dialog({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: AppText.display(size: 18)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center, style: AppText.body(size: 14, color: AppColors.slate500)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.slate100),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('CANCEL', style: AppText.label(size: 11.5, color: AppColors.slate500, spacing: 1.4)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: confirmColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(confirmLabel, style: AppText.label(size: 11.5, color: Colors.white, spacing: 1.4)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.authState.activeTrip;
    return Scaffold(
      backgroundColor: AppColors.slate50,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(driverName: widget.authState.driver?.name ?? 'Driver', onLogout: _logout),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: widget.authState.fetchTrips,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.of(context).padding.bottom),
                  children: trip == null
                      ? [
                          widget.authState.serverUnreachable && !widget.authState.tripsLoaded
                              ? const _EmptyCard(
                                  icon: Icons.cloud_off_rounded,
                                  title: "Can't reach the server",
                                  detail: 'Your job will show here once the phone is back online.\nPull down to try again.',
                                )
                              : const _EmptyCard(),
                        ]
                      : [
                          _JobCard(trip: trip),
                          const SizedBox(height: 14),
                          _Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _CardTitle(icon: Icons.timeline_rounded, title: 'Update Status', subtitle: 'Active Controls'),
                                const SizedBox(height: 18),
                                if (tripStage(trip) == TripStage.running)
                                  TripStepper(
                                    trip: trip,
                                    busyStepId: _busyStepId,
                                    onTap: (step) => _onStepTap(trip, step),
                                  )
                                else
                                  TripStatusCard(trip: trip),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _RouteCard(trip: trip),
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String driverName;
  final VoidCallback onLogout;

  const _TopBar({required this.driverName, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.slate100)),
      ),
      child: Row(
        children: [
          SvgPicture.asset('assets/images/logo-hd.svg', height: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Speedogistic', style: AppText.display(size: 15)),
                const SizedBox(height: 1),
                Text('DRIVER · ${driverName.toUpperCase()}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label(size: 9.5)),
              ],
            ),
          ),
          IconButton(
            onPressed: onLogout,
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded, color: AppColors.slate400),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.slate100),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }
}

class _CardTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const _CardTitle({required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: AppColors.indigo50, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: AppColors.indigo600, size: 20),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.toUpperCase(), style: AppText.label(size: 12.5, color: AppColors.slate900, spacing: 1.4)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!.toUpperCase(), style: AppText.label(size: 9.5, color: AppColors.slate300)),
            ],
          ],
        ),
      ],
    );
  }
}

/// Status chip colours, as in the web job view header.
(Color bg, Color fg, Color border) _chipColors(String status) {
  if (status.startsWith('started') || status.startsWith('reached')) {
    return (AppColors.blue50, AppColors.blue600, AppColors.blue100);
  }
  if (status.startsWith('loading') || status.startsWith('offloading')) {
    return (AppColors.orange50, AppColors.orange600, AppColors.orange100);
  }
  if (status == 'completed') return (AppColors.emerald50, AppColors.emerald600, AppColors.emerald100);
  return (AppColors.slate50, AppColors.slate400, AppColors.slate100);
}

String _statusLabel(Trip trip) {
  final status = trip.tripStatus.trim().toLowerCase();
  for (final step in buildTripFlow(trip)) {
    if (step.id == status) return step.label;
  }
  return status.isEmpty || status == 'pending' ? 'Not started' : status;
}

String _formatDate(String raw) {
  final date = DateTime.tryParse(raw);
  if (date == null) return raw.isEmpty ? '—' : raw;
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
}

class _JobCard extends StatelessWidget {
  final Trip trip;

  const _JobCard({required this.trip});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = _chipColors(trip.tripStatus.trim().toLowerCase());
    final cargo = [trip.cargoDetails.commodity.trim(), trip.cargoDetails.weightLabel].where((s) => s.isNotEmpty).join(' · ');

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('ACTIVE JOB', style: AppText.label(size: 9.5)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(trip.tripId.isEmpty ? 'Job' : trip.tripId, style: AppText.display(size: 21)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: border),
                ),
                child: Text(_statusLabel(trip).toUpperCase(), style: AppText.label(size: 9.5, color: fg, spacing: 1.6)),
              ),
            ],
          ),
          if (trip.truckNumber.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.slate200),
                  ),
                  child: Text(trip.truckNumber.toUpperCase(), style: AppText.label(size: 9.5, color: AppColors.slate500)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _InfoTile(label: 'Client', value: trip.client.name, detail: trip.client.phone)),
              const SizedBox(width: 10),
              Expanded(child: _InfoTile(label: 'Loading Date', value: _formatDate(trip.cargoDetails.loadingDate))),
            ],
          ),
          const SizedBox(height: 10),
          _InfoTile(label: 'Cargo', value: cargo),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final String detail;

  const _InfoTile({required this.label, required this.value, this.detail = ''});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.slate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppText.label(size: 9)),
          const SizedBox(height: 4),
          Text(value.trim().isEmpty ? '—' : value, style: AppText.body(size: 14, weight: FontWeight.w700)),
          if (detail.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            SelectableText(detail, style: AppText.body(size: 12, color: AppColors.slate500)),
          ],
        ],
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  final Trip trip;

  const _RouteCard({required this.trip});

  @override
  Widget build(BuildContext context) {
    final stops = [
      for (final step in buildTripFlow(trip))
        if (step.location != null && (step.id.startsWith('arrived') || step.id.startsWith('reached'))) step,
    ];

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardTitle(icon: Icons.route_rounded, title: 'Route'),
          const SizedBox(height: 16),
          for (var i = 0; i < stops.length; i++)
            _StopRow(step: stops[i], last: i == stops.length - 1),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  final TripStep step;
  final bool last;

  const _StopRow({required this.step, required this.last});

  @override
  Widget build(BuildContext context) {
    final loc = step.location!;
    final pickup = step.isPickup;
    final contact = [loc.contactPerson.trim(), loc.contactNumber.trim()].where((s) => s.isNotEmpty).join(' · ');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pickup ? AppColors.indigo50 : AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Text(step.stopLabel,
                    style: AppText.label(size: 11, color: pickup ? AppColors.indigo600 : AppColors.primary, spacing: 0)),
              ),
              if (!last) Expanded(child: Container(width: 1, color: AppColors.slate200)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pickup ? 'PICKUP' : 'DROPOFF', style: AppText.label(size: 9)),
                  const SizedBox(height: 3),
                  Text(loc.city.trim().isEmpty ? '—' : loc.city, style: AppText.body(size: 15, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(loc.fullAddress, style: AppText.body(size: 12.5, color: AppColors.slate500)),
                  if (contact.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    SelectableText(contact, style: AppText.body(size: 12.5, color: AppColors.slate700, weight: FontWeight.w600)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    this.icon = Icons.local_shipping_outlined,
    this.title = 'No active job',
    this.detail = 'When the fleet team assigns your next job, it shows up here.\nPull down to refresh.',
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: AppColors.slate400, size: 28),
            ),
            const SizedBox(height: 14),
            Text(title, style: AppText.display(size: 17)),
            const SizedBox(height: 6),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: AppText.body(size: 13, color: AppColors.slate500, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
