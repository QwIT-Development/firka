import 'package:kreta_common/kreta_common.dart';

class KretaStudentEndpoints {
  static String getStudent(String iss) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/TanuloAdatlap";

  static String getClassGroups(String iss) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/OsztalyCsoportok";

  static String getNoticeBoard(String iss, [DateTime? from, DateTime? to]) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/FaliujsagElemek${KretaEndpoints.dateQuery(from, to)}";

  static String getInfoBoard(String iss, [DateTime? from, DateTime? to]) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/Feljegyzesek${KretaEndpoints.dateQuery(from, to)}";

  static String getGrades(String iss, [DateTime? from, DateTime? to]) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/Ertekelesek${KretaEndpoints.dateQuery(from, to)}";

  static String getClassGroupAvg(String iss, String studyGroupId) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/Ertekelesek/Atlagok/OsztalyAtlagok?oktatasiNevelesiFeladatUid=$studyGroupId&oktatasiNevelesiFeladatUid=$studyGroupId";

  static String getTimeTable(String iss, [DateTime? from, DateTime? to]) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/OrarendElemek${KretaEndpoints.dateQuery(from, to)}";

  static String getOmissions(String iss, [DateTime? from, DateTime? to]) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/Mulasztasok${KretaEndpoints.dateQuery(from, to)}";

  static String getHomework(String iss, [DateTime? from, DateTime? to]) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/HaziFeladatok${KretaEndpoints.dateQuery(from, to)}";

  static String getTests(String iss, [DateTime? from, DateTime? to]) =>
      "${KretaEndpoints.kreta(iss)}/ellenorzo/v3/sajat/BejelentettSzamonkeresek${KretaEndpoints.dateQuery(from, to)}";

  static String getDktSubjects(String iss) =>
      "${KretaEndpoints.kreta(iss)}/dktapi/intezmenyek/munkaterek/tanulok";
}
