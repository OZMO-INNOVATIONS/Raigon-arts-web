import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:raigon_art/core/theme/app_colors.dart';
import 'package:raigon_art/core/theme/app_palette.dart';
import 'package:raigon_art/core/widgets/app_primary_button.dart';
import 'package:raigon_art/features/wholesale_stock/models/wholesale_stock_models.dart';
import 'package:raigon_art/features/wholesale_stock/services/wholesale_parsers.dart';

InputDecoration _appInputDecoration(
  AppPalette p, {
  required String label,
  String? hintText,
  IconData? icon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hintText,
    labelStyle: TextStyle(color: p.textMuted, fontSize: 13),
    hintStyle: TextStyle(color: p.textMuted.withValues(alpha: 0.7), fontSize: 13),
    prefixIcon: icon != null ? Icon(icon, size: 18, color: p.textMuted) : null,
    filled: true,
    fillColor: p.isDark ? p.chipFill : AppColors.fieldFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
    ),
  );
}

Widget _dialogShell(
  BuildContext context, {
  required String title,
  required String subtitle,
  required IconData icon,
  required Color iconBg,
  required Color iconColor,
  required Widget body,
  required List<Widget> actions,
  double width = 460,
}) {
  final p = AppPalette.of(context);
  return Dialog(
    backgroundColor: p.surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: p.border),
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: Padding(
        padding: const EdgeInsets.all(24),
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
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 12.5, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(RemixIcons.close_line, color: p.textMuted, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Divider(height: 1, color: p.border),
            const SizedBox(height: 18),
            body,
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: actions,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _softCancelButton(BuildContext context, {String label = 'Cancel'}) {
  final p = AppPalette.of(context);
  return InkWell(
    onTap: () => Navigator.pop(context),
    borderRadius: BorderRadius.circular(10),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: BoxDecoration(
        color: p.softButtonFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
    ),
  );
}

Future<String?> showShopFormDialog(
  BuildContext context, {
  WholesaleShop? existing,
}) {
  final controller = TextEditingController(text: existing?.name ?? '');
  final isEdit = existing != null;

  return showDialog<String>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setState) => _dialogShell(
          ctx,
          title: isEdit ? 'Edit Wholesale Shop' : 'Add Wholesale Shop',
          subtitle: isEdit
              ? 'Update the wholesale partner name.'
              : 'Create a wholesale partner such as Lulu or Pothys.',
          icon: RemixIcons.store_2_line,
          iconBg: p.tileTeal,
          iconColor: AppPalette.teal,
          width: 420,
          body: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: p.textPrimary, fontSize: 14),
            decoration: _appInputDecoration(
              p,
              label: 'Shop Name',
              hintText: 'e.g. Lulu or Pothys',
              icon: RemixIcons.store_line,
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) Navigator.pop(ctx, v.trim());
            },
          ),
          actions: [
            _softCancelButton(ctx),
            const SizedBox(width: 10),
            AppPrimaryButton(
              label: isEdit ? 'Save Changes' : 'Add Shop',
              icon: isEdit ? RemixIcons.check_line : RemixIcons.add_line,
              onPressed: () {
                final v = controller.text.trim();
                if (v.isNotEmpty) Navigator.pop(ctx, v);
              },
            ),
          ],
        ),
      );
    },
  );
}

class BranchFormResult {
  const BranchFormResult({
    required this.name,
    required this.siteCodes,
    required this.addressKeywords,
    required this.lowStockThreshold,
  });

  final String name;
  final List<String> siteCodes;
  final List<String> addressKeywords;
  final int lowStockThreshold;
}

Future<BranchFormResult?> showBranchFormDialog(
  BuildContext context, {
  WholesaleBranch? existing,
  String? initialSiteCode,
  String? initialName,
}) {
  final isEdit = existing != null;
  final nameCtrl =
      TextEditingController(text: existing?.name ?? initialName ?? '');
  final siteCtrl = TextEditingController(
    text: existing != null
        ? existing.siteCodes.join(', ')
        : (initialSiteCode ?? ''),
  );
  final kwCtrl = TextEditingController(
    text: existing != null ? existing.addressKeywords.join(', ') : '',
  );
  final thresholdCtrl = TextEditingController(
    text: '${existing?.lowStockThreshold ?? 5}',
  );

  return showDialog<BranchFormResult>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return _dialogShell(
        ctx,
        title: isEdit ? 'Edit Branch Settings' : 'Add Branch / Site',
        subtitle:
            'Link CSV site codes and PDF consignee keywords for automatic matching.',
        icon: RemixIcons.map_pin_2_line,
        iconBg: p.tileGreen,
        iconColor: AppPalette.statusGreen,
        width: 460,
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              decoration: _appInputDecoration(
                p,
                label: 'Branch Name',
                hintText: 'e.g. Lulu Hypermarket, Kochi',
                icon: RemixIcons.building_2_line,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: siteCtrl,
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              decoration: _appInputDecoration(
                p,
                label: 'CSV / XLSX Site Code(s)',
                hintText: 'e.g. 9201, 9216',
                icon: RemixIcons.hashtag,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: kwCtrl,
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              decoration: _appInputDecoration(
                p,
                label: 'Invoice Address Keywords (optional)',
                hintText: 'e.g. kochi, edapally, ernakulam',
                icon: RemixIcons.search_eye_line,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: thresholdCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              decoration: _appInputDecoration(
                p,
                label: 'Low Stock Alert Limit (pcs)',
                hintText: '5',
                icon: RemixIcons.notification_3_line,
              ),
            ),
          ],
        ),
        actions: [
          _softCancelButton(ctx),
          const SizedBox(width: 10),
          AppPrimaryButton(
            label: isEdit ? 'Save Branch' : 'Create Branch',
            icon: RemixIcons.check_line,
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final siteCodes = siteCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final keywords = kwCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final threshold =
                  (int.tryParse(thresholdCtrl.text.trim()) ?? 5).clamp(1, 999);
              Navigator.pop(
                ctx,
                BranchFormResult(
                  name: name,
                  siteCodes: siteCodes,
                  addressKeywords: keywords,
                  lowStockThreshold: threshold,
                ),
              );
            },
          ),
        ],
      );
    },
  );
}

Future<String?> showMapSiteCodeDialog(
  BuildContext context, {
  required String siteCode,
  String? siteNameHint,
  required List<WholesaleBranch> existingBranches,
  required Future<WholesaleBranch> Function(String name, String siteCode)
      onCreateBranch,
}) async {
  String? selectedBranchId =
      existingBranches.isNotEmpty ? existingBranches.first.id : null;
  bool createNew = existingBranches.isEmpty;
  final newNameCtrl =
      TextEditingController(text: siteNameHint ?? 'Site $siteCode');

  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setState) => _dialogShell(
          ctx,
          title: 'Map New Site Code: $siteCode',
          subtitle: siteNameHint != null
              ? 'Report contains "$siteNameHint" ($siteCode). Link it once.'
              : 'Link site code "$siteCode" to a branch once to remember it.',
          icon: RemixIcons.links_line,
          iconBg: p.tileOrange,
          iconColor: AppPalette.orange,
          width: 460,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (existingBranches.isNotEmpty) ...[
                _modeToggleRow(
                  p,
                  leftLabel: 'Existing Branch',
                  rightLabel: 'Create New Branch',
                  isRightSelected: createNew,
                  onChanged: (v) => setState(() => createNew = v),
                ),
                const SizedBox(height: 14),
              ],
              if (!createNew && existingBranches.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: selectedBranchId,
                  dropdownColor: p.surface,
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
                  decoration: _appInputDecoration(
                    p,
                    label: 'Select Target Branch',
                    icon: RemixIcons.building_2_line,
                  ),
                  items: existingBranches
                      .map((b) => DropdownMenuItem(
                            value: b.id,
                            child: Text(b.name),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => selectedBranchId = v),
                ),
              if (createNew)
                TextField(
                  controller: newNameCtrl,
                  autofocus: true,
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
                  decoration: _appInputDecoration(
                    p,
                    label: 'New Branch Name',
                    hintText: 'e.g. Lulu Trivandrum',
                    icon: RemixIcons.building_2_line,
                  ),
                ),
            ],
          ),
          actions: [
            _softCancelButton(ctx, label: 'Skip Site'),
            const SizedBox(width: 10),
            AppPrimaryButton(
              label: 'Save & Continue',
              icon: RemixIcons.check_line,
              onPressed: () async {
                if (createNew) {
                  final name = newNameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final created = await onCreateBranch(name, siteCode);
                  if (ctx.mounted) Navigator.pop(ctx, created.id);
                } else if (selectedBranchId != null) {
                  Navigator.pop(ctx, selectedBranchId);
                }
              },
            ),
          ],
        ),
      );
    },
  );
}

class InvoiceConfirmResult {
  const InvoiceConfirmResult({
    required this.branchId,
    required this.invoiceNumber,
  });

  final String branchId;
  final String invoiceNumber;
}

Future<InvoiceConfirmResult?> showInvoicePreviewDialog(
  BuildContext context, {
  required ParsedInvoicePdf parsed,
  required List<WholesaleBranch> branches,
  required String? initialBranchId,
}) {
  String? branchId =
      initialBranchId ?? (branches.isNotEmpty ? branches.first.id : null);
  final invCtrl = TextEditingController(text: parsed.invoiceNumber);

  return showDialog<InvoiceConfirmResult>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setState) => _dialogShell(
          ctx,
          title: 'Confirm Tax Invoice',
          subtitle:
              '${parsed.items.length} items extracted • Total ${parsed.totalQty} pcs',
          icon: RemixIcons.file_pdf_2_line,
          iconBg: p.tileTeal,
          iconColor: AppPalette.teal,
          width: 560,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: invCtrl,
                      style: TextStyle(color: p.textPrimary, fontSize: 14),
                      decoration: _appInputDecoration(
                        p,
                        label: 'Invoice Number',
                        icon: RemixIcons.file_list_3_line,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: branchId,
                      dropdownColor: p.surface,
                      style: TextStyle(color: p.textPrimary, fontSize: 14),
                      decoration: _appInputDecoration(
                        p,
                        label: 'Target Branch',
                        icon: RemixIcons.building_2_line,
                      ),
                      items: branches
                          .map((b) => DropdownMenuItem(
                                value: b.id,
                                child: Text(b.name, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => branchId = v),
                    ),
                  ),
                ],
              ),
              if (parsed.consigneeText.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.chipFill,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    'Consignee: ${parsed.consigneeText}',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      color: p.tableHeaderBg,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'ARTICLE & DESCRIPTION',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: p.headerText,
                              ),
                            ),
                          ),
                          Text(
                            'QTY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.headerText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: parsed.items.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: p.rowDivider),
                        itemBuilder: (_, i) {
                          final item = parsed.items[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.articleCode} — ${item.description}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: p.textPrimary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${item.quantity} pcs',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            _softCancelButton(ctx),
            const SizedBox(width: 10),
            AppPrimaryButton(
              label: 'Save Invoice',
              icon: RemixIcons.check_line,
              onPressed: () {
                final invNo = invCtrl.text.trim();
                if (invNo.isEmpty || branchId == null) return;
                Navigator.pop(
                  ctx,
                  InvoiceConfirmResult(branchId: branchId!, invoiceNumber: invNo),
                );
              },
            ),
          ],
        ),
      );
    },
  );
}

class AdjustmentResult {
  const AdjustmentResult({required this.delta, required this.reason});
  final int delta;
  final String reason;
}

Future<AdjustmentResult?> showAdjustmentDialog(
  BuildContext context, {
  required BranchStockSummaryRow row,
}) {
  final qtyCtrl = TextEditingController();
  final reasonCtrl = TextEditingController();
  bool isRemoval = false;

  return showDialog<AdjustmentResult>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setState) => _dialogShell(
          ctx,
          title: 'Adjust Stock: ${row.articleCode}',
          subtitle: row.description,
          icon: RemixIcons.equalizer_line,
          iconBg: p.tileNeutral,
          iconColor: p.tileNeutralIcon,
          width: 440,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _modeToggleRow(
                p,
                leftLabel: 'Add Stock (+)',
                rightLabel: 'Return / Remove (-)',
                isRightSelected: isRemoval,
                onChanged: (v) => setState(() => isRemoval = v),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: qtyCtrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                style: TextStyle(color: p.textPrimary, fontSize: 14),
                decoration: _appInputDecoration(
                  p,
                  label: 'Quantity (pcs)',
                  hintText: 'Enter piece count',
                  icon: RemixIcons.stack_line,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: reasonCtrl,
                style: TextStyle(color: p.textPrimary, fontSize: 14),
                decoration: _appInputDecoration(
                  p,
                  label: 'Reason',
                  hintText: 'e.g. Previous stock count / Damaged return',
                  icon: RemixIcons.edit_line,
                ),
              ),
            ],
          ),
          actions: [
            _softCancelButton(ctx),
            const SizedBox(width: 10),
            AppPrimaryButton(
              label: 'Apply Adjustment',
              icon: RemixIcons.check_line,
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (qty <= 0) return;
                Navigator.pop(
                  ctx,
                  AdjustmentResult(
                    delta: isRemoval ? -qty : qty,
                    reason: reasonCtrl.text.trim(),
                  ),
                );
              },
            ),
          ],
        ),
      );
    },
  );
}

Widget _modeToggleRow(
  AppPalette p, {
  required String leftLabel,
  required String rightLabel,
  required bool isRightSelected,
  required ValueChanged<bool> onChanged,
}) {
  return Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: p.chipFill,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: p.border),
    ),
    child: Row(
      children: [
        Expanded(
          child: _modeTab(
            p,
            label: leftLabel,
            active: !isRightSelected,
            onTap: () => onChanged(false),
          ),
        ),
        Expanded(
          child: _modeTab(
            p,
            label: rightLabel,
            active: isRightSelected,
            onTap: () => onChanged(true),
          ),
        ),
      ],
    ),
  );
}

Widget _modeTab(
  AppPalette p, {
  required String label,
  required bool active,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(9),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: active ? p.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        boxShadow: active
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.isDark ? 0.25 : 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? p.textPrimary : p.textMuted,
        ),
      ),
    ),
  );
}
