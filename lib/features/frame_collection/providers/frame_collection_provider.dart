import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:raigon_art/features/frame_collection/models/frame_item.dart';

class FrameCollectionProvider extends ChangeNotifier {
  final List<FrameItem> _frames = _seedFrames();
  int _nextIdNumber = 907;

  List<FrameItem> get frames => List.unmodifiable(_frames);

  FrameItem? byId(String id) {
    final idx = _frames.indexWhere((f) => f.id == id);
    return idx == -1 ? null : _frames[idx];
  }

  static List<FrameItem> _seedFrames() {
    // Relative to "now" so frames created later always sort above the seeds
    // in "Newest First" (a hard-coded date breaks if the clock differs).
    final now = DateTime.now();
    return [
      FrameItem(
        id: 'RA-901',
        name: 'Resurrection Gold Frame',
        materialSpecs: 'Antique Gold Leaf • UV Glass',
        category: FrameCategory.photoFrames,
        theme: FrameTheme.christian,
        highlights: [FrameHighlight.isNew, FrameHighlight.popular],
        finishes: [FrameFinish.gold],
        sellingPrice: 3499,
        status: FrameStatus.published,
        createdAt: now.subtract(const Duration(minutes: 1)),
      ),
      FrameItem(
        id: 'RA-902',
        name: 'Devi Mantra Gold Frame',
        materialSpecs: 'Temple Gold Finish • Sacred Print',
        category: FrameCategory.photoFrames,
        theme: FrameTheme.hindu,
        highlights: [FrameHighlight.bestSale],
        finishes: [FrameFinish.gold],
        sellingPrice: 1499,
        oldMrp: 1999,
        status: FrameStatus.published,
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
      FrameItem(
        id: 'RA-903',
        name: '3D Lykan Supercar Box',
        materialSpecs: 'Deep Matte Shadow Box • Diecast 3D',
        category: FrameCategory.shadowBoxes,
        theme: FrameTheme.artwork,
        highlights: [FrameHighlight.highDemand],
        finishes: [FrameFinish.matteBlack],
        sellingPrice: 2890,
        status: FrameStatus.published,
        createdAt: now.subtract(const Duration(minutes: 3)),
      ),
      FrameItem(
        id: 'RA-904',
        name: 'Bismillah Calligraphic Frame',
        materialSpecs: 'Matte Onyx Border • Gold Foil',
        category: FrameCategory.photoFrames,
        theme: FrameTheme.muslim,
        highlights: [FrameHighlight.bestSale, FrameHighlight.highDemand],
        finishes: [FrameFinish.matteBlack, FrameFinish.gold],
        sellingPrice: 1890,
        oldMrp: 2390,
        status: FrameStatus.published,
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
      FrameItem(
        id: 'RA-905',
        name: 'Backlit Lotus Wall Mural',
        materialSpecs: 'Warm LED Backlit • Teak Profile',
        category: FrameCategory.wallArtMurals,
        theme: FrameTheme.natureKerala,
        highlights: [FrameHighlight.popular],
        finishes: [FrameFinish.solidTeak],
        sellingPrice: 8900,
        oldMrp: 10500,
        status: FrameStatus.published,
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
      FrameItem(
        id: 'RA-906',
        name: 'Solid Teak Family Collage',
        materialSpecs: 'Seasoned Kerala Teak • 5-Grid',
        category: FrameCategory.frameMaterials,
        theme: FrameTheme.familyCollage,
        highlights: [FrameHighlight.isNew],
        finishes: [FrameFinish.solidTeak],
        sellingPrice: 2450,
        status: FrameStatus.draft,
        createdAt: now.subtract(const Duration(minutes: 6)),
      ),
    ];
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
    final specs = materialSpecs.trim();
    final item = FrameItem(
      id: 'RA-${_nextIdNumber++}',
      name: name.trim(),
      materialSpecs: specs.isEmpty ? 'Custom Finish • UV Glass' : specs,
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
    return item;
  }

  void updateFrame(FrameItem updated) {
    final idx = _frames.indexWhere((f) => f.id == updated.id);
    if (idx == -1) return;
    _frames[idx] = updated;
    notifyListeners();
  }

  void toggleStatus(String id) {
    final idx = _frames.indexWhere((f) => f.id == id);
    if (idx == -1) return;
    final current = _frames[idx];
    _frames[idx] = current.copyWith(
      status: current.status == FrameStatus.published
          ? FrameStatus.draft
          : FrameStatus.published,
    );
    notifyListeners();
  }

  void deleteFrame(String id) {
    final before = _frames.length;
    _frames.removeWhere((f) => f.id == id);
    if (_frames.length != before) notifyListeners();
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
