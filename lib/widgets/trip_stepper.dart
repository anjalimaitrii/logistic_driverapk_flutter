import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';
import 'package:logistic_driverapk_flutter/theme/app_text.dart';

/// A step button's state — the four looks the web job view's stepper uses.
enum StepStatus { done, current, next, later }

/// One state per [buildTripFlow] step. Unknown or blank status = not started,
/// as on the web. Only the step [nextDriverStep] returns is ever `next`.
List<StepStatus> stepStatesFor(Trip trip) {
  final flow = buildTripFlow(trip);
  final status = trip.tripStatus.trim().toLowerCase();
  final currentIdx = flow.indexWhere((s) => s.id == status);
  final nextId = nextDriverStep(trip)?.id;
  return [
    for (var i = 0; i < flow.length; i++)
      i < currentIdx
          ? StepStatus.done
          : i == currentIdx
              ? StepStatus.current
              : flow[i].id == nextId
                  ? StepStatus.next
                  : StepStatus.later,
  ];
}

/// What the single status entry says once the last drop is offloaded. From
/// there the fleet team moves the trip from the web panel. With an approved
/// [nextJob] waiting, it says where to head for it.
({String title, String detail}) statusCardCopy(Trip trip, {Trip? nextJob}) {
  final label = (trip.lastPointLabel ?? '').trim();
  final nextCity = nextJob == null || nextJob.pickupLocations.isEmpty ? '' : nextJob.pickupLocations.first.city.trim();
  final headToNext = nextCity.isEmpty ? 'Next job: head to its pickup' : 'Next job: head to $nextCity';
  switch (tripStage(trip)) {
    case TripStage.offloaded:
      return (title: 'Trip offloaded', detail: nextJob != null ? headToNext : 'Waiting for the fleet team');
    case TripStage.returning:
      return (title: 'Returning to yard', detail: nextJob != null ? headToNext : label);
    case TripStage.repositioning:
      return (title: 'Repositioning', detail: label.isEmpty ? 'Head to the next pickup' : 'Head to $label');
    case TripStage.running:
      return (title: 'Trip in progress', detail: '');
  }
}

IconData stepIcon(String stepId) {
  switch (stepId.split('_').first) {
    case 'started':
      return Icons.play_arrow_rounded;
    case 'arrived':
    case 'reached':
      return Icons.flag_outlined;
    case 'loading':
      return Icons.inventory_2_outlined;
    case 'departed':
      return Icons.local_shipping_outlined;
    case 'offloading':
      return Icons.arrow_circle_down_outlined;
    default:
      return Icons.circle_outlined;
  }
}

/// The driver's step buttons, laid out like the web job view: Trip Start; per
/// pickup Arrived, then Load | Depart; per drop Reached | Offloaded.
class TripStepper extends StatelessWidget {
  final Trip trip;

  /// The step being sent to the server; every button is disabled meanwhile.
  final String? busyStepId;
  final ValueChanged<TripStep> onTap;

  const TripStepper({super.key, required this.trip, required this.busyStepId, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final flow = buildTripFlow(trip);
    final states = stepStatesFor(trip);
    final pickups = math.max(1, trip.pickupLocations.length);
    final drops = math.max(1, trip.dropoffLocations.length);
    final multi = pickups > 1 || drops > 1;

    Widget button(int i, {bool showCity = true}) {
      final city = flow[i].location?.city.trim() ?? '';
      return _StepButton(
        step: flow[i],
        status: states[i],
        city: showCity && city.isNotEmpty ? city : null,
        busy: busyStepId == flow[i].id,
        enabled: busyStepId == null,
        onTap: () => onTap(flow[i]),
      );
    }

    Widget pair(int a, int b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: button(a, showCity: !multi)),
              const SizedBox(width: 10),
              Expanded(child: button(b, showCity: !multi)),
            ],
          ),
        );

    Widget caption(String kind, TripStep step) {
      final city = step.location?.city.trim() ?? '';
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
        child: Text(
          '$kind ${step.stopLabel}${city.isEmpty ? '' : ' · $city'}'.toUpperCase(),
          style: AppText.label(size: 9.5),
        ),
      );
    }

    final startPlace = tripStartPlace(trip); // the yard when the trip starts there, as on the web

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepButton(
          step: flow[0],
          status: states[0],
          city: startPlace.isEmpty ? null : startPlace,
          busy: busyStepId == flow[0].id,
          enabled: busyStepId == null,
          onTap: () => onTap(flow[0]),
        ),
        for (var p = 0; p < pickups; p++) ...[
          const SizedBox(height: 10),
          if (multi) caption('Pickup', flow[1 + 3 * p]),
          button(1 + 3 * p),
          const SizedBox(height: 10),
          pair(2 + 3 * p, 3 + 3 * p),
        ],
        for (var d = 0; d < drops; d++) ...[
          const SizedBox(height: 10),
          if (multi) caption('Dropoff', flow[1 + 3 * pickups + 2 * d]),
          pair(1 + 3 * pickups + 2 * d, 2 + 3 * pickups + 2 * d),
        ],
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final TripStep step;
  final StepStatus status;
  final String? city;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  const _StepButton({
    required this.step,
    required this.status,
    required this.city,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color fg, String? note, Color noteColor) = switch (status) {
      StepStatus.done => (AppColors.emerald50, AppColors.emerald100, AppColors.emerald600, 'DONE', AppColors.emerald500),
      StepStatus.current => (AppColors.indigo600, AppColors.indigo600, Colors.white, 'CURRENT', Colors.white70),
      StepStatus.next => (AppColors.orange500, AppColors.orange500, Colors.white, 'TAP TO UPDATE', Colors.white),
      StepStatus.later => (AppColors.slate50, AppColors.slate100, AppColors.slate300, null, AppColors.slate300),
    };
    final tappable = status == StepStatus.next && enabled;

    return Opacity(
      opacity: status == StepStatus.later ? 0.7 : 1,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        elevation: status == StepStatus.next || status == StepStatus.current ? 3 : 0,
        shadowColor: status == StepStatus.next ? AppColors.orange100 : AppColors.indigo100,
        child: InkWell(
          onTap: tappable ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
                else
                  Icon(status == StepStatus.done ? Icons.check_circle_outline : stepIcon(step.id), size: 18, color: fg),
                const SizedBox(height: 6),
                Text(step.label.toUpperCase(), textAlign: TextAlign.center, style: AppText.label(size: 10.5, color: fg, spacing: 1.2)),
                if (city != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    city!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(size: 10.5, color: fg.withValues(alpha: 0.75)),
                  ),
                ],
                if (note != null) ...[
                  const SizedBox(height: 3),
                  Text(note, style: AppText.label(size: 8.5, color: noteColor, spacing: 1.4)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The single entry that replaces the step buttons once the last drop is
/// offloaded. The driver has nothing to tap; it follows what ops do on the web.
class TripStatusCard extends StatelessWidget {
  final Trip trip;
  final Trip? nextJob;

  const TripStatusCard({super.key, required this.trip, this.nextJob});

  @override
  Widget build(BuildContext context) {
    final copy = statusCardCopy(trip, nextJob: nextJob);
    final offloaded = tripStage(trip) == TripStage.offloaded;
    final bg = offloaded ? AppColors.emerald50 : AppColors.indigo50;
    final border = offloaded ? AppColors.emerald100 : AppColors.indigo100;
    final accent = offloaded ? AppColors.emerald600 : AppColors.indigo600;
    final icon = switch (tripStage(trip)) {
      TripStage.repositioning => Icons.alt_route_rounded,
      TripStage.returning => Icons.u_turn_left_rounded,
      _ => Icons.task_alt_rounded,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: accent, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(copy.title, style: AppText.display(size: 16, color: AppColors.slate900)),
                if (copy.detail.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(copy.detail, style: AppText.body(size: 13, color: accent, weight: FontWeight.w600)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
