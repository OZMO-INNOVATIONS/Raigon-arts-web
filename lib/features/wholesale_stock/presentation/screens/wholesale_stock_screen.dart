import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:remixicon/remixicon.dart';
import 'package:raigon_art/core/theme/app_colors.dart';
import 'package:raigon_art/core/theme/app_palette.dart';
import 'package:raigon_art/core/utils/csv_export.dart';
import 'package:raigon_art/core/widgets/app_confirmation_dialog.dart';
import 'package:raigon_art/core/widgets/app_primary_button.dart';
import 'package:raigon_art/core/widgets/app_snackbar.dart';
import 'package:raigon_art/features/wholesale_stock/models/wholesale_stock_models.dart';
import 'package:raigon_art/features/wholesale_stock/presentation/widgets/wholesale_upload_dialogs.dart';
import 'package:raigon_art/features/wholesale_stock/providers/wholesale_stock_provider.dart';
import 'package:raigon_art/features/wholesale_stock/services/pdf_text_extractor.dart';
import 'package:raigon_art/features/wholesale_stock/services/wholesale_parsers.dart';
import 'package:raigon_art/features/wholesale_stock/services/xlsx_to_csv_converter.dart';

enum _StockSortColumn { status, article, sent, sold, balance }

class WholesaleStockScreen extends StatefulWidget {
  const WholesaleStockScreen({super.key});

  @override
  State<WholesaleStockScreen> createState() => _WholesaleStockScreenState();
}

class _WholesaleStockScreenState extends State<WholesaleStockScreen> {
  String? _selectedShopId;
  String? _selectedBranchId; // null = All Branches inside selected shop
  int _activeTab = 0; // 0: Stock, 1: Invoices, 2: Reports, 3: Adjustments
  String _shopSearch = '';
  String _itemSearch = '';
  StockItemStatus? _statusFilter;
  _StockSortColumn _sortColumn = _StockSortColumn.status;
  bool _sortAscending = true;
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
          ? _buildShopsOverview(context, p, provider)
          : _buildShopWorkspace(context, p, provider, selectedShop),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. SHOPS OVERVIEW
  // ---------------------------------------------------------------------------

  Widget _buildShopsOverview(
    BuildContext context,
    AppPalette p,
    WholesaleStockProvider provider,
  ) {
    final filteredShops = provider.shops.where((s) {
      if (_shopSearch.trim().isEmpty) return true;
      return s.name.toLowerCase().contains(_shopSearch.trim().toLowerCase());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Column(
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
                  'Cross-check Raigon Tax Invoices (PDF) with Shop Sales Reports (CSV / XLSX).',
                  style: TextStyle(fontSize: 13, color: p.textMuted),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _softActionButton(
                  p,
                  label: 'Sync',
                  icon: RemixIcons.refresh_line,
                  onTap: provider.loading
                      ? null
                      : () => provider.init(force: true),
                ),
                const SizedBox(width: 10),
                AppPrimaryButton(
                  label: 'Add Shop',
                  icon: RemixIcons.add_line,
                  onPressed: () => _handleAddShop(provider),
                ),
              ],
            ),
          ],
        ),
        if (provider.shops.isNotEmpty) ...[
          const SizedBox(height: 18),
          SizedBox(
            width: 320,
            child: _searchField(
              p,
              hint: 'Search wholesale shops...',
              onChanged: (v) => setState(() => _shopSearch = v),
            ),
          ),
        ],
        const SizedBox(height: 20),
        if (provider.shops.isEmpty)
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(36),
                constraints: const BoxConstraints(maxWidth: 480),
                decoration: p.card(radius: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: p.tileTeal,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        RemixIcons.store_2_line,
                        size: 30,
                        color: AppPalette.teal,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No Wholesale Shops Yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add your wholesale partners like Lulu or Pothys to start uploading invoices and monthly sales reports.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: p.textMuted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        _softActionButton(
                          p,
                          label: 'Quick Add: Lulu',
                          icon: RemixIcons.add_line,
                          onTap: () => provider.addShop('Lulu'),
                        ),
                        _softActionButton(
                          p,
                          label: 'Quick Add: Pothys',
                          icon: RemixIcons.add_line,
                          onTap: () => provider.addShop('Pothys'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (filteredShops.isEmpty)
          Expanded(
            child: Center(
              child: Text(
                'No shops match "$_shopSearch".',
                style: TextStyle(color: p.textMuted),
              ),
            ),
          )
        else
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 390,
                mainAxisExtent: 205,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: filteredShops.length,
              itemBuilder: (context, index) =>
                  _buildShopCard(context, p, provider, filteredShops[index]),
            ),
          ),
      ],
    );
  }

  Widget _buildShopCard(
    BuildContext context,
    AppPalette p,
    WholesaleStockProvider provider,
    WholesaleShop shop,
  ) {
    final branches = provider.branchesForShop(shop.id);
    final summary = provider.computeShopSummary(shop.id);
    final totalSent = summary.fold(0, (s, r) => s + r.sentQty);
    final totalSold = summary.fold(0, (s, r) => s + r.soldQty);
    final totalBal = summary.fold(0, (s, r) => s + r.balanceQty);
    final alerts =
        summary.where((r) => r.status != StockItemStatus.healthy).length;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => setState(() {
        _selectedShopId = shop.id;
        _selectedBranchId = null;
        _activeTab = 0;
        _itemSearch = '';
        _statusFilter = null;
      }),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: p.card(radius: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.tileTeal,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(RemixIcons.store_2_line,
                      color: AppPalette.teal, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${branches.length} ${branches.length == 1 ? 'Branch' : 'Branches'}',
                        style: TextStyle(fontSize: 12.5, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
                if (alerts > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.tileOrange,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$alerts alerts',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.orange,
                      ),
                    ),
                  ),
                PopupMenuButton<String>(
                  icon: Icon(RemixIcons.more_2_fill,
                      size: 18, color: p.textMuted),
                  color: p.surface,
                  onSelected: (action) async {
                    if (action == 'edit') {
                      final newName =
                          await showShopFormDialog(context, existing: shop);
                      if (newName != null && mounted) {
                        await provider.updateShop(shop.id, newName);
                      }
                    } else if (action == 'delete') {
                      final ok = await showAppConfirmationDialog(
                        context,
                        title: 'Delete Shop',
                        message:
                            'Delete "${shop.name}" and all its branches, invoices, and sales reports?',
                        confirmLabel: 'Delete',
                      );
                      if (ok && mounted) {
                        await provider.deleteShop(shop.id);
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Rename Shop')),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Shop',
                          style: TextStyle(color: AppPalette.red)),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            Divider(height: 1, color: p.rowDivider),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _miniMetric(p, 'Sent', '$totalSent pcs'),
                _miniMetric(p, 'Sold', '$totalSold pcs'),
                _miniMetric(p, 'Balance', '$totalBal pcs'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniMetric(AppPalette p, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: p.textMuted)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 2. SHOP / BRANCH WORKSPACE
  // ---------------------------------------------------------------------------

  Widget _buildShopWorkspace(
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

    final filteredRows = _filterAndSortRows(summaryRows);

    final invoices = selectedBranch == null
        ? provider.invoicesForShop(shop.id)
        : provider.invoicesForBranch(selectedBranch.id);
    final reports = selectedBranch == null
        ? provider.reportsForShop(shop.id)
        : provider.reportsForBranch(selectedBranch.id);
    final adjustments = selectedBranch == null
        ? provider.adjustmentsForShop(shop.id)
        : provider.adjustmentsForBranch(selectedBranch.id);

    final totalSent = summaryRows.fold(0, (s, r) => s + r.sentQty);
    final totalSold = summaryRows.fold(0, (s, r) => s + r.soldQty);
    final totalBal = summaryRows.fold(0, (s, r) => s + r.balanceQty);
    final alertCount =
        summaryRows.where((r) => r.status != StockItemStatus.healthy).length;
    final mismatchCount = summaryRows
        .where((r) =>
            r.status == StockItemStatus.mismatch ||
            r.status == StockItemStatus.previousDelivery)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Header + Inline Uploads inside Shop/Branch
        Row(
          children: [
            _softIconButton(
              p,
              icon: RemixIcons.arrow_left_line,
              tooltip: 'Back to Shops',
              onTap: () => setState(() {
                _selectedShopId = null;
                _selectedBranchId = null;
              }),
            ),
            const SizedBox(width: 12),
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
                  const SizedBox(height: 2),
                  Text(
                    selectedBranch == null
                        ? '${branches.length} ${branches.length == 1 ? 'branch' : 'branches'} combined'
                        : selectedBranch.siteCodes.isEmpty
                            ? 'Low stock limit: ${selectedBranch.lowStockThreshold} pcs'
                            : 'Site Code(s): ${selectedBranch.siteCodes.join(', ')}  •  Low limit: ${selectedBranch.lowStockThreshold} pcs',
                    style: TextStyle(fontSize: 12.5, color: p.textMuted),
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
            _softActionButton(
              p,
              label: 'Upload Invoice (PDF)',
              icon: RemixIcons.file_pdf_2_line,
              onTap: _busy
                  ? null
                  : () => _handleUploadInvoicePdf(provider, shop, selectedBranch),
            ),
            const SizedBox(width: 10),
            AppPrimaryButton(
              label: 'Upload Sales Report (CSV / XLSX)',
              icon: RemixIcons.file_excel_2_line,
              onPressed: () {
                if (!_busy) {
                  _handleUploadSalesFile(provider, shop, selectedBranch);
                }
              },
            ),
            const SizedBox(width: 10),
            _softActionButton(
              p,
              label: 'Export CSV',
              icon: RemixIcons.download_2_line,
              onTap: summaryRows.isEmpty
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

        // Branch Selector Strip
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _branchPill(
                p,
                label: 'All Branches',
                selected: _selectedBranchId == null,
                onTap: () => setState(() => _selectedBranchId = null),
              ),
              const SizedBox(width: 8),
              for (final b in branches) ...[
                _branchPill(
                  p,
                  label: b.siteCodes.isEmpty
                      ? b.name
                      : '${b.name} (${b.siteCodes.join(', ')})',
                  selected: _selectedBranchId == b.id,
                  onTap: () => setState(() => _selectedBranchId = b.id),
                  onEdit: _selectedBranchId == b.id
                      ? () => _handleEditBranch(provider, b)
                      : null,
                  onDelete: _selectedBranchId == b.id
                      ? () => _handleDeleteBranch(provider, b)
                      : null,
                ),
                const SizedBox(width: 8),
              ],
              _softActionButton(
                p,
                label: 'Add Branch',
                icon: RemixIcons.add_line,
                compact: true,
                onTap: () => _handleAddBranch(provider, shop.id),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // KPI Row
        Row(
          children: [
            _kpiCard(
              p,
              label: 'Total Sent',
              value: '$totalSent pcs',
              icon: RemixIcons.truck_line,
              tileBg: p.tileTeal,
              iconColor: AppPalette.teal,
            ),
            const SizedBox(width: 12),
            _kpiCard(
              p,
              label: 'Total Sold',
              value: '$totalSold pcs',
              icon: RemixIcons.shopping_bag_3_line,
              tileBg: p.tileGreen,
              iconColor: AppPalette.statusGreen,
            ),
            const SizedBox(width: 12),
            _kpiCard(
              p,
              label: 'Balance Stock',
              value: '$totalBal pcs',
              icon: RemixIcons.stack_line,
              tileBg: p.tileNeutral,
              iconColor: p.tileNeutralIcon,
            ),
            const SizedBox(width: 12),
            _kpiCard(
              p,
              label: 'Needs Attention',
              value: '$alertCount',
              icon: RemixIcons.error_warning_line,
              tileBg: p.tileOrange,
              iconColor: AppPalette.orange,
            ),
          ],
        ),

        if (mismatchCount > 0 && _activeTab == 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.notifDueBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppPalette.orange.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                const Icon(RemixIcons.information_line,
                    color: AppPalette.orange, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$mismatchCount item(s) sold from Previous Delivery or have a negative balance. Upload missing older PDFs or adjust stock.',
                    style: TextStyle(fontSize: 12.5, color: p.textPrimary),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _statusFilter = StockItemStatus.previousDelivery;
                  }),
                  child: const Text('Filter Previous Delivery'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),

        // Tabs & Search/Filter Row
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _tabStrip(p, [
              'Stock Balance (${summaryRows.length})',
              'Invoices (${invoices.length})',
              'Sales Reports (${reports.length})',
              'Adjustments (${adjustments.length})',
            ]),
            if (_activeTab == 0)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 240,
                    child: _searchField(
                      p,
                      hint: 'Search article or item...',
                      onChanged: (v) => setState(() => _itemSearch = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _statusFilterDropdown(p),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Tab Body
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: p.card(radius: 16),
            clipBehavior: Clip.antiAlias,
            child: switch (_activeTab) {
              0 => _buildStockTable(
                  p, provider, shop, selectedBranch, filteredRows),
              1 => _buildInvoicesList(p, provider, invoices, branches),
              2 => _buildReportsList(p, provider, reports, branches),
              _ => _buildAdjustmentsList(p, provider, adjustments, branches),
            },
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(
    AppPalette p, {
    required String label,
    required String value,
    required IconData icon,
    required Color tileBg,
    required Color iconColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: p.card(radius: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tileBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(fontSize: 12, color: p.textMuted)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. CUSTOM STOCK TABLE (AppPalette Styled + Sortable)
  // ---------------------------------------------------------------------------

  List<BranchStockSummaryRow> _filterAndSortRows(
    List<BranchStockSummaryRow> rows,
  ) {
    final filtered = rows.where((row) {
      if (_statusFilter != null && row.status != _statusFilter) return false;
      if (_itemSearch.trim().isNotEmpty) {
        final q = _itemSearch.trim().toLowerCase();
        return row.articleCode.toLowerCase().contains(q) ||
            row.description.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final cmp = switch (_sortColumn) {
        _StockSortColumn.status => a.status.index.compareTo(b.status.index),
        _StockSortColumn.article => a.articleCode.compareTo(b.articleCode),
        _StockSortColumn.sent => a.sentQty.compareTo(b.sentQty),
        _StockSortColumn.sold => a.soldQty.compareTo(b.soldQty),
        _StockSortColumn.balance => a.balanceQty.compareTo(b.balanceQty),
      };
      return _sortAscending ? cmp : -cmp;
    });
    return filtered;
  }

  void _toggleSort(_StockSortColumn col) {
    setState(() {
      if (_sortColumn == col) {
        _sortAscending = !_sortAscending;
      } else {
        _sortColumn = col;
        _sortAscending = true;
      }
    });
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
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _itemSearch.isNotEmpty || _statusFilter != null
                ? 'No items match the current search or filter.'
                : 'No stock items yet. Upload an Invoice (PDF) or Sales Report (CSV / XLSX) above.',
            style: TextStyle(color: p.textMuted, fontSize: 13.5),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final tableWidth = constraints.maxWidth < 860 ? 860.0 : constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                // Header
                Container(
                  color: p.tableHeaderBg,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                  child: Row(
                    children: [
                      _sortHeader(p, 'ARTICLE', _StockSortColumn.article, flex: 2),
                      Expanded(
                        flex: 4,
                        child: Text(
                          'PRODUCT DESCRIPTION',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: p.headerText,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      _sortHeader(p, 'SENT', _StockSortColumn.sent,
                          flex: 1, alignRight: true),
                      _sortHeader(p, 'SOLD', _StockSortColumn.sold,
                          flex: 1, alignRight: true),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'ADJ',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: p.headerText,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      _sortHeader(p, 'BALANCE', _StockSortColumn.balance,
                          flex: 1, alignRight: true),
                      const SizedBox(width: 16),
                      _sortHeader(p, 'STATUS', _StockSortColumn.status, flex: 2),
                      SizedBox(
                        width: 84,
                        child: Text(
                          'ACTION',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: p.headerText,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.rowDivider),
                Expanded(
                  child: ListView.separated(
                    itemCount: rows.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: p.rowDivider),
                    itemBuilder: (_, i) {
                      final row = rows[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 13),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                row.articleCode,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                row.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                '${row.sentQty}',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                    fontSize: 13.5, color: p.textPrimary),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                '${row.soldQty}',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                    fontSize: 13.5, color: p.textPrimary),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                row.adjustmentQty == 0
                                    ? '0'
                                    : (row.adjustmentQty > 0
                                        ? '+${row.adjustmentQty}'
                                        : '${row.adjustmentQty}'),
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                    fontSize: 13.5, color: p.textMuted),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                '${row.balanceQty}',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: row.balanceQty < 0
                                      ? AppPalette.statusRed
                                      : p.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _stockStatusPill(context, row.status),
                              ),
                            ),
                            SizedBox(
                              width: 84,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: selectedBranch == null
                                    ? Text('All',
                                        style: TextStyle(
                                            fontSize: 12, color: p.textMuted))
                                    : InkWell(
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () => _handleAdjustRow(
                                            provider,
                                            shop.id,
                                            selectedBranch.id,
                                            row),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: p.softButtonFill,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(color: p.border),
                                          ),
                                          child: Text(
                                            'Adjust',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: p.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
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
        );
      },
    );
  }

  Widget _sortHeader(
    AppPalette p,
    String label,
    _StockSortColumn col, {
    required int flex,
    bool alignRight = false,
  }) {
    final active = _sortColumn == col;
    return Expanded(
      flex: flex,
      child: InkWell(
        onTap: () => _toggleSort(col),
        child: Row(
          mainAxisAlignment:
              alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? p.textPrimary : p.headerText,
                letterSpacing: 0.4,
              ),
            ),
            if (active) ...[
              const SizedBox(width: 4),
              Icon(
                _sortAscending
                    ? RemixIcons.arrow_up_s_fill
                    : RemixIcons.arrow_down_s_fill,
                size: 14,
                color: p.textPrimary,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stockStatusPill(BuildContext context, StockItemStatus status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (label, textColor, bgColor, borderColor, dotColor) = switch (status) {
      StockItemStatus.previousDelivery => isDark
          ? (
              'Previous Delivery',
              const Color(0xFFA78BFA),
              const Color(0x337C3AED),
              const Color(0x667C3AED),
              const Color(0xFFA78BFA),
            )
          : (
              'Previous Delivery',
              const Color(0xFF5B21B6),
              const Color(0xFFEDE9FE),
              const Color(0xFFDDD6FE),
              const Color(0xFF7C3AED),
            ),
      StockItemStatus.mismatch => isDark
          ? (
              'Mismatch',
              const Color(0xFFF87171),
              const Color(0x33F87171),
              const Color(0x66F87171),
              const Color(0xFFF87171),
            )
          : (
              'Mismatch',
              const Color(0xFF7F1D1D),
              const Color(0xFFFEE2E2),
              const Color(0xFFFCA5A5),
              const Color(0xFFDC2626),
            ),
      StockItemStatus.outOfStock => isDark
          ? (
              'Out of Stock',
              const Color(0xFF9C9DB3),
              const Color(0x3364748B),
              const Color(0x6664748B),
              const Color(0xFF9C9DB3),
            )
          : (
              'Out of Stock',
              const Color(0xFF3F3D56),
              const Color(0xFFF3F1EC),
              const Color(0xFFE4E4EA),
              const Color(0xFF7C7B8C),
            ),
      StockItemStatus.lowStock => isDark
          ? (
              'Low Stock',
              const Color(0xFFFBBF24),
              const Color(0x33FBBF24),
              const Color(0x66FBBF24),
              const Color(0xFFFBBF24),
            )
          : (
              'Low Stock',
              const Color(0xFF92400E),
              const Color(0xFFFEF3C7),
              const Color(0xFFFDE68A),
              const Color(0xFFD97706),
            ),
      StockItemStatus.healthy => isDark
          ? (
              'Healthy',
              const Color(0xFF4ADE80),
              const Color(0x3322C55E),
              const Color(0x6622C55E),
              const Color(0xFF4ADE80),
            )
          : (
              'Healthy',
              const Color(0xFF166534),
              const Color(0xFFDCFCE7),
              const Color(0xFFBBF7D0),
              const Color(0xFF16A34A),
            ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. HISTORY TABS (Invoices, Sales Reports, Adjustments)
  // ---------------------------------------------------------------------------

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
      separatorBuilder: (_, _) => Divider(height: 1, color: p.rowDivider),
      itemBuilder: (_, i) {
        final inv = invoices[i];
        final branchName = branches
                .where((b) => b.id == inv.branchId)
                .firstOrNull
                ?.name ??
            'Unknown Branch';
        return ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.tileTeal,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(RemixIcons.file_pdf_2_line,
                color: AppPalette.teal, size: 18),
          ),
          title: Text(
            '${inv.invoiceNumber}  •  $branchName',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          subtitle: Text(
            'Date: ${inv.invoiceDate ?? '-'}  •  ${inv.items.length} items  •  Total: ${inv.totalQty} pcs',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          trailing: IconButton(
            icon: const Icon(RemixIcons.delete_bin_line,
                color: AppPalette.statusRed, size: 19),
            tooltip: 'Remove Invoice',
            onPressed: () async {
              final ok = await showAppConfirmationDialog(
                context,
                title: 'Remove Invoice',
                message:
                    'Remove invoice ${inv.invoiceNumber} (${inv.totalQty} pcs)?',
                confirmLabel: 'Remove',
              );
              if (ok && mounted) {
                await provider.deleteInvoice(inv.id);
              }
            },
          ),
          children: inv.items
              .map((item) => Container(
                    color: p.chipFill.withValues(alpha: 0.45),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 9),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.articleCode} — ${item.description}',
                            style: TextStyle(
                                fontSize: 13, color: p.textPrimary),
                          ),
                        ),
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
      separatorBuilder: (_, _) => Divider(height: 1, color: p.rowDivider),
      itemBuilder: (_, i) {
        final rep = reports[i];
        final branchName = branches
                .where((b) => b.id == rep.branchId)
                .firstOrNull
                ?.name ??
            'Unknown Branch';
        return ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.tileGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(RemixIcons.file_excel_2_line,
                color: AppPalette.statusGreen, size: 18),
          ),
          title: Text(
            '${rep.fileName}  •  $branchName',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          subtitle: Text(
            'Site: ${rep.siteCode ?? '-'}  •  Period: ${rep.dateRangeStart ?? '-'} to ${rep.dateRangeEnd ?? '-'}  •  Net Sold: ${rep.totalSoldQty} pcs',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          trailing: IconButton(
            icon: const Icon(RemixIcons.delete_bin_line,
                color: AppPalette.statusRed, size: 19),
            tooltip: 'Remove Report',
            onPressed: () async {
              final ok = await showAppConfirmationDialog(
                context,
                title: 'Remove Sales Report',
                message:
                    'Remove "${rep.fileName}" for $branchName (${rep.totalSoldQty} pcs sold)?',
                confirmLabel: 'Remove',
              );
              if (ok && mounted) {
                await provider.deleteSalesReport(rep.id);
              }
            },
          ),
          children: rep.items
              .map((item) => Container(
                    color: p.chipFill.withValues(alpha: 0.45),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 9),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.articleCode} — ${item.description}',
                            style: TextStyle(
                                fontSize: 13, color: p.textPrimary),
                          ),
                        ),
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
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildAdjustmentsList(
    AppPalette p,
    WholesaleStockProvider provider,
    List<WholesaleAdjustment> adjustments,
    List<WholesaleBranch> branches,
  ) {
    if (adjustments.isEmpty) {
      return Center(
        child: Text('No manual adjustments recorded.',
            style: TextStyle(color: p.textMuted)),
      );
    }

    return ListView.separated(
      itemCount: adjustments.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: p.rowDivider),
      itemBuilder: (_, i) {
        final adj = adjustments[i];
        final branchName = branches
                .where((b) => b.id == adj.branchId)
                .firstOrNull
                ?.name ??
            'Unknown Branch';
        final deltaStr =
            adj.quantityDelta > 0 ? '+${adj.quantityDelta}' : '${adj.quantityDelta}';
        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.tileNeutral,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(RemixIcons.equalizer_line,
                color: p.tileNeutralIcon, size: 18),
          ),
          title: Text(
            '${adj.articleCode} — ${adj.description} ($deltaStr pcs)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
          subtitle: Text(
            '$branchName  •  ${adj.reason?.isNotEmpty == true ? adj.reason : 'Manual adjustment'}',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          trailing: IconButton(
            icon: const Icon(RemixIcons.delete_bin_line,
                color: AppPalette.statusRed, size: 19),
            tooltip: 'Remove Adjustment',
            onPressed: () async {
              final ok = await showAppConfirmationDialog(
                context,
                title: 'Remove Adjustment',
                message: 'Revert adjustment ($deltaStr pcs) for ${adj.articleCode}?',
                confirmLabel: 'Remove',
              );
              if (ok && mounted) {
                await provider.deleteAdjustment(adj.id);
              }
            },
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 5. SHARED STYLED UI CONTROLS
  // ---------------------------------------------------------------------------

  Widget _softActionButton(
    AppPalette p, {
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    bool compact = false,
  }) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Opacity(
        opacity: disabled ? 0.5 : 1,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 16,
            vertical: compact ? 9 : 13,
          ),
          decoration: BoxDecoration(
            color: p.softButtonFill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: compact ? 15 : 17, color: p.textPrimary),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: compact ? 12.5 : 13.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _softIconButton(
    AppPalette p, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: p.softButtonFill,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.border),
          ),
          child: Icon(icon, size: 18, color: p.textPrimary),
        ),
      ),
    );
  }

  Widget _branchPill(
    AppPalette p, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: (onEdit != null || onDelete != null) ? 6 : 9,
        ),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.darkGradient : null,
          color: selected ? null : p.chipFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.gold : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : p.textPrimary,
              ),
            ),
            if (onEdit != null) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: onEdit,
                child: const Icon(RemixIcons.edit_line,
                    size: 14, color: Colors.white70),
              ),
            ],
            if (onDelete != null) ...[
              const SizedBox(width: 6),
              InkWell(
                onTap: onDelete,
                child: const Icon(RemixIcons.delete_bin_line,
                    size: 14, color: AppColors.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tabStrip(AppPalette p, List<String> labels) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.chipFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            InkWell(
              onTap: () => setState(() => _activeTab = i),
              borderRadius: BorderRadius.circular(9),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _activeTab == i ? p.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: _activeTab == i
                      ? [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: p.isDark ? 0.25 : 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        _activeTab == i ? FontWeight.w700 : FontWeight.w500,
                    color: _activeTab == i ? p.textPrimary : p.textMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _searchField(
    AppPalette p, {
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      style: TextStyle(color: p.textPrimary, fontSize: 13.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
        prefixIcon: Icon(RemixIcons.search_line, size: 17, color: p.textMuted),
        isDense: true,
        filled: true,
        fillColor: p.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.4),
        ),
      ),
      onChanged: onChanged,
    );
  }

  Widget _statusFilterDropdown(AppPalette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<StockItemStatus?>(
          value: _statusFilter,
          dropdownColor: p.surface,
          style: TextStyle(color: p.textPrimary, fontSize: 13),
          hint: Text('All Status', style: TextStyle(color: p.textMuted)),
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
                value: StockItemStatus.outOfStock, child: Text('Out of Stock')),
            DropdownMenuItem(
                value: StockItemStatus.healthy, child: Text('Healthy')),
          ],
          onChanged: (v) => setState(() => _statusFilter = v),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. ACTIONS & UPLOAD HANDLERS
  // ---------------------------------------------------------------------------

  Future<void> _handleAddShop(WholesaleStockProvider provider) async {
    final name = await showShopFormDialog(context);
    if (name != null && mounted) {
      await provider.addShop(name);
    }
  }

  Future<void> _handleAddBranch(
      WholesaleStockProvider provider, String shopId) async {
    final res = await showBranchFormDialog(context);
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

  Future<void> _handleEditBranch(
      WholesaleStockProvider provider, WholesaleBranch branch) async {
    final res = await showBranchFormDialog(context, existing: branch);
    if (res != null && mounted) {
      await provider.updateBranch(
        branch.copyWith(
          name: res.name,
          siteCodes: res.siteCodes,
          addressKeywords: res.addressKeywords,
          lowStockThreshold: res.lowStockThreshold,
        ),
      );
    }
  }

  Future<void> _handleDeleteBranch(
      WholesaleStockProvider provider, WholesaleBranch branch) async {
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Delete Branch',
      message:
          'Delete "${branch.name}" and all its uploaded invoices and reports?',
      confirmLabel: 'Delete',
    );
    if (ok && mounted) {
      await provider.deleteBranch(branch.id);
      setState(() => _selectedBranchId = null);
    }
  }

  Future<void> _handleUploadInvoicePdf(
    WholesaleStockProvider provider,
    WholesaleShop shop,
    WholesaleBranch? selectedBranch,
  ) async {
    final branches = provider.branchesForShop(shop.id);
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

  Future<void> _handleUploadSalesFile(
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
          AppSnackBar.error(
              context, 'No valid sales rows found in ${file.name}.');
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
        AppSnackBar.error(context, 'Report parse failed: $e');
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
