import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:remixicon/remixicon.dart';
import 'package:raigon_art/core/theme/app_palette.dart';
import 'package:raigon_art/core/utils/csv_export.dart';
import 'package:raigon_art/core/widgets/app_primary_button.dart';
import 'package:raigon_art/core/widgets/app_snackbar.dart';
import 'package:raigon_art/features/wholesale_stock/models/wholesale_stock_models.dart';
import 'package:raigon_art/features/wholesale_stock/presentation/widgets/wholesale_upload_dialogs.dart';
import 'package:raigon_art/features/wholesale_stock/providers/wholesale_stock_provider.dart';
import 'package:raigon_art/features/wholesale_stock/services/pdf_text_extractor.dart';
import 'package:raigon_art/features/wholesale_stock/services/wholesale_parsers.dart';
import 'package:raigon_art/features/wholesale_stock/services/xlsx_to_csv_converter.dart';

class WholesaleStockScreen extends StatefulWidget {
  const WholesaleStockScreen({super.key});

  @override
  State<WholesaleStockScreen> createState() => _WholesaleStockScreenState();
}

class _WholesaleStockScreenState extends State<WholesaleStockScreen> {
  String? _selectedShopId;
  String? _selectedBranchId; // null = All Branches inside selected shop
  int _activeTab = 0; // 0 = Stock Balance, 1 = Invoices, 2 = Sales Reports
  String _searchQuery = '';
  StockItemStatus? _statusFilter;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<WholesaleStockProvider>().init();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final provider = context.watch<WholesaleStockProvider>();

    if (provider.loading && provider.shops.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final selectedShop = _selectedShopId == null
        ? null
        : provider.shops.where((s) => s.id == _selectedShopId).firstOrNull;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: selectedShop == null
          ? _buildShopsView(context, p, provider)
          : _buildShopDetailView(context, p, provider, selectedShop),
    );
  }

  Widget _buildShopsView(
    BuildContext context,
    AppPalette p,
    WholesaleStockProvider provider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Wholesale Stock',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Track stock sent (PDF Invoices) vs. sold (Shop CSV Reports) across Lulu, Pothys & more.',
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                ],
              ),
            ),
            AppPrimaryButton(
              label: 'Add Shop',
              icon: RemixIcons.add_line,
              onPressed: () => _handleAddShop(provider),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (provider.shops.isEmpty)
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(32),
                constraints: const BoxConstraints(maxWidth: 460),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(RemixIcons.store_2_line,
                        size: 48, color: p.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      'No Wholesale Shops Yet',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add your wholesale partners like Lulu or Pothys to start uploading invoices and sales reports.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: p.textMuted),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(RemixIcons.add_line, size: 16),
                          label: const Text('Quick Add: Lulu'),
                          onPressed: () => provider.addShop('Lulu'),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(RemixIcons.add_line, size: 16),
                          label: const Text('Quick Add: Pothys'),
                          onPressed: () => provider.addShop('Pothys'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 380,
                mainAxisExtent: 190,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: provider.shops.length,
              itemBuilder: (context, index) {
                final shop = provider.shops[index];
                final branches = provider.branchesForShop(shop.id);
                final summary = provider.computeShopSummary(shop.id);
                final totalSent = summary.fold(0, (s, r) => s + r.sentQty);
                final totalSold = summary.fold(0, (s, r) => s + r.soldQty);
                final totalBal = summary.fold(0, (s, r) => s + r.balanceQty);
                final alerts = summary
                    .where((r) => r.status != StockItemStatus.healthy)
                    .length;

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() {
                    _selectedShopId = shop.id;
                    _selectedBranchId = null;
                    _activeTab = 0;
                    _searchQuery = '';
                    _statusFilter = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: p.tileTeal,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(RemixIcons.store_2_line,
                                  color: AppPalette.teal),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    shop.name,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${branches.length} ${branches.length == 1 ? 'Branch' : 'Branches'}',
                                    style: TextStyle(
                                        fontSize: 12, color: p.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            if (alerts > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppPalette.orange.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$alerts alerts',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalette.orange,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _miniMetric(p, 'Sent', '$totalSent'),
                            _miniMetric(p, 'Sold', '$totalSold'),
                            _miniMetric(p, 'Balance', '$totalBal'),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _miniMetric(AppPalette p, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: p.textMuted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildShopDetailView(
    BuildContext context,
    AppPalette p,
    WholesaleStockProvider provider,
    WholesaleShop shop,
  ) {
    final branches = provider.branchesForShop(shop.id);
    final selectedBranch = _selectedBranchId == null
        ? null
        : branches.where((b) => b.id == _selectedBranchId).firstOrNull;

    final summaryRows = selectedBranch == null
        ? provider.computeShopSummary(shop.id)
        : provider.computeBranchSummary(selectedBranch.id);

    final filteredRows = summaryRows.where((row) {
      if (_statusFilter != null && row.status != _statusFilter) return false;
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return row.articleCode.toLowerCase().contains(q) ||
            row.description.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final invoices = selectedBranch == null
        ? provider.invoicesForShop(shop.id)
        : provider.invoicesForBranch(selectedBranch.id);

    final reports = selectedBranch == null
        ? provider.reportsForShop(shop.id)
        : provider.reportsForBranch(selectedBranch.id);

    final totalSent = summaryRows.fold(0, (s, r) => s + r.sentQty);
    final totalSold = summaryRows.fold(0, (s, r) => s + r.soldQty);
    final totalBal = summaryRows.fold(0, (s, r) => s + r.balanceQty);
    final alertCount = summaryRows
        .where((r) => r.status != StockItemStatus.healthy)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Header + Inline Upload Buttons inside Shop/Branch
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() {
                _selectedShopId = null;
                _selectedBranchId = null;
              }),
              icon: const Icon(RemixIcons.arrow_left_line),
              tooltip: 'Back to Shops',
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedBranch == null
                        ? '${shop.name} — All Branches'
                        : '${shop.name} / ${selectedBranch.name}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  if (selectedBranch != null &&
                      selectedBranch.siteCodes.isNotEmpty)
                    Text(
                      'Site Code(s): ${selectedBranch.siteCodes.join(', ')}',
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                ],
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            OutlinedButton.icon(
              icon: const Icon(RemixIcons.file_pdf_2_line, size: 17),
              label: const Text('Upload Invoice (PDF)'),
              onPressed: _busy
                  ? null
                  : () => _handleUploadInvoicePdf(provider, shop, selectedBranch),
            ),
            const SizedBox(width: 10),
            AppPrimaryButton(
              label: 'Upload Sales Report (CSV / XLSX)',
              icon: RemixIcons.file_excel_2_line,
              onPressed: () {
                if (!_busy) {
                  _handleUploadSalesCsv(provider, shop, selectedBranch);
                }
              },
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              icon: const Icon(RemixIcons.download_2_line, size: 17),
              label: const Text('Export CSV'),
              onPressed: summaryRows.isEmpty
                  ? null
                  : () => _exportSummaryCsv(
                        shop.name,
                        selectedBranch?.name ?? 'All_Branches',
                        summaryRows,
                      ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Branch Selector Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('All Branches'),
                selected: _selectedBranchId == null,
                onSelected: (_) => setState(() => _selectedBranchId = null),
              ),
              const SizedBox(width: 8),
              for (final b in branches) ...[
                ChoiceChip(
                  label: Text(b.siteCodes.isEmpty
                      ? b.name
                      : '${b.name} (${b.siteCodes.join(', ')})'),
                  selected: _selectedBranchId == b.id,
                  onSelected: (_) => setState(() => _selectedBranchId = b.id),
                ),
                const SizedBox(width: 8),
              ],
              ActionChip(
                avatar: const Icon(RemixIcons.add_line, size: 16),
                label: const Text('Add Branch'),
                onPressed: () => _handleAddBranch(provider, shop.id),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // KPI Row
        Row(
          children: [
            _kpiCard(p, 'Total Sent', '$totalSent pcs', p.tileTeal, AppPalette.teal),
            const SizedBox(width: 12),
            _kpiCard(p, 'Total Sold', '$totalSold pcs', p.tileGreen, AppPalette.statusGreen),
            const SizedBox(width: 12),
            _kpiCard(p, 'Balance Stock', '$totalBal pcs', p.tileNeutral, p.textPrimary),
            const SizedBox(width: 12),
            _kpiCard(p, 'Items Needing Attention', '$alertCount', p.tileOrange, AppPalette.orange),
          ],
        ),
        const SizedBox(height: 16),

        // Tabs + Search/Filter
        Row(
          children: [
            SegmentedButton<int>(
              segments: [
                ButtonSegment(
                    value: 0, label: Text('Stock Balance (${summaryRows.length})')),
                ButtonSegment(
                    value: 1, label: Text('Invoices (${invoices.length})')),
                ButtonSegment(
                    value: 2, label: Text('Sales Reports (${reports.length})')),
              ],
              selected: {_activeTab},
              onSelectionChanged: (s) => setState(() => _activeTab = s.first),
            ),
            const Spacer(),
            if (_activeTab == 0) ...[
              SizedBox(
                width: 240,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search article or name...',
                    prefixIcon: Icon(RemixIcons.search_line, size: 18),
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<StockItemStatus?>(
                value: _statusFilter,
                hint: const Text('All Status'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Status')),
                  DropdownMenuItem(
                      value: StockItemStatus.previousDelivery,
                      child: Text('Previous Delivery')),
                  DropdownMenuItem(
                      value: StockItemStatus.mismatch, child: Text('Mismatch')),
                  DropdownMenuItem(
                      value: StockItemStatus.lowStock, child: Text('Low Stock')),
                  DropdownMenuItem(
                      value: StockItemStatus.outOfStock,
                      child: Text('Out of Stock')),
                  DropdownMenuItem(
                      value: StockItemStatus.healthy, child: Text('Healthy')),
                ],
                onChanged: (v) => setState(() => _statusFilter = v),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),

        // Tab Body
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: switch (_activeTab) {
              0 => _buildStockTable(p, provider, shop, selectedBranch, filteredRows),
              1 => _buildInvoicesList(p, provider, invoices, branches),
              _ => _buildReportsList(p, provider, reports, branches),
            },
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(
      AppPalette p, String label, String value, Color bg, Color accent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 34,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: p.textMuted)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockTable(
    AppPalette p,
    WholesaleStockProvider provider,
    WholesaleShop shop,
    WholesaleBranch? selectedBranch,
    List<BranchStockSummaryRow> rows,
  ) {
    if (rows.isEmpty) {
      return Center(
        child: Text(
          'No stock items yet. Upload an Invoice (PDF) or Sales Report (CSV) above.',
          style: TextStyle(color: p.textMuted),
        ),
      );
    }

    return SingleChildScrollView(
      child: DataTable(
        headingRowColor: WidgetStatePropertyAll(p.tableHeaderBg),
        columns: const [
          DataColumn(label: Text('Article')),
          DataColumn(label: Text('Product Description')),
          DataColumn(label: Text('Sent'), numeric: true),
          DataColumn(label: Text('Sold'), numeric: true),
          DataColumn(label: Text('Adj'), numeric: true),
          DataColumn(label: Text('Balance'), numeric: true),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Action')),
        ],
        rows: rows.map((row) {
          return DataRow(
            cells: [
              DataCell(Text(row.articleCode,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
              DataCell(SizedBox(
                width: 260,
                child: Text(row.description, overflow: TextOverflow.ellipsis),
              )),
              DataCell(Text('${row.sentQty}')),
              DataCell(Text('${row.soldQty}')),
              DataCell(Text('${row.adjustmentQty}')),
              DataCell(Text(
                '${row.balanceQty}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: row.balanceQty < 0 ? AppPalette.red : p.textPrimary,
                ),
              )),
              DataCell(_statusBadge(row.status)),
              DataCell(
                selectedBranch == null
                    ? const Text('-', style: TextStyle(color: Colors.grey))
                    : TextButton(
                        onPressed: () => _handleAdjustRow(
                            provider, shop.id, selectedBranch.id, row),
                        child: const Text('Adjust'),
                      ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _statusBadge(StockItemStatus status) {
    final (label, color) = switch (status) {
      StockItemStatus.previousDelivery => ('Previous Delivery', Colors.purple),
      StockItemStatus.mismatch => ('Mismatch', AppPalette.red),
      StockItemStatus.outOfStock => ('Out of Stock', Colors.blueGrey),
      StockItemStatus.lowStock => ('Low Stock', AppPalette.orange),
      StockItemStatus.healthy => ('Healthy', AppPalette.statusGreen),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildInvoicesList(
    AppPalette p,
    WholesaleStockProvider provider,
    List<WholesaleInvoice> invoices,
    List<WholesaleBranch> branches,
  ) {
    if (invoices.isEmpty) {
      return Center(
        child: Text('No invoices uploaded yet.',
            style: TextStyle(color: p.textMuted)),
      );
    }

    return ListView.separated(
      itemCount: invoices.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: p.border),
      itemBuilder: (_, i) {
        final inv = invoices[i];
        final branchName = branches
                .where((b) => b.id == inv.branchId)
                .firstOrNull
                ?.name ??
            'Unknown Branch';
        return ExpansionTile(
          title: Text(
            '${inv.invoiceNumber}  •  $branchName',
            style: TextStyle(
                fontWeight: FontWeight.w600, color: p.textPrimary),
          ),
          subtitle: Text(
            'Date: ${inv.invoiceDate ?? '-'}  |  ${inv.items.length} items  |  Total: ${inv.totalQty} pcs',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          trailing: IconButton(
            icon: const Icon(RemixIcons.delete_bin_line, color: AppPalette.red),
            tooltip: 'Remove Invoice',
            onPressed: () => provider.deleteInvoice(inv.id),
          ),
          children: inv.items
              .map((item) => ListTile(
                    dense: true,
                    title: Text('${item.articleCode} — ${item.description}'),
                    trailing: Text('${item.quantity} pcs',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildReportsList(
    AppPalette p,
    WholesaleStockProvider provider,
    List<WholesaleSalesReport> reports,
    List<WholesaleBranch> branches,
  ) {
    if (reports.isEmpty) {
      return Center(
        child: Text('No sales reports uploaded yet.',
            style: TextStyle(color: p.textMuted)),
      );
    }

    return ListView.separated(
      itemCount: reports.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: p.border),
      itemBuilder: (_, i) {
        final rep = reports[i];
        final branchName = branches
                .where((b) => b.id == rep.branchId)
                .firstOrNull
                ?.name ??
            'Unknown Branch';
        return ExpansionTile(
          title: Text(
            '${rep.fileName}  •  $branchName',
            style: TextStyle(
                fontWeight: FontWeight.w600, color: p.textPrimary),
          ),
          subtitle: Text(
            'Site: ${rep.siteCode ?? '-'}  |  Period: ${rep.dateRangeStart ?? '-'} to ${rep.dateRangeEnd ?? '-'}  |  Net Sold: ${rep.totalSoldQty} pcs',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          trailing: IconButton(
            icon: const Icon(RemixIcons.delete_bin_line, color: AppPalette.red),
            tooltip: 'Remove Report',
            onPressed: () => provider.deleteSalesReport(rep.id),
          ),
          children: rep.items
              .map((item) => ListTile(
                    dense: true,
                    title: Text('${item.articleCode} — ${item.description}'),
                    trailing: Text('${item.quantity} pcs',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ))
              .toList(),
        );
      },
    );
  }

  Future<void> _handleAddShop(WholesaleStockProvider provider) async {
    final name = await showAddShopDialog(context);
    if (name != null && mounted) {
      await provider.addShop(name);
    }
  }

  Future<void> _handleAddBranch(
      WholesaleStockProvider provider, String shopId) async {
    final res = await showAddBranchDialog(context);
    if (res != null && mounted) {
      final branch = await provider.addBranch(
        shopId: shopId,
        name: res.name,
        siteCodes: res.siteCodes,
        addressKeywords: res.addressKeywords,
        lowStockThreshold: res.lowStockThreshold,
      );
      setState(() => _selectedBranchId = branch.id);
    }
  }

  Future<void> _handleUploadInvoicePdf(
    WholesaleStockProvider provider,
    WholesaleShop shop,
    WholesaleBranch? selectedBranch,
  ) async {
    var branches = provider.branchesForShop(shop.id);
    if (branches.isEmpty) {
      if (mounted) {
        AppSnackBar.error(
            context, 'Please add at least one branch before uploading.');
      }
      return;
    }

    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (picked.isEmpty) return;

    final file = picked.first;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return;

    setState(() => _busy = true);
    try {
      final rawText = await extractPdfTextFromBytes(bytes);
      final parsed = InvoicePdfParser.parseText(rawText);

      if (parsed.items.isEmpty) {
        if (mounted) {
          AppSnackBar.error(
              context, 'Could not find line items in ${file.name}.');
        }
        return;
      }

      if (!mounted) return;
      final autoBranch = selectedBranch ??
          provider.matchBranchByConsignee(shop.id, parsed.consigneeText);

      final confirm = await showInvoicePreviewDialog(
        context,
        parsed: parsed,
        branches: branches,
        initialBranchId: autoBranch?.id,
      );
      if (confirm == null || !mounted) return;

      if (provider.isDuplicateInvoice(shop.id, confirm.invoiceNumber)) {
        AppSnackBar.error(
          context,
          'Invoice ${confirm.invoiceNumber} is already uploaded!',
        );
        return;
      }

      await provider.addInvoice(
        WholesaleInvoice(
          id: 'inv_${DateTime.now().microsecondsSinceEpoch}',
          shopId: shop.id,
          branchId: confirm.branchId,
          invoiceNumber: confirm.invoiceNumber,
          invoiceDate: parsed.invoiceDate,
          poNumber: parsed.poNumber,
          consigneeName: parsed.consigneeText,
          totalQty: parsed.totalQty,
          fileName: file.name,
          items: parsed.items,
          uploadedAt: DateTime.now(),
        ),
      );

      if (mounted) {
        AppSnackBar.success(
          context,
          'Uploaded ${confirm.invoiceNumber} (${parsed.totalQty} pcs).',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(context, 'PDF read failed: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleUploadSalesCsv(
    WholesaleStockProvider provider,
    WholesaleShop shop,
    WholesaleBranch? selectedBranch,
  ) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls'],
    );
    if (picked.isEmpty) return;

    final file = picked.first;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return;

    setState(() => _busy = true);
    try {
      final lowerName = file.name.toLowerCase();
      final csvText = (lowerName.endsWith('.xlsx') || lowerName.endsWith('.xls'))
          ? await convertXlsxBytesToCsv(bytes)
          : utf8.decode(bytes, allowMalformed: true);
      final parsed = SalesCsvParser.parseCsv(
        csvText,
        fallbackSiteCode: selectedBranch?.siteCodes.firstOrNull,
      );

      if (parsed.siteGroups.isEmpty) {
        if (mounted) {
          AppSnackBar.error(context, 'No valid sales rows found in ${file.name}.');
        }
        return;
      }

      var uploadedCount = 0;
      var skippedDup = 0;

      for (final group in parsed.siteGroups) {
        var branch = provider.findBranchBySiteCode(shop.id, group.siteCode);

        if (branch == null &&
            selectedBranch != null &&
            group.siteCode == 'default') {
          branch = selectedBranch;
        }

        if (branch == null && mounted) {
          final existingBranches = provider.branchesForShop(shop.id);
          final targetId = await showMapSiteCodeDialog(
            context,
            siteCode: group.siteCode,
            siteNameHint: group.siteName,
            existingBranches: existingBranches,
            onCreateBranch: (name, code) => provider.addBranch(
              shopId: shop.id,
              name: name,
              siteCodes: [code],
            ),
          );
          if (targetId == null) continue;
          await provider.linkSiteCodeToBranch(targetId, group.siteCode);
          branch = provider
              .branchesForShop(shop.id)
              .where((b) => b.id == targetId)
              .firstOrNull;
        }

        if (branch == null) continue;

        if (provider.isDuplicateReport(branch.id, parsed.fileHash)) {
          skippedDup++;
          continue;
        }

        await provider.addSalesReport(
          WholesaleSalesReport(
            id: 'rep_${DateTime.now().microsecondsSinceEpoch}_${group.siteCode}',
            shopId: shop.id,
            branchId: branch.id,
            siteCode: group.siteCode,
            fileName: file.name,
            fileHash: parsed.fileHash,
            dateRangeStart: group.dateRangeStart,
            dateRangeEnd: group.dateRangeEnd,
            totalSoldQty: group.totalSoldQty,
            items: group.items,
            uploadedAt: DateTime.now(),
          ),
        );
        uploadedCount++;
      }

      if (mounted) {
        if (uploadedCount > 0) {
          AppSnackBar.success(
            context,
            'Uploaded sales report for $uploadedCount branch(es).',
          );
        } else if (skippedDup > 0) {
          AppSnackBar.error(
            context,
            'This sales report was already uploaded!',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.error(context, 'CSV parse failed: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleAdjustRow(
    WholesaleStockProvider provider,
    String shopId,
    String branchId,
    BranchStockSummaryRow row,
  ) async {
    final res = await showAdjustmentDialog(context, row: row);
    if (res == null || !mounted) return;

    await provider.addAdjustment(
      WholesaleAdjustment(
        id: 'adj_${DateTime.now().microsecondsSinceEpoch}',
        shopId: shopId,
        branchId: branchId,
        articleCode: row.articleCode,
        description: row.description,
        quantityDelta: res.delta,
        reason: res.reason,
        createdAt: DateTime.now(),
      ),
    );
    if (mounted) {
      AppSnackBar.success(context, 'Stock adjusted for ${row.articleCode}.');
    }
  }

  Future<void> _exportSummaryCsv(
    String shopName,
    String branchName,
    List<BranchStockSummaryRow> rows,
  ) async {
    final buf = StringBuffer();
    buf.writeln('Article,Description,Sent,Sold,Adjustment,Balance,Status');
    for (final r in rows) {
      final desc = r.description.replaceAll('"', '""');
      buf.writeln(
        '${r.articleCode},"$desc",${r.sentQty},${r.soldQty},${r.adjustmentQty},${r.balanceQty},${r.status.name}',
      );
    }
    final safeName = '${shopName}_${branchName}_stock.csv'
        .replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
    await downloadCsv(safeName, buf.toString());
  }
}
