import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:raigon_art/features/wholesale_stock/models/wholesale_stock_models.dart';

class WholesaleStockSnapshot {
  const WholesaleStockSnapshot({
    required this.shops,
    required this.branches,
    required this.invoices,
    required this.reports,
    required this.adjustments,
  });

  final List<WholesaleShop> shops;
  final List<WholesaleBranch> branches;
  final List<WholesaleInvoice> invoices;
  final List<WholesaleSalesReport> reports;
  final List<WholesaleAdjustment> adjustments;

  static const empty = WholesaleStockSnapshot(
    shops: [],
    branches: [],
    invoices: [],
    reports: [],
    adjustments: [],
  );
}

class WholesaleStockService {
  WholesaleStockService._();
  static final WholesaleStockService instance = WholesaleStockService._();

  static const String _shopsKey = 'raigon_wholesale_shops_v1';
  static const String _branchesKey = 'raigon_wholesale_branches_v1';
  static const String _invoicesKey = 'raigon_wholesale_invoices_v1';
  static const String _reportsKey = 'raigon_wholesale_reports_v1';
  static const String _adjustmentsKey = 'raigon_wholesale_adjustments_v1';

  SupabaseClient? get _supabase {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<WholesaleStockSnapshot> loadAll() async {
    final local = await _loadLocal();
    final client = _supabase;
    if (client == null) return local;

    try {
      final results = await Future.wait([
        client.from('wholesale_shops').select().order('created_at'),
        client.from('wholesale_branches').select().order('created_at'),
        client.from('wholesale_invoices').select().order('uploaded_at', ascending: false),
        client.from('wholesale_sales_reports').select().order('uploaded_at', ascending: false),
        client.from('wholesale_adjustments').select().order('created_at', ascending: false),
      ]);

      final remote = WholesaleStockSnapshot(
        shops: (results[0] as List)
            .map((e) => WholesaleShop.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        branches: (results[1] as List)
            .map((e) => WholesaleBranch.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        invoices: (results[2] as List)
            .map((e) => WholesaleInvoice.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        reports: (results[3] as List)
            .map((e) => WholesaleSalesReport.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        adjustments: (results[4] as List)
            .map((e) => WholesaleAdjustment.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

      final merged = WholesaleStockSnapshot(
        shops: _mergeById(local.shops, remote.shops, (e) => e.id),
        branches: _mergeById(local.branches, remote.branches, (e) => e.id),
        invoices: _mergeById(local.invoices, remote.invoices, (e) => e.id),
        reports: _mergeById(local.reports, remote.reports, (e) => e.id),
        adjustments: _mergeById(local.adjustments, remote.adjustments, (e) => e.id),
      );
      await _saveLocal(merged);
      return merged;
    } catch (e) {
      debugPrint('[WholesaleStockService] Remote sync skipped: $e');
      return local;
    }
  }

  Future<void> saveLocal(WholesaleStockSnapshot snapshot) => _saveLocal(snapshot);

  Future<void> upsertShop(WholesaleShop shop) async {
    await _tryRemote((c) => c.from('wholesale_shops').upsert(shop.toJson()));
  }

  Future<void> deleteShop(String shopId) async {
    await _tryRemote((c) => c.from('wholesale_shops').delete().eq('id', shopId));
  }

  Future<void> upsertBranch(WholesaleBranch branch) async {
    await _tryRemote((c) => c.from('wholesale_branches').upsert(branch.toJson()));
  }

  Future<void> deleteBranch(String branchId) async {
    await _tryRemote((c) => c.from('wholesale_branches').delete().eq('id', branchId));
  }

  Future<void> insertInvoice(WholesaleInvoice invoice) async {
    await _tryRemote((c) => c.from('wholesale_invoices').upsert(invoice.toJson()));
  }

  Future<void> deleteInvoice(String invoiceId) async {
    await _tryRemote((c) => c.from('wholesale_invoices').delete().eq('id', invoiceId));
  }

  Future<void> insertSalesReport(WholesaleSalesReport report) async {
    await _tryRemote((c) => c.from('wholesale_sales_reports').upsert(report.toJson()));
  }

  Future<void> deleteSalesReport(String reportId) async {
    await _tryRemote((c) => c.from('wholesale_sales_reports').delete().eq('id', reportId));
  }

  Future<void> insertAdjustment(WholesaleAdjustment adjustment) async {
    await _tryRemote((c) => c.from('wholesale_adjustments').upsert(adjustment.toJson()));
  }

  Future<void> deleteAdjustment(String adjustmentId) async {
    await _tryRemote((c) => c.from('wholesale_adjustments').delete().eq('id', adjustmentId));
  }

  Future<void> _tryRemote(Future<dynamic> Function(SupabaseClient client) op) async {
    final client = _supabase;
    if (client == null) return;
    try {
      await op(client);
    } catch (e) {
      debugPrint('[WholesaleStockService] Remote write skipped: $e');
    }
  }

  Future<WholesaleStockSnapshot> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    return WholesaleStockSnapshot(
      shops: _decodeList(prefs.getString(_shopsKey), WholesaleShop.fromJson),
      branches: _decodeList(prefs.getString(_branchesKey), WholesaleBranch.fromJson),
      invoices: _decodeList(prefs.getString(_invoicesKey), WholesaleInvoice.fromJson),
      reports: _decodeList(prefs.getString(_reportsKey), WholesaleSalesReport.fromJson),
      adjustments: _decodeList(prefs.getString(_adjustmentsKey), WholesaleAdjustment.fromJson),
    );
  }

  Future<void> _saveLocal(WholesaleStockSnapshot s) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString(_shopsKey, jsonEncode(s.shops.map((e) => e.toJson()).toList())),
      prefs.setString(_branchesKey, jsonEncode(s.branches.map((e) => e.toJson()).toList())),
      prefs.setString(_invoicesKey, jsonEncode(s.invoices.map((e) => e.toJson()).toList())),
      prefs.setString(_reportsKey, jsonEncode(s.reports.map((e) => e.toJson()).toList())),
      prefs.setString(_adjustmentsKey, jsonEncode(s.adjustments.map((e) => e.toJson()).toList())),
    ]);
  }

  List<T> _decodeList<T>(String? raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  List<T> _mergeById<T>(
    List<T> local,
    List<T> remote,
    String Function(T) idOf,
  ) {
    final map = <String, T>{};
    for (final item in local) {
      map[idOf(item)] = item;
    }
    for (final item in remote) {
      map[idOf(item)] = item;
    }
    return map.values.toList();
  }
}
