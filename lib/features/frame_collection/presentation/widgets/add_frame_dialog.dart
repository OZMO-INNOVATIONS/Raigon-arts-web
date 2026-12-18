import 'dart:typed_data';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:remixicon/remixicon.dart';
import 'package:raigon_art/core/theme/app_colors.dart';
import 'package:raigon_art/core/theme/app_palette.dart';
import 'package:raigon_art/core/widgets/app_snackbar.dart';
import 'package:raigon_art/features/frame_collection/models/frame_item.dart';
import 'package:raigon_art/features/frame_collection/providers/frame_collection_provider.dart';

Future<FrameItem?> showAddFrameDialog(BuildContext context) {
  return showDialog<FrameItem>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    builder: (_) => const _AddFrameDialog(),
  );
}

Future<FrameItem?> showEditFrameDialog(BuildContext context, FrameItem item) {
  return showDialog<FrameItem>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    builder: (_) => _AddFrameDialog(initialItem: item),
  );
}

class _AddFrameDialog extends StatefulWidget {
  const _AddFrameDialog({this.initialItem});

  final FrameItem? initialItem;

  @override
  State<_AddFrameDialog> createState() => _AddFrameDialogState();
}

class _AddFrameDialogState extends State<_AddFrameDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _specsCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _mrpCtrl;

  late FrameCategory _category;
  late FrameTheme _theme;
  late FrameStatus _status;
  late List<FrameHighlight> _highlights;
  late List<FrameFinish> _finishes;

  Uint8List? _imageBytes;
  String? _imageUrl;
  String? _svgMarkup;
  bool _isSampleImage = false;
  bool _imageRemoved = false;
  bool _dragging = false;
  String? _nameError;
  String? _priceError;

  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameCtrl = TextEditingController(text: item?.name ?? '');
    _specsCtrl = TextEditingController(text: item?.materialSpecs ?? '');
    // New frame: price fields start empty and show grey hints (2450 / 2990).
    _priceCtrl = TextEditingController(
      text: item != null ? item.sellingPrice.toString() : '',
    );
    _mrpCtrl = TextEditingController(
      text: item?.oldMrp != null ? item!.oldMrp.toString() : '',
    );
    _category = item?.category ?? FrameCategory.photoFrames;
    _theme = item?.theme ?? FrameTheme.hindu;
    _status = item?.status ?? FrameStatus.published;
    _highlights = item != null
        ? List.of(item.highlights)
        : [FrameHighlight.isNew];
    _finishes = item != null ? List.of(item.finishes) : [FrameFinish.gold];
    _imageBytes = item?.imageBytes;
    _imageUrl = item?.imageUrl;
    _svgMarkup = item?.svgMarkup;
    _isSampleImage = item?.isSampleImage ?? false;
    _imageRemoved = false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _specsCtrl.dispose();
    _priceCtrl.dispose();
    _mrpCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final bytes = await files.first.readAsBytes();
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _isSampleImage = false;
      _imageRemoved = false;
    });
  }

  void _useSample() {
    setState(() {
      _imageBytes = null;
      _imageUrl = null;
      _svgMarkup = null;
      _isSampleImage = true;
      _imageRemoved = false;
    });
  }

  void _removeImage() {
    setState(() {
      _imageBytes = null;
      _imageUrl = null;
      _svgMarkup = null;
      _isSampleImage = false;
      _imageRemoved = true;
    });
  }

  void _clearForm() {
    setState(() {
      _nameCtrl.clear();
      _specsCtrl.clear();
      _priceCtrl.clear();
      _mrpCtrl.clear();
      _category = FrameCategory.photoFrames;
      _theme = FrameTheme.hindu;
      _status = FrameStatus.published;
      _highlights = [];
      _finishes = [FrameFinish.gold];
      _imageBytes = null;
      _imageUrl = null;
      _svgMarkup = null;
      _isSampleImage = false;
      _imageRemoved = true;
      _nameError = null;
      _priceError = null;
    });
  }

  void _toggleHighlight(FrameHighlight h) {
    setState(() {
      if (_highlights.contains(h)) {
        _highlights.remove(h);
      } else {
        _highlights.add(h);
      }
    });
  }

  void _toggleFinish(FrameFinish f) {
    setState(() {
      if (_finishes.contains(f)) {
        if (_finishes.length > 1) {
          _finishes.remove(f);
        }
      } else {
        _finishes.add(f);
      }
    });
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final price = int.tryParse(_priceCtrl.text.trim().replaceAll(',', ''));
    final mrpText = _mrpCtrl.text.trim().replaceAll(',', '');
    final mrp = mrpText.isEmpty ? null : int.tryParse(mrpText);

    setState(() {
      _nameError = name.isEmpty ? 'Frame name is required' : null;
      _priceError = (price == null || price <= 0) ? 'Enter valid price' : null;
    });

    if (_nameError != null || _priceError != null) return;

    final provider = context.read<FrameCollectionProvider>();
    late final FrameItem saved;
    if (_isEditing) {
      saved = widget.initialItem!.copyWith(
        name: name,
        materialSpecs: _specsCtrl.text.trim(),
        category: _category,
        theme: _theme,
        highlights: _highlights,
        finishes: _finishes,
        sellingPrice: price!,
        oldMrp: mrp,
        clearOldMrp: mrp == null,
        status: _status,
        imageUrl: _imageRemoved ? null : _imageUrl,
        svgMarkup: _imageRemoved ? null : _svgMarkup,
        imageBytes: _imageBytes,
        clearImage: _imageRemoved,
        isSampleImage: _isSampleImage,
      );
      provider.updateFrame(saved);
      AppSnackBar.success(context, 'Updated "${saved.name}".');
    } else {
      saved = provider.addFrame(
        name: name,
        materialSpecs: _specsCtrl.text.trim().isEmpty
            ? 'Custom Finish • UV Glass'
            : _specsCtrl.text.trim(),
        category: _category,
        theme: _theme,
        highlights: _highlights,
        finishes: _finishes,
        sellingPrice: price!,
        oldMrp: mrp,
        status: _status,
        imageBytes: _imageBytes,
        isSampleImage: _isSampleImage,
      );
      AppSnackBar.success(context, 'Added "${saved.name}" to catalog.');
    }

    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final warmCardBg = p.isDark ? p.tableHeaderBg : const Color(0xFFFAF8F2);
    final parsedPrice =
        int.tryParse(_priceCtrl.text.trim().replaceAll(',', '')) ?? 2450;
    final parsedMrp = int.tryParse(_mrpCtrl.text.trim().replaceAll(',', ''));

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180, maxHeight: 760),
        child: Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 36,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RAIGON STUDIO CATALOG',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: p.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 20,
                                color: p.textPrimary,
                              ),
                              children: [
                                TextSpan(
                                  text: _isEditing
                                      ? 'Edit frame & '
                                      : 'Add new frame & ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const TextSpan(
                                  text: 'live preview',
                                  style: TextStyle(
                                    fontFamily: 'Georgia',
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.surface,
                          border: Border.all(color: p.border),
                        ),
                        child: Icon(
                          RemixIcons.close_line,
                          size: 16,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Divider(height: 1, thickness: 1, color: p.border),
              ),
              const SizedBox(height: 18),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 1000;
                      final formPanel = _buildFormPanel(p, warmCardBg);
                      final previewPanel = _buildPreviewPanel(
                        p,
                        warmCardBg,
                        parsedPrice,
                        parsedMrp,
                      );

                      if (isWide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: formPanel),
                            const SizedBox(width: 20),
                            SizedBox(width: 412, child: previewPanel),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          formPanel,
                          const SizedBox(height: 20),
                          previewPanel,
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormPanel(AppPalette p, Color warmCardBg) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: warmCardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final splitCols = constraints.maxWidth >= 540;
          final photoCol = _buildPhotoUploadColumn(p);
          final fieldsCol = _buildFieldsColumn(p);

          if (splitCols) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 220, child: photoCol),
                const SizedBox(width: 20),
                Expanded(child: fieldsCol),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [photoCol, const SizedBox(height: 18), fieldsCol],
          );
        },
      ),
    );
  }

  Widget _buildPhotoUploadColumn(AppPalette p) {
    final hasRemoteUrl = _imageUrl != null && _imageUrl!.startsWith('http');
    final hasSvg = _svgMarkup != null && _svgMarkup!.isNotEmpty;
    final hasImage =
        _imageBytes != null || hasRemoteUrl || hasSvg || _isSampleImage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Frame Photo',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            Text(
              'JPG / PNG',
              style: TextStyle(fontSize: 11, color: p.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropTarget(
          onDragEntered: (_) => setState(() => _dragging = true),
          onDragExited: (_) => setState(() => _dragging = false),
          onDragDone: (details) async {
            setState(() => _dragging = false);
            if (details.files.isEmpty) return;
            final bytes = await details.files.first.readAsBytes();
            if (!mounted) return;
            setState(() {
              _imageBytes = bytes;
              _isSampleImage = false;
              _imageRemoved = false;
            });
          },
          child: InkWell(
            onTap: _pickImage,
            borderRadius: BorderRadius.circular(14),
            child: CustomPaint(
              foregroundPainter: hasImage
                  ? null
                  : _DashedRRectPainter(
                      color: _dragging
                          ? AppColors.gold
                          : p.textMuted.withValues(alpha: 0.45),
                      radius: 14,
                    ),
              child: Container(
                height: 245,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: hasImage
                      ? Border.all(
                          color: _dragging ? AppColors.gold : p.border,
                          width: _dragging ? 1.6 : 1.2,
                        )
                      : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: _imageBytes != null
                    ? Image.memory(_imageBytes!, fit: BoxFit.cover)
                    : hasRemoteUrl
                    ? Image.network(_imageUrl!, fit: BoxFit.cover)
                    : hasSvg
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: SvgPicture.string(
                          _svgMarkup!,
                          fit: BoxFit.contain,
                        ),
                      )
                    : _isSampleImage
                    ? const _SampleArtworkGraphic()
                    : Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: p.chipFill,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                RemixIcons.upload_2_line,
                                size: 18,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Upload Frame Photo',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Drag & drop here or click to browse',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _smallPillBtn(
                p: p,
                label: 'Choose File',
                onTap: _pickImage,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _smallPillBtn(p: p, label: 'Sample', onTap: _useSample),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _smallPillBtn(p: p, label: 'Remove', onTap: _removeImage),
            ),
          ],
        ),
      ],
    );
  }

  Widget _smallPillBtn({
    required AppPalette p,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildFieldsColumn(AppPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _labeledInput(
                p: p,
                label: 'Frame Name *',
                controller: _nameCtrl,
                hint: 'e.g., Resurrection Gold Frame',
                errorText: _nameError,
                highlightFocus: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _labeledInput(
                p: p,
                label: 'Material & Specs',
                controller: _specsCtrl,
                hint: 'e.g., Solid Teak Border • UV Glass',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _labeledInput(
                p: p,
                label: 'Selling Price (₹) *',
                controller: _priceCtrl,
                hint: '2450',
                keyboardType: TextInputType.number,
                errorText: _priceError,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _labeledInput(
                p: p,
                label: 'Old MRP (₹)',
                trailingLabel: 'Optional',
                controller: _mrpCtrl,
                hint: '2990',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _labeledDropdown<FrameStatus>(
                p: p,
                label: 'Visibility / Status',
                value: _status,
                items: FrameStatus.values,
                labelOf: (s) => s.dropdownLabel,
                onChanged: (v) => setState(() => _status = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _labeledDropdown<FrameCategory>(
                p: p,
                label: 'Collection Category',
                value: _category,
                items: FrameCategory.values,
                labelOf: (c) => c.label,
                onChanged: (v) => setState(() => _category = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _labeledDropdown<FrameTheme>(
                p: p,
                label: 'Theme & Religion',
                value: _theme,
                items: FrameTheme.values,
                labelOf: (t) => t.label,
                onChanged: (v) => setState(() => _theme = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Highlights / Badges',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            Text(
              'Select one or more',
              style: TextStyle(fontSize: 11, color: p.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final h in FrameHighlight.values)
              _highlightChip(p, h, _highlights.contains(h)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Frame Finishes',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            Text(
              'Card swatch dots',
              style: TextStyle(fontSize: 11, color: p.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in FrameFinish.values)
              _finishChip(p, f, _finishes.contains(f)),
          ],
        ),
        const SizedBox(height: 14),
        Divider(height: 1, thickness: 1, color: p.border),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              onTap: _clearForm,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  'Clear Form',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ),
            InkWell(
              onTap: _submit,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4DF6D),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF4DF6D).withValues(alpha: 0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  _isEditing ? 'Save Changes' : 'Save Frame to Catalog',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _labeledInput({
    required AppPalette p,
    required String label,
    String? trailingLabel,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    String? errorText,
    bool highlightFocus = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
            ),
            if (trailingLabel != null)
              Text(
                trailingLabel,
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
          ],
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: (_) => setState(() {
            _nameError = null;
            _priceError = null;
          }),
          style: TextStyle(fontSize: 13.5, color: p.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(fontSize: 13, color: p.textMuted),
            filled: true,
            fillColor: p.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            errorText: errorText,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: highlightFocus ? const Color(0xFFD6B85A) : p.border,
                width: highlightFocus ? 1.4 : 1.1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFC6A44C),
                width: 1.6,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppPalette.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppPalette.red, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _labeledDropdown<T>({
    required AppPalette p,
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) labelOf,
    required ValueChanged<T> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 7),
        PopupMenuButton<T>(
          tooltip: '',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 6),
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: p.border),
          ),
          onSelected: onChanged,
          itemBuilder: (_) => [
            for (final item in items)
              PopupMenuItem<T>(
                value: item,
                height: 40,
                child: Text(
                  labelOf(item),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: item == value
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: p.textPrimary,
                  ),
                ),
              ),
          ],
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    labelOf(value),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, color: p.textPrimary),
                  ),
                ),
                Icon(
                  RemixIcons.arrow_down_s_line,
                  size: 16,
                  color: p.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _highlightChip(AppPalette p, FrameHighlight h, bool selected) {
    return InkWell(
      onTap: () => _toggleHighlight(h),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF111111) : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? const Color(0xFF111111) : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: h.fgColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              h.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : p.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _finishChip(AppPalette p, FrameFinish f, bool selected) {
    final selectedBg = p.isDark
        ? AppColors.gold.withValues(alpha: 0.16)
        : const Color(0xFFFBF6E3);
    return InkWell(
      onTap: () => _toggleFinish(f),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? selectedBg : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? const Color(0xFFC6A44C) : p.border,
            width: selected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: f.swatchColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: f == FrameFinish.white
                      ? p.border
                      : Colors.black.withValues(alpha: 0.15),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              f.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewPanel(
    AppPalette p,
    Color warmCardBg,
    int price,
    int? mrp,
  ) {
    final displayName = _nameCtrl.text.trim().isEmpty
        ? 'Resurrection Gold Frame'
        : _nameCtrl.text.trim();

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: warmCardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'REAL-TIME LOOK',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              style: TextStyle(fontSize: 20, color: p.textPrimary),
              children: const [
                TextSpan(
                  text: 'Collection card ',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: 'preview',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Divider(height: 1, thickness: 1, color: p.border),
          const SizedBox(height: 20),
          _CollectionCardPreview(
            name: displayName,
            sellingPrice: price,
            oldMrp: mrp,
            highlights: _highlights,
            finishes: _finishes,
            imageBytes: _imageBytes,
            imageUrl: _imageUrl,
            svgMarkup: _svgMarkup,
            isSampleImage: _isSampleImage,
          ),
        ],
      ),
    );
  }
}

class _CollectionCardPreview extends StatelessWidget {
  const _CollectionCardPreview({
    required this.name,
    required this.sellingPrice,
    this.oldMrp,
    required this.highlights,
    required this.finishes,
    this.imageBytes,
    this.imageUrl,
    this.svgMarkup,
    this.isSampleImage = false,
  });

  final String name;
  final int sellingPrice;
  final int? oldMrp;
  final List<FrameHighlight> highlights;
  final List<FrameFinish> finishes;
  final Uint8List? imageBytes;
  final String? imageUrl;
  final String? svgMarkup;
  final bool isSampleImage;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 0.88,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: p.isDark
                      ? [const Color(0xFF2D2F45), const Color(0xFF232538)]
                      : [const Color(0xFFF3F4F6), const Color(0xFFE9EBEF)],
                ),
              ),
              padding: const EdgeInsets.all(12),
              child: Stack(
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(35, 38, 35, 41),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(11),
                        child: imageBytes != null
                            ? Image.memory(
                                imageBytes!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              )
                            : (imageUrl != null && imageUrl!.startsWith('http'))
                            ? Image.network(
                                imageUrl!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              )
                            : (svgMarkup != null && svgMarkup!.isNotEmpty)
                            ? SvgPicture.string(
                                svgMarkup!,
                                fit: BoxFit.contain,
                              )
                            : isSampleImage
                            ? const _SampleArtworkGraphic()
                            : Container(
                                color: const Color(0xFFE4DDD0),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.all(10),
                                child: const Text(
                                  'Upload a photo on the left to preview inside frame',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF6B6559),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (highlights.isNotEmpty)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (final h in highlights.take(2))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: h.fgColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                h.label,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Order Now',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                          ),
                          Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: Color(0xFF111111),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              RemixIcons.add_line,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Text(
                formatFrameInr(sellingPrice),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              if (oldMrp != null && oldMrp! > sellingPrice) ...[
                const SizedBox(width: 6),
                Text(
                  formatFrameInr(oldMrp!),
                  style: TextStyle(
                    fontSize: 11.5,
                    decoration: TextDecoration.lineThrough,
                    color: p.textMuted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (final f in finishes)
                Container(
                  width: 14,
                  height: 7,
                  decoration: BoxDecoration(
                    color: f.swatchColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: f == FrameFinish.white
                          ? p.border
                          : Colors.black.withValues(alpha: 0.15),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SampleArtworkGraphic extends StatelessWidget {
  const _SampleArtworkGraphic();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6E7C1), Color(0xFFD4AF5A), Color(0xFF7A5A22)],
        ),
      ),
      child: const Center(
        child: Icon(RemixIcons.landscape_line, size: 36, color: Colors.white),
      ),
    );
  }
}

/// Dashed rounded-rectangle border used by the empty photo upload box.
class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
        d += 7;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}
