import 'package:firka_common/data/isar_core.dart';
import 'package:firka_common/data/models/app_settings_model.dart';
import 'package:firka_common/data/models/user_theme_model.dart';
import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';

late Isar isarInit;

const firkaCommonSchemas = <CollectionSchema<dynamic>>[
  AppSettingsModelSchema,
  UserThemeModelSchema,
];

Future<Isar> openIsar(List<CollectionSchema<dynamic>> schemas) async {
  if (Isar.getInstance() != null) {
    return isarInit = Isar.getInstance()!;
  }
  final dir = await getApplicationDocumentsDirectory();
  await useUnpackedIsarCore();

  isarInit = await Isar.open(schemas, inspector: true, directory: dir.path);

  return isarInit;
}
