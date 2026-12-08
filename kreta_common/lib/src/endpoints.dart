import 'package:intl/intl.dart';

/// URL builders shared by every KRÉTA role.
class KretaEndpoints {
  static const String kretaBase = "e-kreta.hu";
  static DateFormat dateTimeFormat = DateFormat('yyyy-MM-dd');

  static const String kretaIdp = 'https://idp.e-kreta.hu';
  static const String tokenGrantUrl = '$kretaIdp/connect/token';

  static String kreta(String iss) {
    if (iss == "firka-test") {
      return kretaBase;
    } else {
      return "https://$iss.$kretaBase";
    }
  }

  static String dateQuery(DateTime? from, DateTime? to) {
    StringBuffer buffer = StringBuffer();

    if (from == null) {
      if (to == null) {
        return buffer.toString();
      }
      throw Exception("'from' is required to use 'to'");
    }

    buffer.write("?datumTol=");
    buffer.write(dateTimeFormat.format(from));

    if (to != null) {
      buffer.write("&datumIg=");
      buffer.write(dateTimeFormat.format(to));
    }
    return buffer.toString();
  }
}
