import "package:flutter/widgets.dart";
import "package:isar_community/isar.dart";

import "package:firka_common/core/settings/settings_repository.dart";
import "package:firka_student_common/core/grade_helper.dart" as grade_helper;
import "package:firka_common/data/database.dart";
import "package:firka_common/data/isar_writes.dart";
import "package:firka_common/data/models/app_settings_model.dart";
import "package:kreta_student/data/models/token_model.dart";
import "package:firka_common/ui/theme/style.dart";

import "settings_schema.dart";

/// Isar id for the selected Kréta account, kept outside SettingsRegistry since
/// it's not a bounded typed value. Distinct from appIcon's id 0 on purpose:
/// the original code reused id 0 for both, silently clobbering one another.
const _selectedAccountId = 1025;

/// Live, repository-bound access to every setting, e.g. `Settings.bellDelay.value`.
/// Set once at startup once the real SettingsRepository exists. Distinct from
/// SettingsRegistry, which only holds the typed key definitions (id, bounds,
/// default) and has no notion of a current value.
// ignore: non_constant_identifier_names
late SettingsRepository Settings;

/// Settings that only make sense in the student app.
extension StudentSettings on SettingsRepository {
  int roundGrade(num grade) {
    return grade_helper.roundGrade(
      grade,
      t1: get(SettingsRegistry.rounding1),
      t2: get(SettingsRegistry.rounding2),
      t3: get(SettingsRegistry.rounding3),
      t4: get(SettingsRegistry.rounding4),
    );
  }

  Color getGradeColor(num grade, {FirkaStyle? style}) {
    final colors = (style ?? appStyle).colors;
    return switch (roundGrade(grade)) {
      2 => colors.grade2,
      3 => colors.grade3,
      4 => colors.grade4,
      5 => colors.grade5,
      _ => colors.grade1,
    };
  }

  int get selectedAccountKey =>
      box.getSync(_selectedAccountId)?.valueIndex ?? 0;

  Future<void> setSelectedAccountKey(int key) async {
    await isarWrite(
      () => isar.writeTxn(
        () => box.put(
          AppSettingsModel()
            ..id = _selectedAccountId
            ..valueIndex = key,
        ),
      ),
    );
  }

  TokenModel? getSelectedToken() {
    return isarInit.tokenModels.getSync(selectedAccountKey) ??
        isarInit.tokenModels.where().findFirstSync();
  }
}
