import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:raigon_art/features/frame_collection/models/frame_item.dart';

class FrameCollectionProvider extends ChangeNotifier {
  final List<FrameItem> _frames = [];
  int _nextIdNumber = 901;
  bool _initialized = false;
  bool _isLoading = false;
  String? _error;

  List<FrameItem> get frames => List.unmodifiable(_frames);
  bool get initialized => _initialized;
  bool get isLoading => _isLoading;
  String? get error => _error;

  SupabaseClient? get _supabase {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<void> init() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final client = _supabase;
      if (client != null) {
        final rows = await client
            .from('frame_collection')
            .select()
            .order('created_at', ascending: false);

        _frames
          ..clear()
          ..addAll(
            (rows as List)
                .map((r) => FrameItem.fromSupabaseMap(
                      Map<String, dynamic>.from(r as Map),
                    )),
          );
        _syncNextIdNumber();
      }
      _initialized = true;
    } catch (e) {
      debugPrint('[FrameCollectionProvider] Supabase fetch notice: $e');
      _error = e.toString();
      _initialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _syncNextIdNumber() {
    var maxNum = 900;
    for (final f in _frames) {
      final match = RegExp(r'(\d+)$').firstMatch(f.id);
      if (match != null) {
        final n = int.tryParse(match.group(1)!) ?? 0;
        if (n > maxNum) maxNum = n;
      }
    }
    _nextIdNumber = maxNum + 1;
  }

  FrameItem addFrame({
    required String name,
    required String materialSpecs,
    required FrameCategory category,
    required FrameTheme theme,
    required List<FrameHighlight> highlights,
    required List<FrameFinish> finishes,
    required int sellingPrice,
    int? oldMrp,
    required FrameStatus status,
    Uint8List? imageBytes,
    bool isSampleImage = false,
  }) {
    final item = FrameItem(
      id: 'RA-${_nextIdNumber++}',
      name: name.trim(),
      materialSpecs: materialSpecs.trim(),
      category: category,
      theme: theme,
      highlights: List.of(highlights),
      finishes: finishes.isEmpty ? [FrameFinish.gold] : List.of(finishes),
      sellingPrice: sellingPrice,
      oldMrp: oldMrp,
      status: status,
      createdAt: DateTime.now(),
      imageBytes: imageBytes,
      isSampleImage: isSampleImage,
    );
    _frames.insert(0, item);
    notifyListeners();

    _upsertRemote(item);
    return item;
  }

  void updateFrame(FrameItem updated) {
    final idx = _frames.indexWhere((f) => f.id == updated.id);
    if (idx == -1) return;
    _frames[idx] = updated;
    notifyListeners();

    _upsertRemote(updated);
  }

  void toggleStatus(String id) {
    final idx = _frames.indexWhere((f) => f.id == id);
    if (idx == -1) return;
    final current = _frames[idx];
    final updated = current.copyWith(
      status: current.status == FrameStatus.published
          ? FrameStatus.draft
          : FrameStatus.published,
    );
    _frames[idx] = updated;
    notifyListeners();

    _upsertRemote(updated);
  }

  void deleteFrame(String id) {
    _frames.removeWhere((f) => f.id == id);
    notifyListeners();

    _deleteRemote(id);
  }

  Future<void> _upsertRemote(FrameItem item) async {
    final client = _supabase;
    if (client == null) return;
    try {
      var toSave = item;
      if (item.imageBytes != null) {
        final uploadedUrl = await _uploadFrameImage(
          client,
          item.id,
          item.imageBytes!,
        );
        if (uploadedUrl != null) {
          toSave = item.copyWith(imageUrl: uploadedUrl);
          final idx = _frames.indexWhere((f) => f.id == item.id);
          if (idx != -1) {
            _frames[idx] = toSave;
            notifyListeners();
          }
        }
      }
      await client.from('frame_collection').upsert(toSave.toSupabaseMap());
    } catch (e) {
      debugPrint('[FrameCollectionProvider] Supabase upsert notice: $e');
    }
  }

  Future<String?> _uploadFrameImage(
    SupabaseClient client,
    String frameId,
    Uint8List bytes,
  ) async {
    try {
      final path =
          'frames/${frameId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await client.storage.from('frame-collection').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
      return client.storage.from('frame-collection').getPublicUrl(path);
    } catch (e) {
      debugPrint('[FrameCollectionProvider] Storage upload notice: $e');
      return null;
    }
  }

  Future<void> _deleteRemote(String id) async {
    final client = _supabase;
    if (client == null) return;
    try {
      await client.from('frame_collection').delete().eq('id', id);
    } catch (e) {
      debugPrint('[FrameCollectionProvider] Supabase delete notice: $e');
    }
  }

  String buildCsv(List<FrameItem> items) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final buf = StringBuffer()
      ..writeln(
        'Frame ID,Frame Name,Material & Specs,Category,Religion / Theme,Highlights,Finishes,Selling Price,Old MRP,Status',
      );
    for (final f in items) {
      buf.writeln(
        [
          esc(f.id),
          esc(f.name),
          esc(f.materialSpecs),
          esc(f.category.label),
          esc(f.theme.label),
          esc(f.highlights.map((h) => h.label).join(' | ')),
          esc(f.finishes.map((fn) => fn.label).join(' | ')),
          f.sellingPrice,
          f.oldMrp ?? '',
          esc(f.status.label),
        ].join(','),
      );
    }
    return buf.toString();
  }
}
