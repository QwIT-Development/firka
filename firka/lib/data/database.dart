import 'package:firka_common/data/database.dart';
import 'package:isar_community/isar.dart';
import 'package:kreta_student/data/schemas.dart';

Future<Isar> initDB() =>
    openIsar([...firkaCommonSchemas, ...kretaStudentSchemas]);
