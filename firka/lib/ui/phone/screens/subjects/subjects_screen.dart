import 'package:firka/app/app_state.dart';
import 'package:firka_common/core/state/firka_state.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka_student_common/ui/shared/class_icon.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_student_common/core/subject_overrides.dart';
import 'package:kreta_student/data/models/subject_cache_model.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:flutter/material.dart';
import 'package:isar_community/isar.dart';
import 'package:go_router/go_router.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

/// Every subject of the account, each opening its own customization.
class SubjectsScreen extends StatefulWidget {
  final AppInitialization data;

  const SubjectsScreen(this.data, {super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends FirkaState<SubjectsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BackHeader(widget.data.l10n.subjects),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: SubjectList(widget.data),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every subject as a row that opens its customization, also shown in the
/// "Tantárgyak" tab of the personalization page.
class SubjectList extends StatefulWidget {
  final AppInitialization data;

  const SubjectList(this.data, {super.key});

  @override
  State<SubjectList> createState() => _SubjectListState();
}

class _SubjectListState extends State<SubjectList> {
  @override
  Widget build(BuildContext context) {
    final subjects =
        widget.data.client?.cache.getSubjects().findAllSync() ??
        <SubjectCacheModel>[];
    subjects.sort((a, b) => a.displayName.compareTo(b.displayName));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [for (final subject in subjects) _row(subject)],
    );
  }

  Widget _row(SubjectCacheModel subject) {
    return GestureDetector(
      onTap: () async {
        await context.push('/subject-customize', extra: subject);
        if (mounted) setState(() {});
      },
      child: FirkaCard.single(
        height: 56,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          spacing: 12,
          children: [
            ClassIconWidget(
              subject: subject,
              color: appStyle.colors.accent,
              size: 20,
            ),
            Expanded(
              child: Text(
                subject.displayName,
                overflow: TextOverflow.ellipsis,
                style: appStyle.fonts.B_16SB.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ),
            FirkaIconWidget(
              FirkaIconType.majesticons,
              Majesticon.chevronRightLine,
              size: 20,
              color: appStyle.colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
