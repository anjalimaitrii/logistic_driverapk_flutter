import 'dart:io';
import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/auth_state.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';
import 'package:logistic_driverapk_flutter/theme/app_text.dart';

/// The damage rows as the API takes them, or why they can't be sent. Empty
/// rows are skipped; a blank amount stays empty (as on the web), not 0; an
/// amount with no quantity is an error rather than being dropped unseen.
({List<Map<String, dynamic>> damages, String? error}) damagesFromRows(List<(String, String)> rows) {
  final damages = <Map<String, dynamic>>[];
  for (final (rawQty, rawAmount) in rows) {
    final qty = rawQty.trim();
    final amountText = rawAmount.trim().replaceAll(',', '');
    if (qty.isEmpty && amountText.isEmpty) continue;
    if (qty.isEmpty) {
      return (damages: const <Map<String, dynamic>>[], error: 'Enter the quantity for each damage that has an amount.');
    }
    double? amount;
    if (amountText.isNotEmpty) {
      amount = double.tryParse(amountText);
      if (amount == null || !amount.isFinite || amount < 0) {
        return (damages: const <Map<String, dynamic>>[], error: 'Damage amount must be a number.');
      }
    }
    damages.add({'quantity': qty, 'amount': amount});
  }
  return (damages: damages, error: null);
}

/// The "Cargo Offloading Receipt" — same fields and payload as the web panel's
/// receipt at the last drop: POD numbers (required here), damages, attachments.
Future<void> showOffloadingSheet(
  BuildContext context, {
  required Trip trip,
  required String statusId,
  required AuthState authState,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OffloadingSheet(trip: trip, statusId: statusId, authState: authState),
  );
}

enum _Source { scan, photo, gallery }

class _OffloadingSheet extends StatefulWidget {
  final Trip trip;
  final String statusId;
  final AuthState authState;

  const _OffloadingSheet({required this.trip, required this.statusId, required this.authState});

  @override
  State<_OffloadingSheet> createState() => _OffloadingSheetState();
}

class _OffloadingSheetState extends State<_OffloadingSheet> {
  final List<TextEditingController> _pods = [TextEditingController()];
  final List<(TextEditingController, TextEditingController)> _damages = [
    (TextEditingController(), TextEditingController()),
  ];
  final List<XFile> _files = [];
  bool _submitting = false;
  String? _podError;
  String? _attachError;
  String? _error;

  @override
  void dispose() {
    for (final c in _pods) {
      c.dispose();
    }
    for (final (qty, amount) in _damages) {
      qty.dispose();
      amount.dispose();
    }
    super.dispose();
  }

  Future<void> _add(_Source source) async {
    setState(() => _attachError = null);
    try {
      final List<XFile> picked;
      switch (source) {
        case _Source.scan:
          // ML Kit (Android) / VisionKit (iOS): edge detection, crop,
          // perspective fix and clean-up filters — the CamScanner result.
          final result = await CunningDocumentScanner.scanDocuments(
            scannerSource: ScannerSource.cameraAndGallery,
            androidScannerMode: AndroidScannerMode.full,
            output: ScanOutput.images,
            noOfPages: 10,
          );
          picked = [for (final path in result?.images ?? const <String>[]) XFile(path)];
        case _Source.photo:
          final image = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
          picked = image == null ? [] : [image];
        case _Source.gallery:
          picked = await ImagePicker().pickMultiImage(imageQuality: 70);
      }
      if (picked.isNotEmpty && mounted) setState(() => _files.addAll(picked));
    } on CunningDocumentScannerException catch (e) {
      if (!mounted) return;
      setState(() => _attachError = e.code == 'permission_denied'
          ? 'Camera permission is needed to scan. Allow it in phone Settings.'
          : 'Could not scan: ${e.message}');
    } catch (e) {
      if (mounted) setState(() => _attachError = 'Could not add the file: $e');
    }
  }

  Future<void> _submit() async {
    final pods = _pods.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
    if (pods.isEmpty) {
      setState(() => _podError = 'Enter at least one POD number.');
      return;
    }
    final rows = damagesFromRows([for (final (qty, amount) in _damages) (qty.text, amount.text)]);
    if (rows.error != null) {
      setState(() {
        _podError = null;
        _error = rows.error;
      });
      return;
    }
    final damages = rows.damages;
    setState(() {
      _submitting = true;
      _podError = null;
      _error = null;
    });

    final error = await widget.authState.submitOffloading(
      widget.trip.id,
      widget.statusId,
      deliveryOrders: pods,
      damages: damages,
      files: List.of(_files),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final driver = widget.authState.driver?.name ?? 'Driver';
    final truck = widget.trip.truckNumber.isEmpty ? 'N/A' : widget.trip.truckNumber;

    return PopScope(
      canPop: !_submitting,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(driver, truck),
                const Divider(height: 1, color: AppColors.slate100),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _podSection(),
                        const SizedBox(height: 22),
                        _damageSection(),
                        const SizedBox(height: 22),
                        _attachmentSection(),
                        if (_error != null) ...[
                          const SizedBox(height: 18),
                          _errorBox(_error!),
                        ],
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.slate100),
                _footer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(String driver, String truck) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.orange50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.orange100),
            ),
            child: const Icon(Icons.arrow_circle_down_outlined, color: AppColors.orange600, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cargo Offloading Receipt', style: AppText.display(size: 15.5)),
                const SizedBox(height: 2),
                Text('$driver · $truck', style: AppText.body(size: 12, color: AppColors.slate400)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, {Color color = AppColors.slate400, bool required = false, VoidCallback? onAdd}) {
    return Row(
      children: [
        Text(text.toUpperCase(), style: AppText.label(color: color)),
        if (required) Text(' *', style: AppText.label(color: AppColors.rose500)),
        const Spacer(),
        if (onAdd != null)
          TextButton(
            onPressed: _submitting ? null : onAdd,
            style: TextButton.styleFrom(
              foregroundColor: color == AppColors.slate400 ? AppColors.primary : color,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
            ),
            child: Text('+ ADD', style: AppText.label(size: 10, color: color == AppColors.slate400 ? AppColors.primary : color)),
          ),
      ],
    );
  }

  InputDecoration _field(String hint, {Color fill = AppColors.slate50, Color border = AppColors.slate100}) {
    OutlineInputBorder outline(Color c) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c));
    return InputDecoration(
      hintText: hint,
      hintStyle: AppText.body(size: 13, color: AppColors.slate300),
      filled: true,
      fillColor: fill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      enabledBorder: outline(border),
      focusedBorder: outline(AppColors.slate300),
      disabledBorder: outline(border),
    );
  }

  Widget _removeButton(VoidCallback onPressed) => IconButton(
        onPressed: _submitting ? null : onPressed,
        icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.slate400),
        visualDensity: VisualDensity.compact,
      );

  Widget _podSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('POD Numbers', required: true, onAdd: () => setState(() => _pods.add(TextEditingController()))),
        for (var i = 0; i < _pods.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pods[i],
                    enabled: !_submitting,
                    textInputAction: TextInputAction.next,
                    style: AppText.body(size: 13.5),
                    decoration: _field('POD #${i + 1}'),
                    onChanged: (_) {
                      if (_podError != null) setState(() => _podError = null);
                    },
                  ),
                ),
                if (_pods.length > 1)
                  _removeButton(() => setState(() => _pods.removeAt(i).dispose())),
              ],
            ),
          ),
        if (_podError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: Text(_podError!, style: AppText.body(size: 12, color: AppColors.rose500, weight: FontWeight.w600)),
          ),
      ],
    );
  }

  Widget _damageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          'Damages',
          color: AppColors.rose500,
          onAdd: () => setState(() => _damages.add((TextEditingController(), TextEditingController()))),
        ),
        for (var i = 0; i < _damages.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _damages[i].$1,
                    enabled: !_submitting,
                    style: AppText.body(size: 13.5),
                    decoration: _field('Qty with units (e.g. 2 bags)', fill: AppColors.rose50, border: AppColors.rose100),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 96,
                  child: TextField(
                    controller: _damages[i].$2,
                    enabled: !_submitting,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: AppText.body(size: 13.5),
                    decoration: _field('Amount', fill: AppColors.rose50, border: AppColors.rose100),
                  ),
                ),
                if (_damages.length > 1)
                  _removeButton(() => setState(() {
                        final (qty, amount) = _damages.removeAt(i);
                        qty.dispose();
                        amount.dispose();
                      })),
              ],
            ),
          ),
      ],
    );
  }

  Widget _attachmentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('Offloading Attachments'),
        const SizedBox(height: 10),
        if (_files.isNotEmpty) ...[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _files.length; i++) _thumbnail(i),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              flex: 5,
              child: FilledButton.icon(
                onPressed: _submitting ? null : () => _add(_Source.scan),
                icon: const Icon(Icons.document_scanner_outlined, size: 18),
                label: Text('Scan document', style: AppText.body(size: 12.5, weight: FontWeight.w700, color: Colors.white)),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.slate900,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(flex: 3, child: _outlined(Icons.photo_camera_outlined, 'Photo', () => _add(_Source.photo))),
            const SizedBox(width: 8),
            Expanded(flex: 3, child: _outlined(Icons.photo_library_outlined, 'Gallery', () => _add(_Source.gallery))),
          ],
        ),
        if (_attachError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_attachError!, style: AppText.body(size: 12, color: AppColors.rose500, weight: FontWeight.w600)),
          ),
      ],
    );
  }

  Widget _outlined(IconData icon, String text, VoidCallback onPressed) => OutlinedButton.icon(
        onPressed: _submitting ? null : onPressed,
        icon: Icon(icon, size: 17),
        label: Text(text, style: AppText.body(size: 12, weight: FontWeight.w700, color: AppColors.slate700)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.slate700,
          side: const BorderSide(color: AppColors.slate200),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  Widget _thumbnail(int i) {
    final path = _files[i].path;
    final image = kIsWeb
        ? Image.network(path, fit: BoxFit.cover)
        : Image.file(File(path), fit: BoxFit.cover, cacheWidth: 200);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 74, height: 74, child: image),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: GestureDetector(
            onTap: _submitting ? null : () => setState(() => _files.removeAt(i)),
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(color: AppColors.slate900, shape: BoxShape.circle),
              child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _errorBox(String message) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.red50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.red100),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.red600),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: AppText.body(size: 12.5, color: AppColors.red600, weight: FontWeight.w600))),
          ],
        ),
      );

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _submitting ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.slate500,
                side: const BorderSide(color: AppColors.slate100),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('CANCEL', style: AppText.label(size: 11.5, color: AppColors.slate500, spacing: 1.4)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.orange500,
                disabledBackgroundColor: AppColors.orange500.withValues(alpha: 0.6),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _submitting
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                        const SizedBox(width: 10),
                        Text('SUBMITTING…', style: AppText.label(size: 11.5, color: Colors.white, spacing: 1.4)),
                      ],
                    )
                  : Text('SUBMIT OFFLOADING', style: AppText.label(size: 11.5, color: Colors.white, spacing: 1.4)),
            ),
          ),
        ],
      ),
    );
  }
}
