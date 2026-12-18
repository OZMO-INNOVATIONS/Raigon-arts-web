import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:remixicon/remixicon.dart';
import 'package:raigon_art/core/theme/app_palette.dart';
import 'package:raigon_art/core/utils/csv_export.dart';
import 'package:raigon_art/core/widgets/app_confirmation_dialog.dart';
import 'package:raigon_art/core/widgets/app_pagination_footer.dart';
import 'package:raigon_art/core/widgets/app_primary_button.dart';
import 'package:raigon_art/core/widgets/app_snackbar.dart';
import 'package:raigon_art/features/frame_collection/models/frame_item.dart';
import 'package:raigon_art/features/frame_collection/presentation/widgets/add_frame_dialog.dart';
import 'package:raigon_art/features/frame_collection/providers/frame_collection_provider.dart';

class FrameCollectionScreen extends StatefulWidget {
  const FrameCollectionScreen({super.key});

  @override
  State<FrameCollectionScreen> createState() => _FrameCollectionScreenState();
}

class _FrameCollectionScreenState extends State<FrameCollectionScreen> {
  final _searchCtrl = TextEditingController();
  FrameCategory? _categoryFilter;
  FrameTheme? _themeFilter;
  FrameHighlight? _highlightFilter;
  FrameStatus? _statusFilter;
  FrameSortOrder _sortOrder = FrameSortOrder.newestFirst;
  int _page = 1;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FrameCollectionProvider>();
      if (!provider.initialized && !provider.isLoading) {
        provider.init();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<FrameItem> _applyFilters(List<FrameItem> all) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = all.where((f) {
      if (_categoryFilter != null && f.category != _categoryFilter) {
        return false;
      }
      if (_themeFilter != null && f.theme != _themeFilter) return false;
      if (_highlightFilter != null &&
          !f.highlights.contains(_highlightFilter)) {
        return false;
      }
      if (_statusFilter != null && f.status != _statusFilter) return false;
      if (q.isNotEmpty) {
        final hay =
            '${f.id} ${f.name} ${f.materialSpecs} ${f.category.label} ${f.theme.label}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    switch (_sortOrder) {
      case FrameSortOrder.newestFirst:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case FrameSortOrder.oldestFirst:
        filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case FrameSortOrder.priceLowToHigh:
        filtered.sort((a, b) => a.sellingPrice.compareTo(b.sellingPrice));
      case FrameSortOrder.priceHighToLow:
        filtered.sort((a, b) => b.sellingPrice.compareTo(a.sellingPrice));
    }
    return filtered;
  }

  Future<void> _exportCsv(
    FrameCollectionProvider provider,
    List<FrameItem> items,
  ) async {
    try {
      final csv = provider.buildCsv(items);
      await downloadCsv('raigon_frames_catalog.csv', csv);
      if (mounted) {
        AppSnackBar.success(context, 'Exported ${items.length} frames to CSV.');
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.error(context, 'Could not export CSV.');
      }
    }
  }

  Future<void> _confirmDelete(
    FrameCollectionProvider provider,
    FrameItem item,
  ) async {
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Delete Frame',
      message: 'Remove "${item.name}" (${item.id}) from the catalog?',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: RemixIcons.delete_bin_line,
    );
    if (!ok || !mounted) return;
    provider.deleteFrame(item.id);
    AppSnackBar.success(context, 'Deleted "${item.name}".');
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final provider = context.watch<FrameCollectionProvider>();
    final filtered = _applyFilters(provider.frames);
    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 999999);
    final currentPage = _page.clamp(1, totalPages);
    final startIdx = (currentPage - 1) * _pageSize;
    final pageItems = filtered.skip(startIdx).take(_pageSize).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(p, provider, filtered),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildToolbar(p),
                  Expanded(
                    child: SingleChildScrollView(
                      child: _buildTable(p, provider, pageItems),
                    ),
                  ),
                  AppPaginationFooter(
                    totalItems: filtered.length,
                    page: currentPage,
                    pageSize: _pageSize,
                    itemLabel: 'frames',
                    onPageChanged: (next) => setState(() => _page = next),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    AppPalette p,
    FrameCollectionProvider provider,
    List<FrameItem> filtered,
  ) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Frames Catalog',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Manage photo frames, 3D shadow boxes, pricing, highlights & themes',
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => _exportCsv(provider, filtered),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        RemixIcons.file_download_line,
                        size: 16,
                        color: p.textPrimary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Export CSV',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              AppPrimaryButton(
                label: 'Create Frame',
                icon: RemixIcons.add_box_line,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                onPressed: () => showAddFrameDialog(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final searchBox = SizedBox(
            width: 260,
            height: 38,
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() => _page = 1),
              style: TextStyle(fontSize: 13, color: p.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search frame name, ID, religion...',
                hintStyle: TextStyle(fontSize: 12.5, color: p.textMuted),
                prefixIcon: Icon(
                  RemixIcons.search_line,
                  size: 16,
                  color: p.textMuted,
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 36),
                filled: true,
                fillColor: p.surface,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFC6A44C)),
                ),
              ),
            ),
          );

          final filters = [
            searchBox,
            _filterMenu<FrameCategory?>(
              p: p,
              value: _categoryFilter,
              width: 175,
              items: [null, ...FrameCategory.values],
              labelOf: (v) => v?.label ?? 'All Categories',
              onChanged: (v) => setState(() {
                _categoryFilter = v;
                _page = 1;
              }),
            ),
            _filterMenu<FrameTheme?>(
              p: p,
              value: _themeFilter,
              width: 193,
              items: [null, ...FrameTheme.values],
              labelOf: (v) => v?.label ?? 'All Themes / Religion',
              onChanged: (v) => setState(() {
                _themeFilter = v;
                _page = 1;
              }),
            ),
            _filterMenu<FrameHighlight?>(
              p: p,
              value: _highlightFilter,
              width: 149,
              items: [null, ...FrameHighlight.values],
              labelOf: (v) => v?.label ?? 'All Highlights',
              onChanged: (v) => setState(() {
                _highlightFilter = v;
                _page = 1;
              }),
            ),
            _filterMenu<FrameStatus?>(
              p: p,
              value: _statusFilter,
              width: 139,
              items: [null, ...FrameStatus.values],
              labelOf: (v) => v?.label ?? 'All Statuses',
              onChanged: (v) => setState(() {
                _statusFilter = v;
                _page = 1;
              }),
            ),
          ];

          final sortDrop = _filterMenu<FrameSortOrder>(
            p: p,
            value: _sortOrder,
            width: 174,
            items: FrameSortOrder.values,
            labelOf: (v) => v.label,
            onChanged: (v) => setState(() => _sortOrder = v),
          );

          if (constraints.maxWidth >= 1080) {
            return Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: filters,
                  ),
                ),
                const SizedBox(width: 12),
                sortDrop,
              ],
            );
          }

          return Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [...filters, sortDrop],
          );
        },
      ),
    );
  }

  Widget _filterMenu<T>({
    required AppPalette p,
    required T value,
    required double width,
    required List<T> items,
    required String Function(T) labelOf,
    required ValueChanged<T> onChanged,
  }) {
    return PopupMenuButton<int>(
      tooltip: '',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border),
      ),
      onSelected: (index) => onChanged(items[index]),
      itemBuilder: (_) => [
        for (int i = 0; i < items.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 40,
            child: Text(
              labelOf(items[i]),
              style: TextStyle(
                fontSize: 13,
                fontWeight: items[i] == value ? FontWeight.w600 : FontWeight.w400,
                color: p.textPrimary,
              ),
            ),
          ),
      ],
      child: Container(
        width: width,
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
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(RemixIcons.arrow_down_s_line, size: 15, color: p.textPrimary),
          ],
        ),
      ),
    );
  }

  Widget _buildTable(
    AppPalette p,
    FrameCollectionProvider provider,
    List<FrameItem> items,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tableWidth = constraints.maxWidth > 980
            ? constraints.maxWidth
            : 980.0;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                Container(
                  color: p.tableHeaderBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      _headerCell(p, 'FRAME ID', flex: 14),
                      _headerCell(p, 'FRAME NAME', flex: 44),
                      _headerCell(p, 'CATEGORY', flex: 23),
                      _headerCell(p, 'RELIGION / THEME', flex: 23),
                      _headerCell(p, 'HIGHLIGHTS', flex: 37),
                      _headerCell(p, 'PRICE', flex: 21),
                      _headerCell(p, 'STATUS', flex: 20),
                      _headerCell(p, 'ACTIONS', flex: 22, alignRight: true),
                    ],
                  ),
                ),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Column(
                      children: [
                        Icon(
                          RemixIcons.gallery_line,
                          size: 32,
                          color: p.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No frames match your filters.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final item in items) _buildRow(p, provider, item),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _headerCell(
    AppPalette p,
    String text, {
    required int flex,
    bool alignRight = false,
  }) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: p.headerText,
        ),
      ),
    );
  }

  Widget _buildRow(
    AppPalette p,
    FrameCollectionProvider provider,
    FrameItem item,
  ) {
    final isPublished = item.status == FrameStatus.published;
    final hasDiscount = item.oldMrp != null && item.oldMrp! > item.sellingPrice;

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.rowDivider)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Expanded(
            flex: 14,
            child: Text(
              item.id,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ),
          Expanded(
            flex: 44,
            child: Row(
              children: [
                _FrameThumb(item: item),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.materialSpecs,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 23,
            child: Text(
              item.category.label,
              style: TextStyle(fontSize: 13, color: p.textPrimary),
            ),
          ),
          Expanded(
            flex: 23,
            child: Text(
              item.theme.label,
              style: TextStyle(fontSize: 13, color: p.textPrimary),
            ),
          ),
          Expanded(
            flex: 37,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final h in item.highlights)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: h.bgColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: h.fgColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          h.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: h.fgColor,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 21,
            child: Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  formatFrameInr(item.sellingPrice),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: hasDiscount
                        ? const Color(0xFFD94848)
                        : p.textPrimary,
                  ),
                ),
                if (hasDiscount)
                  Text(
                    formatFrameInr(item.oldMrp!),
                    style: TextStyle(
                      fontSize: 12,
                      decoration: TextDecoration.lineThrough,
                      color: p.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 20,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isPublished
                      ? const Color(0xFFE7F7ED)
                      : const Color(0xFFFEF3DB),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isPublished
                            ? const Color(0xFF1E9E54)
                            : const Color(0xFFC88A1E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.status.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isPublished
                            ? const Color(0xFF1E9E54)
                            : const Color(0xFFC88A1E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            flex: 22,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                InkWell(
                  onTap: () {
                    provider.toggleStatus(item.id);
                    AppSnackBar.success(
                      context,
                      isPublished
                          ? '"${item.name}" moved to Draft.'
                          : '"${item.name}" published.',
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isPublished
                          ? const Color(0xFFE7F7ED)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      RemixIcons.check_line,
                      size: 16,
                      color: isPublished
                          ? const Color(0xFF1E9E54)
                          : p.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _actionIcon(
                  icon: RemixIcons.pencil_line,
                  color: p.textPrimary,
                  tooltip: 'Edit frame',
                  onTap: () => showEditFrameDialog(context, item),
                ),
                const SizedBox(width: 6),
                _actionIcon(
                  icon: RemixIcons.delete_bin_line,
                  color: p.textPrimary,
                  tooltip: 'Delete frame',
                  onTap: () => _confirmDelete(provider, item),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionIcon({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

class _FrameThumb extends StatelessWidget {
  const _FrameThumb({required this.item});

  final FrameItem item;

  Color _tint() {
    switch (item.theme) {
      case FrameTheme.christian:
      case FrameTheme.muslim:
        return const Color(0xFFD4A63A);
      case FrameTheme.hindu:
      case FrameTheme.artwork:
        return const Color(0xFFD9544F);
      case FrameTheme.natureKerala:
        return const Color(0xFF3FA66B);
      case FrameTheme.familyCollage:
        return const Color(0xFF9A6B45);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final tint = _tint();

    return Container(
      width: 42,
      height: 42,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: p.chipFill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border),
      ),
      child: item.imageBytes != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Image.memory(item.imageBytes!, fit: BoxFit.cover),
            )
          : (item.imageUrl != null && item.imageUrl!.startsWith('http'))
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Image.network(item.imageUrl!, fit: BoxFit.cover),
                )
              : (item.svgMarkup != null && item.svgMarkup!.isNotEmpty)
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SvgPicture.string(
                    item.svgMarkup!,
                    fit: BoxFit.contain,
                  ),
                )
              : Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: p.border),
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Icon(RemixIcons.landscape_line, size: 12, color: tint),
              ),
            ),
    );
  }
}
