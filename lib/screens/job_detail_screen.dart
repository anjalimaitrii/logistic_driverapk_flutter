import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/api_service.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';

class JobDetailScreen extends StatefulWidget {
  final Trip trip;
  final AuthState authState;

  const JobDetailScreen({
    super.key,
    required this.trip,
    required this.authState,
  });

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    widget.authState.addListener(_onAuthStateChanged);
  }

  @override
  void dispose() {
    widget.authState.removeListener(_onAuthStateChanged);
    super.dispose();
  }

  void _onAuthStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  String formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      final date = DateTime.parse(dateStr);
      final months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return "${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]}";
    } catch (_) {
      return dateStr;
    }
  }

  Future<void> _handleStatusUpdate(String statusId, String label) async {
    if (_isUpdating) return;

    if (statusId.toLowerCase().startsWith('offloading')) {
      _showOffloadingModal(context, statusId, label);
      return;
    }

    bool? confirm = await showDialog<bool>(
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
                  decoration: BoxDecoration(
                    color: AppColors.teal.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.navigation_rounded, color: AppColors.tealDeep, size: 36),
                ),
                const SizedBox(height: 16),
                Text(
                  label,
                  style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.asphalt),
                ),
                const SizedBox(height: 8),
                Text(
                  'Mark trip status as "$label"?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.asphalt.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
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
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          foregroundColor: AppColors.asphalt,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                        child: Text('Confirm', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirm == true) {
      setState(() {
        _isUpdating = true;
      });

      final success =
          await widget.authState.updateTripStatus(widget.trip.id, statusId);

      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
        // Trip finished — leave the detail screen so the driver lands back
        // on the home list (now showing no active job) instead of sitting
        // on a completed trip.
        if (success && statusId.toLowerCase() == 'completed') {
          Navigator.pop(context);
        }
      }
    }
  }

  void _showOffloadingModal(BuildContext context, String statusId, String label) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        List<String> deliveryOrders = [""];
        List<Map<String, dynamic>> damages = [{"quantity": "", "amount": ""}];
        List<XFile> selectedImages = [];
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 24,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.arrow_downward, color: AppColors.tealDeep, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cargo Offloading Receipt',
                              style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.asphalt),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Active Job',
                              style: GoogleFonts.jetBrainsMono(fontSize: 11, color: AppColors.asphalt.withValues(alpha: 0.4), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DELIVERY ORDERS',
                          style: GoogleFonts.jetBrainsMono(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.asphalt.withValues(alpha: 0.4), letterSpacing: 1.0),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              deliveryOrders.add("");
                            });
                          },
                          child: Text('+ Add', style: GoogleFonts.dmSans(color: AppColors.tealDeep, fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                      ],
                    ),
                    ...List.generate(deliveryOrders.length, (index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'DO #${index + 1}',
                                  hintStyle: GoogleFonts.dmSans(color: AppColors.asphalt.withValues(alpha: 0.28), fontSize: 13),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: AppColors.asphalt.withValues(alpha: 0.10)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: AppColors.asphalt.withValues(alpha: 0.10)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
                                  ),
                                ),
                                style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.asphalt),
                                onChanged: (val) => deliveryOrders[index] = val,
                              ),
                            ),
                            if (deliveryOrders.length > 1) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.close, color: AppColors.warn, size: 18),
                                onPressed: () {
                                  setModalState(() {
                                    deliveryOrders.removeAt(index);
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DAMAGES',
                          style: GoogleFonts.jetBrainsMono(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.warn, letterSpacing: 1.0),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              damages.add({"quantity": "", "amount": ""});
                            });
                          },
                          child: Text('+ Add', style: GoogleFonts.dmSans(color: AppColors.warn, fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                      ],
                    ),
                    ...List.generate(damages.length, (index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Qty (e.g. 2 bags)',
                                  hintStyle: GoogleFonts.dmSans(color: AppColors.asphalt.withValues(alpha: 0.28), fontSize: 13),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: AppColors.asphalt.withValues(alpha: 0.10)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: AppColors.asphalt.withValues(alpha: 0.10)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
                                  ),
                                ),
                                style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.asphalt),
                                onChanged: (val) => damages[index]["quantity"] = val,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Value (e.g. 5000)',
                                  hintStyle: GoogleFonts.dmSans(color: AppColors.asphalt.withValues(alpha: 0.28), fontSize: 13),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: AppColors.asphalt.withValues(alpha: 0.10)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(color: AppColors.asphalt.withValues(alpha: 0.10)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
                                  ),
                                ),
                                style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.asphalt),
                                keyboardType: TextInputType.number,
                                onChanged: (val) => damages[index]["amount"] = val,
                              ),
                            ),
                            if (damages.length > 1) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.close, color: AppColors.warn, size: 18),
                                onPressed: () {
                                  setModalState(() {
                                    damages.removeAt(index);
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    Text(
                      'PHOTOS / DOCUMENT ATTACHMENTS',
                      style: GoogleFonts.jetBrainsMono(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.asphalt.withValues(alpha: 0.4), letterSpacing: 1.0),
                    ),
                    const SizedBox(height: 10),
                    if (selectedImages.isNotEmpty) ...[
                      SizedBox(
                        height: 80,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: selectedImages.length,
                          itemBuilder: (context, idx) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: kIsWeb
                                        ? Image.network(
                                            selectedImages[idx].path,
                                            width: 80,
                                            height: 80,
                                            fit: BoxFit.cover,
                                          )
                                        : Image.file(
                                            File(selectedImages[idx].path),
                                            width: 80,
                                            height: 80,
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                  Positioned(
                                    right: 4,
                                    top: 4,
                                    child: GestureDetector(
                                      onTap: () {
                                        setModalState(() {
                                          selectedImages.removeAt(idx);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: AppColors.warn,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.close, color: Colors.white, size: 12),
                                      ),
                                    ),
                                  )
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    OutlinedButton.icon(
                      onPressed: () async {
                        final ImagePicker picker = ImagePicker();
                        final XFile? image = await showDialog<XFile?>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Select Source', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.camera_alt),
                                  title: const Text('Camera'),
                                  onTap: () async {
                                    final img = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
                                    Navigator.pop(ctx, img);
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.photo_library),
                                  title: const Text('Gallery'),
                                  onTap: () async {
                                    final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
                                    Navigator.pop(ctx, img);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                        if (image != null) {
                          setModalState(() {
                            selectedImages.add(image);
                          });
                        }
                      },
                      icon: const Icon(Icons.add_a_photo, size: 16),
                      label: const Text('Add Photo / Receipt', style: TextStyle(fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.asphalt.withValues(alpha: 0.6),
                        side: BorderSide(color: AppColors.asphalt.withValues(alpha: 0.18)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: isSubmitting ? null : () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.asphalt.withValues(alpha: 0.5),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text('Cancel', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    setModalState(() {
                                      isSubmitting = true;
                                    });

                                    try {
                                      final attachments = await ApiService.instance.uploadFiles(selectedImages);
                                      final filteredDOs = deliveryOrders.where((d) => d.trim().isNotEmpty).toList();
                                      final filteredDamages = damages
                                          .where((d) => d["quantity"]!.trim().isNotEmpty)
                                          .map((d) => {
                                                "quantity": d["quantity"]!,
                                                "amount": double.tryParse(d["amount"] ?? "0") ?? 0.0,
                                              })
                                          .toList();

                                      final success = await widget.authState.updateTripStatus(
                                        widget.trip.id,
                                        statusId,
                                        extra: {
                                          "deliveryOrders": filteredDOs,
                                          "damages": filteredDamages,
                                          "attachments": attachments,
                                        },
                                      );

                                      if (success && context.mounted) {
                                        Navigator.pop(context);
                                      } else {
                                        throw Exception('Update failed');
                                      }
                                    } catch (e) {
                                      setModalState(() {
                                        isSubmitting = false;
                                      });
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed to submit offloading: $e')),
                                        );
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.teal,
                              foregroundColor: AppColors.asphalt,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              elevation: 0,
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: AppColors.asphalt, strokeWidth: 2),
                                  )
                                : Text('Confirm', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Find latest trip state from the provider to keep it in sync
    final trips = widget.authState.trips;
    final currentTrip = trips.firstWhere(
      (t) => t.id == widget.trip.id,
      orElse: () => widget.trip,
    );

    // Expand the flow to one Loading+Departed per pickup and one
    // Reached+Offload per dropoff so multi-stop trips show every leg.
    final List<TripStep> flow = buildTripFlow(currentTrip);

    final String currentStatus = currentTrip.tripStatus.toLowerCase();
    final int currentIdx = flow.indexWhere(
      (step) => step.id == currentStatus,
    );

    // Build the grid of step controls (done/current pairs share a row; the
    // active + next steps each get their own full-width row so they read
    // as the two things that actually matter right now).
    List<Widget> rows = [];
    int i = 0;
    while (i < flow.length) {
      final step = flow[i];
      final stepState = _getStepState(i, currentIdx);

      if (stepState == StepProgressState.active ||
          stepState == StepProgressState.next) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: _buildStatusBtn(step, i, stepState),
          ),
        );
        i++;
      } else {
        if (i + 1 < flow.length) {
          final nextStep = flow[i + 1];
          final nextState = _getStepState(i + 1, currentIdx);

          if (nextState != StepProgressState.active &&
              nextState != StepProgressState.next) {
            rows.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Row(
                  children: [
                    Expanded(child: _buildStatusBtn(step, i, stepState)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildStatusBtn(nextStep, i + 1, nextState)),
                  ],
                ),
              ),
            );
            i += 2;
            continue;
          }
        }
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: _buildStatusBtn(step, i, stepState),
          ),
        );
        i++;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.asphalt,
      appBar: AppBar(
        backgroundColor: AppColors.asphalt,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Trip Details',
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, color: AppColors.paper, fontSize: 16),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.teal),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => widget.authState.fetchTrips(),
        color: AppColors.tealDeep,
        backgroundColor: AppColors.paper,
        child: Scrollbar(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            // Extra bottom padding (plus the system nav-bar inset) so the last
            // control isn't flush against the screen edge.
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              32 + MediaQuery.of(context).padding.bottom,
            ),
            children: [
            // Details Card
            Container(
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(16.0),
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TRIP DETAILS',
                        style: GoogleFonts.jetBrainsMono(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.asphalt.withValues(alpha: 0.4), letterSpacing: 1.2),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: currentStatus == 'completed' ? AppColors.tealDeep : AppColors.teal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          currentStatus.toUpperCase(),
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            color: currentStatus == 'completed' ? Colors.white : AppColors.tealDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    Icons.location_on,
                    'Route',
                    '${currentTrip.pickupLocations.isNotEmpty ? currentTrip.pickupLocations.first.city : "—"} → ${currentTrip.dropoffLocations.isNotEmpty ? currentTrip.dropoffLocations.last.city : "—"}',
                  ),
                  _buildDetailRow(
                    Icons.local_shipping,
                    'Cargo',
                    '${currentTrip.cargoDetails.commodity}${currentTrip.cargoDetails.weightLabel.isNotEmpty ? ' (${currentTrip.cargoDetails.weightLabel})' : ''}',
                  ),
                  _buildDetailRow(
                    Icons.calendar_today,
                    'Loading Date',
                    formatDate(currentTrip.cargoDetails.loadingDate),
                  ),
                ],
              ),
            ),

            // Full addresses for every pickup/dropoff so the driver knows
            // exactly where each labelled stop is.
            _buildStopsCard(currentTrip),

            // Controls Title
            Container(
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(16.0),
              margin: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.bolt_rounded, color: AppColors.tealDeep, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UPDATE STATUS',
                          style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.asphalt, letterSpacing: 0.3),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ACTIVE CONTROLS',
                          style: GoogleFonts.jetBrainsMono(fontSize: 9, fontWeight: FontWeight.w600, color: AppColors.asphalt.withValues(alpha: 0.35), letterSpacing: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            ...rows,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStopsCard(Trip trip) {
    final pickups = trip.pickupLocations;
    final dropoffs = trip.dropoffLocations;
    String label(int i) => String.fromCharCode(65 + i); // A, B, C…

    final List<Widget> stops = [];
    for (var i = 0; i < pickups.length; i++) {
      stops.add(_buildStopRow('PICKUP ${label(i)}', pickups[i], true));
    }
    for (var i = 0; i < dropoffs.length; i++) {
      stops.add(
        _buildStopRow('DROPOFF ${label(pickups.length + i)}', dropoffs[i], false),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ROUTE STOPS',
            style: GoogleFonts.jetBrainsMono(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.asphalt.withValues(alpha: 0.4),
              letterSpacing: 1.2,
            ),
          ),
          ...stops,
        ],
      ),
    );
  }

  Widget _buildStopRow(String tag, Location loc, bool isPickup) {
    final contact = [loc.contactPerson, loc.contactNumber]
        .where((s) => s.trim().isNotEmpty)
        .join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              isPickup ? Icons.arrow_upward_rounded : Icons.flag_rounded,
              size: 18,
              color: AppColors.tealDeep,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tag,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tealDeep,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  loc.fullAddress,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.asphalt,
                    height: 1.3,
                  ),
                ),
                if (contact.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.person_outline,
                          size: 13, color: AppColors.asphalt.withValues(alpha: 0.4)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          contact,
                          style: GoogleFonts.dmSans(
                            fontSize: 11.5,
                            color: AppColors.asphalt.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.asphalt.withValues(alpha: 0.35)),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: AppColors.asphalt.withValues(alpha: 0.5), fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, color: AppColors.asphalt, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBtn(TripStep step, int idx, StepProgressState state) {
    final isDone = state == StepProgressState.done;
    final isActive = state == StepProgressState.active;
    final isNext = state == StepProgressState.next;

    // One accent family throughout — teal — differentiated by fill weight,
    // not by hue, so "done / current / next" reads as one continuum.
    Color bgColor = Colors.white;
    Color borderColor = AppColors.asphalt.withValues(alpha: 0.10);
    Color contentColor = AppColors.asphalt.withValues(alpha: 0.35);
    Color subColor = AppColors.asphalt.withValues(alpha: 0.22);

    if (isDone) {
      bgColor = AppColors.teal.withValues(alpha: 0.10);
      borderColor = AppColors.teal.withValues(alpha: 0.35);
      contentColor = AppColors.tealDeep;
      subColor = AppColors.tealDeep.withValues(alpha: 0.6);
    } else if (isActive) {
      bgColor = AppColors.asphaltPanel;
      borderColor = AppColors.asphaltPanel;
      contentColor = AppColors.teal;
      subColor = AppColors.paper.withValues(alpha: 0.5);
    } else if (isNext) {
      bgColor = AppColors.teal;
      borderColor = AppColors.teal;
      contentColor = AppColors.asphalt;
      subColor = AppColors.asphalt.withValues(alpha: 0.6);
    }

    String leadIcon = "○";
    String footerText = "—";
    if (isDone) {
      leadIcon = "✓";
      footerText = "DONE";
    } else if (isActive) {
      leadIcon = "●";
      footerText = "CURRENT";
    } else if (isNext) {
      leadIcon = "↻";
      footerText = "TAP TO UPDATE";
    }

    return SizedBox(
      height: 80,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: (isNext && !_isUpdating)
              ? () => _handleStatusUpdate(step.id, step.label)
              : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            alignment: Alignment.center,
            child: _isUpdating && isNext
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(color: contentColor, strokeWidth: 2),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            leadIcon,
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: contentColor),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            step.label.toUpperCase(),
                            style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w800, color: contentColor, letterSpacing: 0.8),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        footerText,
                        style: GoogleFonts.jetBrainsMono(fontSize: 8, fontWeight: FontWeight.w600, color: subColor, letterSpacing: 0.4),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  StepProgressState _getStepState(int idx, int currentIdx) {
    if (idx < currentIdx) return StepProgressState.done;
    if (idx == currentIdx) return StepProgressState.active;
    if (idx == currentIdx + 1) return StepProgressState.next;
    return StepProgressState.future;
  }
}

enum StepProgressState { done, active, next, future }
