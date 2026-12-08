import "package:firka_common/core/bloc/settings_cubit.dart";
import "package:firka_common/core/settings/setting.dart";
import "package:firka_common/data/isar_writes.dart";
import "package:firka_common/data/models/app_settings_model.dart";
import "package:isar_community/isar.dart";

/// A single setting bound to its repository. Generated accessors on
/// SettingsRepository (see settings_schema.gen.dart) return one of these per
/// setting, so callers read `.value` and write via `.set`/`.setSilently`
/// instead of the more verbose `repo.get(Settings.x)` / `repo.set(Settings.x, v)`.
class SilentlySettable<T> {
  final SettingsRepository _repo;
  final Setting<T> _setting;

  const SilentlySettable(this._repo, this._setting);

  /// The typed key behind this accessor, so callers can identify the setting
  /// (by [Setting.id]) without reaching for the registry entry separately.
  Setting<T> get setting => _setting;

  T get value => _repo.get(_setting);

  Future<void> set(T value) => _repo.set(_setting, value);

  Future<void> setSilently(T value) => _repo.setSilently(_setting, value);
}

/// Owns every setting's current value and its Isar persistence.
/// Replaces the per-item load/save methods that used to live on each SettingsItem subclass.
class SettingsRepository {
  final Isar isar;
  final List<Setting> registry;
  SettingsCubit? cubit;
  IsarCollection<AppSettingsModel> get box => isar.appSettingsModels;
  final _values = <Id, dynamic>{};
  final _effects = <Id, List<Future<void> Function(dynamic)>>{};

  SettingsRepository(this.isar, this.registry, [this.cubit]);

  T get<T>(Setting<T> setting) =>
      (_values[setting.id] ?? setting.defaultValue) as T;

  Future<void> set<T>(Setting<T> setting, T value) async {
    await setSilently(setting, value);

    for (final effect in _effects[setting.id] ?? const []) {
      await effect(value);
    }
  }

  /// Persists without running registered onChange effects. For code that IS
  /// itself an effect syncing a setting from an external source (e.g. the
  /// backend's live activity preferences) and would otherwise recursively
  /// trigger its own onChange handler.
  Future<void> setSilently<T>(Setting<T> setting, T value) async {
    _values[setting.id] = value;

    final row = AppSettingsModel()..id = setting.id;
    switch (value) {
      case bool v:
        row.valueBool = v;
      case double v:
        row.valueDouble = v;
      case Enum v:
        row.valueIndex = v.index;
      case String v:
        row.valueString = v;
    }
    await isarWrite(() => isar.writeTxn(() => box.put(row)));

    cubit?.notifyChanged();
  }

  void onChange<T>(Setting<T> setting, Future<void> Function(T value) effect) {
    (_effects[setting.id] ??= []).add((value) => effect(value as T));
  }

  Future<void> loadAll() async {
    final all = registry;
    final rows = await box.getAll([for (final setting in all) setting.id]);
    for (var i = 0; i < all.length; i++) {
      final setting = all[i];
      final row = rows[i];
      _values[setting.id] = switch (setting) {
        BoolSetting() => row?.valueBool ?? setting.defaultValue,
        DoubleSetting() => row?.valueDouble ?? setting.defaultValue,
        EnumSetting(:final values) =>
          row?.valueIndex != null
              ? values[row!.valueIndex!]
              : setting.defaultValue,
        StringSetting() => row?.valueString ?? setting.defaultValue,
      };
    }
  }
}
