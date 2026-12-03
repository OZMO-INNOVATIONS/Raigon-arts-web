import 'package:flutter/material.dart';
import 'package:raigon_art/core/theme/app_palette.dart';
import 'package:raigon_art/core/widgets/app_primary_button.dart';
import 'package:raigon_art/features/wholesale_stock/models/wholesale_stock_models.dart';
import 'package:raigon_art/features/wholesale_stock/services/wholesale_parsers.dart';

Future<String?> showAddShopDialog(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return AlertDialog(
        backgroundColor: p.surface,
        title: Text('Add Wholesale Shop', style: TextStyle(color: p.textPrimary)),
        content: SizedBox(
          width: 380,
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Shop Name',
              hintText: 'e.g. Lulu or Pothys',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) Navigator.pop(ctx, v.trim());
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          AppPrimaryButton(
            label: 'Add Shop',
            onPressed: () {
              final v = controller.text.trim();
              if (v.isNotEmpty) Navigator.pop(ctx, v);
            },
          ),
        ],
      );
    },
  );
}

class AddBranchResult {
  const AddBranchResult({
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

Future<AddBranchResult?> showAddBranchDialog(
  BuildContext context, {
  String? initialSiteCode,
  String? initialName,
}) {
  final nameCtrl = TextEditingController(text: initialName ?? '');
  final siteCtrl = TextEditingController(text: initialSiteCode ?? '');
  final kwCtrl = TextEditingController();
  final thresholdCtrl = TextEditingController(text: '5');

  return showDialog<AddBranchResult>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return AlertDialog(
        backgroundColor: p.surface,
        title: Text('Add Branch / Site', style: TextStyle(color: p.textPrimary)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Branch Name',
                  hintText: 'e.g. Lulu Hypermarket, Kochi',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: siteCtrl,
                decoration: const InputDecoration(
                  labelText: 'CSV Site Code(s) (comma-separated)',
                  hintText: 'e.g. 9201',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: kwCtrl,
                decoration: const InputDecoration(
                  labelText: 'Invoice Address Keywords (optional)',
                  hintText: 'e.g. kochi, edapally, ernakulam',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: thresholdCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Low Stock Alert Limit',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          AppPrimaryButton(
            label: 'Save Branch',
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
              final threshold = int.tryParse(thresholdCtrl.text.trim()) ?? 5;
              Navigator.pop(
                ctx,
                AddBranchResult(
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

/// Asks the user which branch an unknown CSV Site Code belongs to (or lets them create one).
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
  final newNameCtrl = TextEditingController(text: siteNameHint ?? 'Site $siteCode');

  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: p.surface,
          title: Text(
            'New Site Code Found: $siteCode',
            style: TextStyle(color: p.textPrimary),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  siteNameHint != null
                      ? 'CSV reports site "$siteNameHint" ($siteCode). Which branch is this?'
                      : 'CSV has site code "$siteCode". Link it to a branch once and the app will remember it.',
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                if (existingBranches.isNotEmpty) ...[
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Existing Branch')),
                      ButtonSegment(value: true, label: Text('Create New')),
                    ],
                    selected: {createNew},
                    onSelectionChanged: (s) =>
                        setState(() => createNew = s.first),
                  ),
                  const SizedBox(height: 12),
                  if (!createNew)
                    DropdownButtonFormField<String>(
                      initialValue: selectedBranchId,
                      decoration: const InputDecoration(
                        labelText: 'Select Branch',
                        border: OutlineInputBorder(),
                      ),
                      items: existingBranches
                          .map((b) => DropdownMenuItem(
                                value: b.id,
                                child: Text(b.name),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => selectedBranchId = v),
                    ),
                ],
                if (createNew)
                  TextField(
                    controller: newNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'New Branch Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Skip Site'),
            ),
            AppPrimaryButton(
              label: 'Save & Continue',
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
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: p.surface,
          title: Text('Confirm Invoice Upload',
              style: TextStyle(color: p.textPrimary)),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: invCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Invoice Number',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: branchId,
                  decoration: const InputDecoration(
                    labelText: 'Target Branch',
                    border: OutlineInputBorder(),
                  ),
                  items: branches
                      .map((b) => DropdownMenuItem(
                            value: b.id,
                            child: Text(b.name),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => branchId = v),
                ),
                if (parsed.consigneeText.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Detected Consignee: ${parsed.consigneeText}',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  'Extracted ${parsed.items.length} items (Total: ${parsed.totalQty} pcs):',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: parsed.items.length,
                    separatorBuilder: (_, _) => Divider(height: 1, color: p.border),
                    itemBuilder: (_, i) {
                      final item = parsed.items[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text('${item.articleCode} — ${item.description}',
                            style: const TextStyle(fontSize: 13)),
                        trailing: Text('${item.quantity} pcs',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            AppPrimaryButton(
              label: 'Save Invoice',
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
  bool isAddition = true;

  return showDialog<AdjustmentResult>(
    context: context,
    builder: (ctx) {
      final p = AppPalette.of(ctx);
      return StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: p.surface,
          title: Text('Adjust Stock: ${row.articleCode}',
              style: TextStyle(color: p.textPrimary)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.description,
                    style: TextStyle(fontSize: 13, color: p.textMuted)),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Add Stock (+)')),
                    ButtonSegment(value: false, label: Text('Return / Remove (-)')),
                  ],
                  selected: {isAddition},
                  onSelectionChanged: (s) =>
                      setState(() => isAddition = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity (pcs)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reason (e.g. Old stock count / Return)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            AppPrimaryButton(
              label: 'Apply',
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (qty <= 0) return;
                Navigator.pop(
                  ctx,
                  AdjustmentResult(
                    delta: isAddition ? qty : -qty,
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
