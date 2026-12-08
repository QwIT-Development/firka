import 'package:kreta_student/data/models/subject_cache_model.dart';
import 'package:flutter/material.dart';

import 'package:firka_student_common/core/icon_helper.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_student_common/core/subject_overrides.dart';

class ClassIconWidget extends StatelessWidget {
  final SubjectCacheModel? subject;
  final ClassIcon? icon;
  final Color color;
  final double? size;

  const ClassIconWidget({
    super.key,
    required SubjectCacheModel this.subject,
    this.color = Colors.white,
    this.size,
  }) : icon = null;

  /// [icon] itself rather than a subject's, as in the icon picker
  const ClassIconWidget.icon(
    this.icon, {
    super.key,
    this.color = Colors.white,
    this.size,
  }) : subject = null;

  @override
  Widget build(BuildContext context) {
    final iconCategory = subject?.displayIcon ?? icon;

    final material = getMaterialIconData(iconCategory);
    if (material != null) {
      return Icon(material, color: color, size: size ?? 24);
    }

    return FirkaIconWidget(
      FirkaIconType.majesticons,
      getIconData(iconCategory),
      color: color,
      size: size,
    );
  }
}
