import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/api_service.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';

final List<Map<String, String>> statusFlow = [
  {'id': 'started', 'label': 'Trip Start'},
  {'id': 'loading', 'label': 'Loading'},
  {'id': 'departed', 'label': 'Departed'},
  {'id': 'reached', 'label': 'Reached'},
  {'id': 'offloading', 'label': 'Offloading'},
  {'id': 'returning', 'label': 'Returning'},
  {'id': 'completed', 'label': 'Completed'},
];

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
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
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
                  child: const Icon(
                    Icons.info_outline,
                    color: Color(0xFFEF4444),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Mark trip status as "$label"?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF64748B),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF97316),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Confirm',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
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

      await widget.authState.updateTripStatus(widget.trip.id, statusId);

      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  void _showOffloadingModal(BuildContext context, String statusId, String label) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                            color: const Color(0xFFFFEDD5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.arrow_downward, color: Color(0xFFEA580C), size: 24),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cargo Offloading Receipt',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Active Job',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF94A3B8),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'DELIVERY ORDERS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF94A3B8),
                            letterSpacing: 1.0,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              deliveryOrders.add("");
                            });
                          },
                          child: const Text('+ Add', style: TextStyle(color: Color(0xFFF97316), fontWeight: FontWeight.w700, fontSize: 12)),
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
                                  hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                ),
                                style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                                onChanged: (val) => deliveryOrders[index] = val,
                              ),
                            ),
                            if (deliveryOrders.length > 1) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.redAccent, size: 18),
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
                        const Text(
                          'DAMAGES',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFEF4444),
                            letterSpacing: 1.0,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              damages.add({"quantity": "", "amount": ""});
                            });
                          },
                          child: const Text('+ Add', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w700, fontSize: 12)),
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
                                  hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                ),
                                style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                                onChanged: (val) => damages[index]["quantity"] = val,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                decoration: InputDecoration(
                                  hintText: 'Value (e.g. 5000)',
                                  hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                ),
                                style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                                keyboardType: TextInputType.number,
                                onChanged: (val) => damages[index]["amount"] = val,
                              ),
                            ),
                            if (damages.length > 1) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.redAccent, size: 18),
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
                    const Text(
                      'PHOTOS / DOCUMENT ATTACHMENTS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF94A3B8),
                        letterSpacing: 1.0,
                      ),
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
                                          color: Colors.redAccent,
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
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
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
                              foregroundColor: const Color(0xFF64748B),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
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
                              backgroundColor: const Color(0xFFF97316),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              elevation: 0,
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Text('Confirm', style: TextStyle(fontWeight: FontWeight.w700)),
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

    final String currentStatus = currentTrip.tripStatus.toLowerCase();
    final int currentIdx = statusFlow.indexWhere(
      (step) => step['id'] == currentStatus,
    );

    // Build the grid of step controls (Matching RN 7-button layout logic)
    List<Widget> rows = [];
    int i = 0;
    while (i < statusFlow.length) {
      final step = statusFlow[i];
      final stepState = _getStepState(i, currentIdx);

      if (stepState == StepProgressState.active ||
          stepState == StepProgressState.next) {
        // Full width row
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: _buildStatusBtn(step, i, stepState),
          ),
        );
        i++;
      } else {
        // Look ahead for another step that is also done or future to pair them
        if (i + 1 < statusFlow.length) {
          final nextStep = statusFlow[i + 1];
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
                    Expanded(
                      child: _buildStatusBtn(nextStep, i + 1, nextState),
                    ),
                  ],
                ),
              ),
            );
            i += 2;
            continue;
          }
        }
        // Single fallback row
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
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Trip Details',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
            fontSize: 16,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF94A3B8)),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: const Color(0xFFE2E8F0), height: 1.0),
        ),
      ),
      body: Scrollbar(
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // Details Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              padding: const EdgeInsets.all(16.0),
              margin: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'TRIP DETAILS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF94A3B8),
                          letterSpacing: 1.2,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: currentStatus == 'completed'
                              ? const Color(0xFFF0FDF4)
                              : const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          currentStatus.toUpperCase(),
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: currentStatus == 'completed'
                                ? const Color(0xFF16A34A)
                                : const Color(0xFF4F46E5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    Icons.location_on,
                    'Route',
                    '${currentTrip.pickupLocations[0].city} ➜ ${currentTrip.dropoffLocations[0].city}',
                  ),
                  _buildDetailRow(
                    Icons.local_shipping,
                    'Cargo',
                    '${currentTrip.cargoDetails.commodity} (${currentTrip.cargoDetails.weight})',
                  ),
                  _buildDetailRow(
                    Icons.calendar_today,
                    'Loading Date',
                    formatDate(currentTrip.cargoDetails.loadingDate),
                  ),
                ],
              ),
            ),

            // Controls Title
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              padding: const EdgeInsets.all(16.0),
              margin: const EdgeInsets.only(bottom: 16),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Text('⚡', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'UPDATE STATUS',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'ACTIVE CONTROLS',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF94A3B8),
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 7 Buttons List
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF94A3B8)),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: isHighlight
                    ? const Color(0xFFF97316)
                    : const Color(0xFF0F172A),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBtn(
    Map<String, String> step,
    int idx,
    StepProgressState state,
  ) {
    final isDone = state == StepProgressState.done;
    final isActive = state == StepProgressState.active;
    final isNext = state == StepProgressState.next;

    Color bgColor = Colors.white;
    Color borderColor = const Color(0xFFE2E8F0);
    Color contentColor = const Color(0xFF94A3B8);
    Color subColor = const Color(0xFFCBD5E1);

    if (isDone) {
      bgColor = const Color(0xFFF0FDF4);
      borderColor = const Color(0xFFBBF7D0);
      contentColor = const Color(0xFF16A34A);
      subColor = const Color(0xFF86EFAC);
    } else if (isActive) {
      bgColor = const Color(0xFF4F46E5);
      borderColor = const Color(0xFF4F46E5);
      contentColor = Colors.white;
      subColor = const Color(0xFFC7D2FE);
    } else if (isNext) {
      bgColor = const Color(0xFFF97316);
      borderColor = const Color(0xFFF97316);
      contentColor = Colors.white;
      subColor = const Color(0xFFFED7AA);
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
              ? () => _handleStatusUpdate(step['id']!, step['label']!)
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
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            leadIcon,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: contentColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            step['label']!.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: contentColor,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        footerText,
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          color: subColor,
                          letterSpacing: 0.5,
                        ),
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
