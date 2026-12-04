import 'package:flutter/foundation.dart';
import 'package:raigon_art/features/wholesale_stock/models/wholesale_stock_models.dart';
import 'package:raigon_art/features/wholesale_stock/services/wholesale_stock_service.dart';

class WholesaleStockProvider extends ChangeNotifier {
  final WholesaleStockService _service = WholesaleStockService.instance;

  List<WholesaleShop> _shops = [];
  List<WholesaleBranch> _branches = [];
  List<WholesaleInvoice> _invoices = [];
  List<WholesaleSalesReport> _reports = [];
  List<WholesaleAdjustment> _adjustments = [];

  bool _loading = false;
  bool _initialized = false;

  List<WholesaleShop> get shops => List.unmodifiable(_shops);
  List<WholesaleBranch> get branches => List.unmodifiable(_branches);
  List<WholesaleInvoice> get invoices => List.unmodifiable(_invoices);
  List<WholesaleSalesReport> get reports => List.unmodifiable(_reports);
  List<WholesaleAdjustment> get adjustments => List.unmodifiable(_adjustments);
  bool get loading => _loading;

  Future<void> init({bool force = false}) async {
    if (_initialized && !force) return;
    _loading = true;
    notifyListeners();

    final snapshot = await _service.loadAll();
    _shops = snapshot.shops;
    _branches = snapshot.branches;
    _invoices = snapshot.invoices;
    _reports = snapshot.reports;
    _adjustments = snapshot.adjustments;
    _initialized = true;
    _loading = false;
    notifyListeners();
  }

  List<WholesaleBranch> branchesForShop(String shopId) =>
      _branches.where((b) => b.shopId == shopId).toList();

  List<WholesaleInvoice> invoicesForBranch(String branchId) =>
      _invoices.where((i) => i.branchId == branchId).toList();

  List<WholesaleInvoice> invoicesForShop(String shopId) =>
      _invoices.where((i) => i.shopId == shopId).toList();

  List<WholesaleSalesReport> reportsForBranch(String branchId) =>
      _reports.where((r) => r.branchId == branchId).toList();

  List<WholesaleSalesReport> reportsForShop(String shopId) =>
      _reports.where((r) => r.shopId == shopId).toList();

  List<WholesaleAdjustment> adjustmentsForBranch(String branchId) =>
      _adjustments.where((a) => a.branchId == branchId).toList();

  List<WholesaleAdjustment> adjustmentsForShop(String shopId) =>
      _adjustments.where((a) => a.shopId == shopId).toList();

  WholesaleBranch? findBranchBySiteCode(String shopId, String siteCode) {
    final code = siteCode.trim().toLowerCase();
    for (final b in branchesForShop(shopId)) {
      if (b.siteCodes.any((c) => c.trim().toLowerCase() == code)) {
        return b;
      }
    }
    return null;
  }

  WholesaleBranch? matchBranchByConsignee(String shopId, String consigneeText) {
    final lower = consigneeText.toLowerCase();
    if (lower.isEmpty) return null;
    for (final b in branchesForShop(shopId)) {
      if (lower.contains(b.name.toLowerCase())) return b;
      for (final kw in b.addressKeywords) {
        if (kw.trim().isNotEmpty && lower.contains(kw.trim().toLowerCase())) {
          return b;
        }
      }
    }
    return null;
  }

  bool isDuplicateInvoice(String shopId, String invoiceNumber) {
    final normalized = invoiceNumber.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _invoices.any(
      (inv) =>
          inv.shopId == shopId &&
          inv.invoiceNumber.trim().toLowerCase() == normalized,
    );
  }

  bool isDuplicateReport(String branchId, String fileHash) {
    return _reports.any(
      (r) => r.branchId == branchId && r.fileHash == fileHash,
    );
  }

  Future<WholesaleShop> addShop(String name) async {
    final shop = WholesaleShop(
      id: 'shop_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      createdAt: DateTime.now(),
    );
    _shops = [..._shops, shop];
    await _persistLocal();
    notifyListeners();
    await _service.upsertShop(shop);
    return shop;
  }

  Future<void> updateShop(String shopId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final idx = _shops.indexWhere((s) => s.id == shopId);
    if (idx == -1) return;
    final updated = _shops[idx].copyWith(name: trimmed);
    _shops = [..._shops]..[idx] = updated;
    await _persistLocal();
    notifyListeners();
    await _service.upsertShop(updated);
  }

  Future<void> deleteShop(String shopId) async {
    _shops = _shops.where((s) => s.id != shopId).toList();
    _branches = _branches.where((b) => b.shopId != shopId).toList();
    _invoices = _invoices.where((i) => i.shopId != shopId).toList();
    _reports = _reports.where((r) => r.shopId != shopId).toList();
    _adjustments = _adjustments.where((a) => a.shopId != shopId).toList();
    await _persistLocal();
    notifyListeners();
    await _service.deleteShop(shopId);
  }

  Future<WholesaleBranch> addBranch({
    required String shopId,
    required String name,
    List<String> siteCodes = const [],
    List<String> addressKeywords = const [],
    int lowStockThreshold = 5,
  }) async {
    final branch = WholesaleBranch(
      id: 'branch_${DateTime.now().microsecondsSinceEpoch}',
      shopId: shopId,
      name: name.trim(),
      siteCodes: siteCodes.where((e) => e.trim().isNotEmpty).toList(),
      addressKeywords:
          addressKeywords.where((e) => e.trim().isNotEmpty).toList(),
      lowStockThreshold: lowStockThreshold,
      createdAt: DateTime.now(),
    );
    _branches = [..._branches, branch];
    await _persistLocal();
    notifyListeners();
    await _service.upsertBranch(branch);
    return branch;
  }

  Future<void> updateBranch(WholesaleBranch updated) async {
    final idx = _branches.indexWhere((b) => b.id == updated.id);
    if (idx == -1) return;
    _branches = [..._branches]..[idx] = updated;
    await _persistLocal();
    notifyListeners();
    await _service.upsertBranch(updated);
  }

  Future<void> linkSiteCodeToBranch(String branchId, String siteCode) async {
    final trimmed = siteCode.trim();
    if (trimmed.isEmpty) return;
    final idx = _branches.indexWhere((b) => b.id == branchId);
    if (idx == -1) return;

    final existing = _branches[idx];
    if (existing.siteCodes.contains(trimmed)) return;

    final updated = existing.copyWith(
      siteCodes: [...existing.siteCodes, trimmed],
    );
    _branches = [..._branches]..[idx] = updated;
    await _persistLocal();
    notifyListeners();
    await _service.upsertBranch(updated);
  }

  Future<void> deleteBranch(String branchId) async {
    _branches = _branches.where((b) => b.id != branchId).toList();
    _invoices = _invoices.where((i) => i.branchId != branchId).toList();
    _reports = _reports.where((r) => r.branchId != branchId).toList();
    _adjustments = _adjustments.where((a) => a.branchId != branchId).toList();
    await _persistLocal();
    notifyListeners();
    await _service.deleteBranch(branchId);
  }

  Future<void> addInvoice(WholesaleInvoice invoice) async {
    _invoices = [invoice, ..._invoices];
    await _persistLocal();
    notifyListeners();
    await _service.insertInvoice(invoice);
  }

  Future<void> deleteInvoice(String invoiceId) async {
    _invoices = _invoices.where((i) => i.id != invoiceId).toList();
    await _persistLocal();
    notifyListeners();
    await _service.deleteInvoice(invoiceId);
  }

  Future<void> addSalesReport(WholesaleSalesReport report) async {
    _reports = [report, ..._reports];
    await _persistLocal();
    notifyListeners();
    await _service.insertSalesReport(report);
  }

  Future<void> deleteSalesReport(String reportId) async {
    _reports = _reports.where((r) => r.id != reportId).toList();
    await _persistLocal();
    notifyListeners();
    await _service.deleteSalesReport(reportId);
  }

  Future<void> addAdjustment(WholesaleAdjustment adjustment) async {
    _adjustments = [adjustment, ..._adjustments];
    await _persistLocal();
    notifyListeners();
    await _service.insertAdjustment(adjustment);
  }

  Future<void> deleteAdjustment(String adjustmentId) async {
    _adjustments = _adjustments.where((a) => a.id != adjustmentId).toList();
    await _persistLocal();
    notifyListeners();
    await _service.deleteAdjustment(adjustmentId);
  }

  List<BranchStockSummaryRow> computeBranchSummary(String branchId) {
    final branch = _branches.where((b) => b.id == branchId).firstOrNull;
    final threshold = branch?.lowStockThreshold ?? 5;

    return _computeSummary(
      invoices: invoicesForBranch(branchId),
      reports: reportsForBranch(branchId),
      adjustments: adjustmentsForBranch(branchId),
      lowStockThreshold: threshold,
    );
  }

  List<BranchStockSummaryRow> computeShopSummary(String shopId) {
    return _computeSummary(
      invoices: invoicesForShop(shopId),
      reports: reportsForShop(shopId),
      adjustments: _adjustments.where((a) => a.shopId == shopId).toList(),
      lowStockThreshold: 5,
    );
  }

  List<BranchStockSummaryRow> _computeSummary({
    required List<WholesaleInvoice> invoices,
    required List<WholesaleSalesReport> reports,
    required List<WholesaleAdjustment> adjustments,
    required int lowStockThreshold,
  }) {
    final Map<String, _StockAcc> map = {};

    for (final inv in invoices) {
      for (final item in inv.items) {
        final acc = map.putIfAbsent(
          item.articleCode,
          () => _StockAcc(item.articleCode, item.description),
        );
        acc.sent += item.quantity;
        if (acc.description.isEmpty && item.description.isNotEmpty) {
          acc.description = item.description;
        }
      }
    }

    for (final rep in reports) {
      for (final item in rep.items) {
        final acc = map.putIfAbsent(
          item.articleCode,
          () => _StockAcc(item.articleCode, item.description),
        );
        acc.sold += item.quantity;
        if (acc.description.isEmpty && item.description.isNotEmpty) {
          acc.description = item.description;
        }
      }
    }

    for (final adj in adjustments) {
      final acc = map.putIfAbsent(
        adj.articleCode,
        () => _StockAcc(adj.articleCode, adj.description),
      );
      acc.adjustment += adj.quantityDelta;
    }

    final rows = map.values.map((acc) {
      final balance = acc.sent + acc.adjustment - acc.sold;
      final StockItemStatus status;
      if (acc.sent == 0 && acc.adjustment == 0 && acc.sold > 0) {
        status = StockItemStatus.previousDelivery;
      } else if (balance < 0) {
        status = StockItemStatus.mismatch;
      } else if (balance == 0) {
        status = StockItemStatus.outOfStock;
      } else if (balance <= lowStockThreshold) {
        status = StockItemStatus.lowStock;
      } else {
        status = StockItemStatus.healthy;
      }

      return BranchStockSummaryRow(
        articleCode: acc.articleCode,
        description: acc.description,
        sentQty: acc.sent,
        soldQty: acc.sold,
        adjustmentQty: acc.adjustment,
        balanceQty: balance,
        status: status,
      );
    }).toList();

    rows.sort((a, b) => a.status.index.compareTo(b.status.index));
    return rows;
  }

  Future<void> _persistLocal() async {
    await _service.saveLocal(
      WholesaleStockSnapshot(
        shops: _shops,
        branches: _branches,
        invoices: _invoices,
        reports: _reports,
        adjustments: _adjustments,
      ),
    );
  }
}

class _StockAcc {
  _StockAcc(this.articleCode, this.description);

  final String articleCode;
  String description;
  int sent = 0;
  int sold = 0;
  int adjustment = 0;
}
