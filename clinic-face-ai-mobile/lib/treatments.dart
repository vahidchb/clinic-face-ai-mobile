/// The 11 treatments, copied from the web app (static/app.js).
/// A treatment is picked per face zone; the 11th (skin) has no zone marker.
class TreatmentDef {
  const TreatmentDef(this.id, this.name, this.unit, this.unitFa);
  final String id;
  final String name;

  /// 'cc' for fillers, 'units' for Botox, '' when the treatment takes no amount.
  final String unit;

  /// Persian unit label shown next to the amount input.
  final String unitFa;
}

/// zone id (1..10) -> treatment. Same order as the web app.
const Map<int, TreatmentDef> zoneTreatments = {
  1: TreatmentDef('forehead-botox', 'بوتاکس پیشانی', 'units', 'یونیت'),
  2: TreatmentDef('frown-botox', 'بوتاکس خط اخم', 'units', 'یونیت'),
  3: TreatmentDef('eyes-botox', 'بوتاکس دور چشم', 'units', 'یونیت'),
  4: TreatmentDef('undereye-filler', 'فیلر زیر چشم', 'cc', 'سی‌سی'),
  5: TreatmentDef('nasolabial-filler', 'فیلر خط خنده', 'cc', 'سی‌سی'),
  6: TreatmentDef('marionette-filler', 'فیلر خط غم', 'cc', 'سی‌سی'),
  7: TreatmentDef('lip-filler', 'فیلر لب', 'cc', 'سی‌سی'),
  8: TreatmentDef('cheek-filler', 'فیلر گونه', 'cc', 'سی‌سی'),
  9: TreatmentDef('jawline-filler', 'فیلر خط فک', 'cc', 'سی‌سی'),
  10: TreatmentDef('chin-filler', 'فیلر چانه', 'cc', 'سی‌سی'),
};

const TreatmentDef skinTreatment =
    TreatmentDef('skin-treatment', 'درمان‌های جوانسازی پوست', '', '');

/// All 11 treatments in display order (10 zoned + skin).
const List<TreatmentDef> allTreatments = [
  TreatmentDef('forehead-botox', 'بوتاکس پیشانی', 'units', 'یونیت'),
  TreatmentDef('frown-botox', 'بوتاکس خط اخم', 'units', 'یونیت'),
  TreatmentDef('eyes-botox', 'بوتاکس دور چشم', 'units', 'یونیت'),
  TreatmentDef('undereye-filler', 'فیلر زیر چشم', 'cc', 'سی‌سی'),
  TreatmentDef('nasolabial-filler', 'فیلر خط خنده', 'cc', 'سی‌سی'),
  TreatmentDef('marionette-filler', 'فیلر خط غم', 'cc', 'سی‌سی'),
  TreatmentDef('lip-filler', 'فیلر لب', 'cc', 'سی‌سی'),
  TreatmentDef('cheek-filler', 'فیلر گونه', 'cc', 'سی‌سی'),
  TreatmentDef('jawline-filler', 'فیلر خط فک', 'cc', 'سی‌سی'),
  TreatmentDef('chin-filler', 'فیلر چانه', 'cc', 'سی‌سی'),
  TreatmentDef('skin-treatment', 'درمان‌های جوانسازی پوست', '', ''),
];

/// Marker positions on the photo, % of the photo box.
/// Copied from the web app (ZONE_POS) INCLUDING the 2026-12-05 fix:
/// markers 3 and 8 were moved inward (3: 70->63, 8: 30->36) because they
/// sat on/outside the face edge on wider shots.
const Map<int, (double, double)> zonePos = {
  1: (50, 18),
  2: (50, 34),
  3: (63, 44),
  4: (50, 48),
  5: (62, 60),
  6: (60, 70),
  7: (50, 66),
  8: (36, 53),
  9: (50, 72),
  10: (50, 78),
};

/// Intensities, weakest first — same vocabulary as the web app.
const List<String> intensities = ['خفیف', 'ملایم', 'محسوس'];

/// The doctor's per-zone choice: selected? which intensity? which amount?
/// Amount is the DOCTOR's recorded value (cc for fillers, units for Botox);
/// the AI never decides it.
class TreatmentChoice {
  TreatmentChoice({required this.selected, this.intensity = 'ملایم', this.amount = ''});
  bool selected;
  String intensity;
  String amount;

  Map<String, dynamic> toJson(String id) {
    final m = <String, dynamic>{'id': id, 'intensity': intensity};
    final a = amount.trim();
    if (a.isNotEmpty) {
      final def = allTreatments.firstWhere((t) => t.id == id);
      m['amount'] = def.unit.isEmpty ? a : '$a${def.unit}';
    }
    return m;
  }
}
