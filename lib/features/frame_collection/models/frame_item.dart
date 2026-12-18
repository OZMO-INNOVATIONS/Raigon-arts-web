import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

enum FrameCategory {
  photoFrames('Photo Frames'),
  shadowBoxes('3D Shadow Boxes'),
  wallArtMurals('Wall Art & Murals'),
  frameMaterials('Frame Materials');

  const FrameCategory(this.label);
  final String label;
}

enum FrameTheme {
  christian('Christian'),
  hindu('Hindu'),
  muslim('Muslim'),
  artwork('Artwork'),
  natureKerala('Nature & Kerala'),
  familyCollage('Family & Collage');

  const FrameTheme(this.label);
  final String label;
}

enum FrameHighlight {
  popular('Popular', Color(0xFF635BFF), Color(0xFFEFEFFE)),
  bestSale('Best Sale', Color(0xFFD94848), Color(0xFFFDECEC)),
  isNew('New', Color(0xFF1E9E54), Color(0xFFE7F7ED)),
  highDemand('High Demand', Color(0xFF8B5CF6), Color(0xFFF4EBFF));

  const FrameHighlight(this.label, this.fgColor, this.bgColor);
  final String label;
  final Color fgColor;
  final Color bgColor;
}

enum FrameFinish {
  gold('Gold', Color(0xFFC69C2B)),
  matteBlack('Matte Black', Color(0xFF1C1C1E)),
  solidTeak('Solid Teak', Color(0xFF7A4A28)),
  silver('Silver', Color(0xFFC0C5CE)),
  white('White', Color(0xFFFFFFFF)),
  acrylic('Acrylic', Color(0xFFE3E7EC));

  const FrameFinish(this.label, this.swatchColor);
  final String label;
  final Color swatchColor;
}

enum FrameStatus {
  published('Published', 'Published (Live)'),
  draft('Draft', 'Draft');

  const FrameStatus(this.label, this.dropdownLabel);
  final String label;
  final String dropdownLabel;
}

enum FrameSortOrder {
  newestFirst('Newest First'),
  oldestFirst('Oldest First'),
  priceLowToHigh('Price: Low to High'),
  priceHighToLow('Price: High to Low');

  const FrameSortOrder(this.label);
  final String label;
}

class FrameItem {
  const FrameItem({
    required this.id,
    required this.name,
    required this.materialSpecs,
    required this.category,
    required this.theme,
    required this.highlights,
    required this.finishes,
    required this.sellingPrice,
    this.oldMrp,
    required this.status,
    required this.createdAt,
    this.imageUrl,
    this.svgMarkup,
    this.imageBytes,
    this.isSampleImage = false,
  });

  final String id;
  final String name;
  final String materialSpecs;
  final FrameCategory category;
  final FrameTheme theme;
  final List<FrameHighlight> highlights;
  final List<FrameFinish> finishes;
  final int sellingPrice;
  final int? oldMrp;
  final FrameStatus status;
  final DateTime createdAt;
  final String? imageUrl;
  final String? svgMarkup;
  final Uint8List? imageBytes;
  final bool isSampleImage;

  factory FrameItem.fromSupabaseMap(Map<String, dynamic> map) {
    final categoryRaw = (map['category'] ?? '').toString();
    final themeRaw = (map['theme'] ?? '').toString();
    final statusRaw = (map['status'] ?? '').toString();
    final rawHighlights = (map['highlights'] as List?) ?? const [];
    final rawFinishes = (map['finishes'] as List?) ?? const [];

    return FrameItem(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      materialSpecs: (map['material_specs'] ?? '').toString(),
      category: FrameCategory.values.firstWhere(
        (c) => c.label == categoryRaw || c.name == categoryRaw,
        orElse: () => FrameCategory.photoFrames,
      ),
      theme: FrameTheme.values.firstWhere(
        (t) => t.label == themeRaw || t.name == themeRaw,
        orElse: () => FrameTheme.hindu,
      ),
      highlights: rawHighlights
          .map((e) => FrameHighlight.values.where(
                (h) => h.label == e.toString() || h.name == e.toString(),
              ))
          .expand((e) => e)
          .toList(),
      finishes: rawFinishes
          .map((e) => FrameFinish.values.where(
                (f) => f.label == e.toString() || f.name == e.toString(),
              ))
          .expand((e) => e)
          .toList(),
      sellingPrice: (map['selling_price'] as num?)?.toInt() ?? 0,
      oldMrp: (map['old_mrp'] as num?)?.toInt(),
      status: FrameStatus.values.firstWhere(
        (s) => s.label == statusRaw || s.name == statusRaw,
        orElse: () => FrameStatus.published,
      ),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
      imageUrl: map['image_url'] as String?,
      svgMarkup: map['svg_markup'] as String?,
    );
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      'id': id,
      'name': name,
      'material_specs': materialSpecs,
      'category': category.label,
      'theme': theme.label,
      'highlights': highlights.map((h) => h.label).toList(),
      'finishes': finishes.map((f) => f.label).toList(),
      'selling_price': sellingPrice,
      'old_mrp': oldMrp,
      'status': status.label,
      'image_url': imageUrl,
      'svg_markup': svgMarkup,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  FrameItem copyWith({
    String? id,
    String? name,
    String? materialSpecs,
    FrameCategory? category,
    FrameTheme? theme,
    List<FrameHighlight>? highlights,
    List<FrameFinish>? finishes,
    int? sellingPrice,
    int? oldMrp,
    bool clearOldMrp = false,
    FrameStatus? status,
    DateTime? createdAt,
    String? imageUrl,
    String? svgMarkup,
    Uint8List? imageBytes,
    bool clearImage = false,
    bool? isSampleImage,
  }) {
    return FrameItem(
      id: id ?? this.id,
      name: name ?? this.name,
      materialSpecs: materialSpecs ?? this.materialSpecs,
      category: category ?? this.category,
      theme: theme ?? this.theme,
      highlights: highlights ?? this.highlights,
      finishes: finishes ?? this.finishes,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      oldMrp: clearOldMrp ? null : (oldMrp ?? this.oldMrp),
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      svgMarkup: clearImage ? null : (svgMarkup ?? this.svgMarkup),
      imageBytes: clearImage ? null : (imageBytes ?? this.imageBytes),
      isSampleImage: clearImage ? false : (isSampleImage ?? this.isSampleImage),
    );
  }
}

String formatFrameInr(int amount) {
  final s = amount.abs().toString();
  String out;
  if (s.length <= 3) {
    out = s;
  } else {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    out = '${parts.join(',')},$last3';
  }
  return amount < 0 ? '-₹$out' : '₹$out';
}
