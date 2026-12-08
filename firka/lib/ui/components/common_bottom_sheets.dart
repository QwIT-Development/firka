import 'package:firka/api/news_api.dart';
import 'package:firka_common/data/isar_writes.dart';
import 'package:firka_common/core/consts.dart';
import 'package:firka/core/bloc/home_refresh_cubit.dart';
import 'package:firka_common/core/grade_helper.dart';
import 'package:firka_common/core/subject_overrides.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/models/omission_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/models/test_cache_model.dart';
import 'package:firka/ui/phone/widgets/info_card.dart';
import 'package:firka_common/data/util.dart';
import 'package:firka_common/ui/components/filled_circle.dart';
import 'package:firka_common/ui/shared/grade_small_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firka_common/data/models/homework_cache_model.dart';
import 'package:firka_common/data/models/message_cache_model.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_svg/svg.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:intl/intl.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka/ui/phone/widgets/lesson.dart';
import 'package:go_router/go_router.dart';
import 'package:firka/ui/shared/class_icon.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka/ui/components/stats_table.dart';
import 'package:firka/ui/components/firka_button.dart';
import 'package:firka_common/ui/components/grade.dart';

Future<void> showFirkaBottomSheet(
  BuildContext context,
  List<Widget> children,
) async {
  await showModalBottomSheet(
    context: context,
    elevation: 100,
    isScrollControlled: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    barrierColor: appStyle.colors.a15p,
    builder: (BuildContext context) => Stack(
      children: [
        Positioned.fill(child: GestureDetector(onTap: () => context.pop())),
        Align(
          alignment: AlignmentGeometry.bottomCenter,
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            padding: const EdgeInsets.all(20) - EdgeInsets.only(top: 20),
            decoration: BoxDecoration(
              color: appStyle.colors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SelectionArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      heightFactor: 0,
                      alignment: Alignment.topCenter,
                      child: Container(
                        margin: EdgeInsets.only(top: 20),
                        width: 40,
                        height: 4,
                        foregroundDecoration: ShapeDecoration(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadiusGeometry.circular(2),
                          ),
                          color: appStyle.colors.shadowColor,
                        ),
                      ),
                    ),
                    SizedBox(height: 44),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Future<void> showLessonBottomSheet(
  BuildContext context,
  AppInitialization data,
  LessonCacheModel lesson,
  Color accent,
  Color secondary,
  Color bgColor,
) async {
  // we dont like events
  assert(lesson.type != TimetableConsts.event);
  final statsForNerdsEnabled = Settings.statsForNerds.value;

  Widget? statsForNerds;

  final y2k = DateTime(2000, 1);

  String fmt(DateTime? dt) => (dt != null && dt.isAfter(y2k))
      ? dt.format(data.l10n, FormatMode.yyyymmddhhmmss)
      : 'N/A';

  if (statsForNerdsEnabled) {
    final cg = lesson.classGroup.loadAndGet();
    final subj = lesson.subject.loadAndGet();
    final hw = lesson.homework.loadAndGet();
    final tst = lesson.test.loadAndGet();
    final omission = lesson.omission.loadAndGet();

    final rows = <(String, String)>[
      ('id (cache key)', lesson.cacheKey.toString()),
      ('uid (kréta)', lesson.uid ?? 'N/A'),
      ('name', lesson.name),
      ('state', lesson.state),
      ('type', lesson.type),
      ('start', fmt(lesson.start)),
      ('end', fmt(lesson.end)),
      ('last modified (kréta)', fmt(lesson.createdAt)),
      ('room', lesson.roomName ?? 'N/A'),
      ('teacher', lesson.teacher ?? 'N/A'),
      ('sub. teacher', lesson.substituteTeacher ?? '-'),
      ('lesson # (daily)', lesson.dailyNth?.toString() ?? 'N/A'),
      ('lesson # (yearly)', lesson.yearlyNth?.toString() ?? 'N/A'),
      ('topic', lesson.topic ?? 'N/A'),
      ('subject', subj?.name ?? 'N/A'),
      ('subject uid', subj?.cacheKey.toString() ?? 'N/A'),
      ('class group', cg?.name ?? 'N/A'),
      ('class group type', cg?.type ?? 'N/A'),
      ('edu. order', cg?.educationalOrderName ?? 'N/A'),
      ('homework', hw != null ? 'Yes (id: ${hw.cacheKey})' : 'None'),
      ('test', tst != null ? '${tst.method}: ${tst.topic ?? "N/A"}' : 'None'),
      (
        'omission',
        omission != null
            ? '${omission.state.name}${omission.lateMins != null ? " (${omission.lateMins}m)" : ""}'
            : 'None',
      ),
    ];
    statsForNerds = StatsForNerdsTable(rows: rows);
  }
  showFirkaBottomSheet(context, [
    Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SvgPicture.asset(
                "assets/icons/subtract.svg",
                color: bgColor,
                width: 24,
                height: 24,
              ),
              Text(
                lesson.dailyNth.toString(),
                style: appStyle.fonts.B_16R.apply(color: secondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        FilledCircle(
          diameter: 40,
          color: bgColor,
          child: ClassIconWidget(
            subject: lesson.subject.loadAndGet()!,
            color: accent,
            size: 26,
          ),
        ),
        if (lesson.roomName != null && lesson.roomName!.isNotEmpty) ...[
          SizedBox(width: 6),
          Card(
            shadowColor: Colors.transparent,
            color: appStyle.colors.a15p,
            margin: EdgeInsets.all(0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                lesson.roomName!,
                style: appStyle.fonts.B_14R.apply(
                  color: appStyle.colors.secondary,
                ),
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ],
    ),
    SizedBox(height: 20),
    Row(
      children: [
        Expanded(
          child: Text(
            "${lesson.subject.loadAndGet()?.override?.name ?? lesson.name} ${statsForNerdsEnabled ? "(${lesson.subject.loadAndGet()!.name})" : ""}",
            style: appStyle.fonts.H_18px.apply(
              color: appStyle.colors.textPrimary,
            ),
            softWrap: true,
          ),
        ),
      ],
    ),
    SizedBox(height: 2),
    if (lesson.teacher != null && lesson.teacher!.isNotEmpty)
      Text(
        lesson.subject.loadAndGet()?.displayTeacher(lesson.teacher!) ??
            lesson.teacher!,
        style: appStyle.fonts.B_14R.apply(
          color: appStyle.colors.textSecondary,
          decoration: lesson.substituteTeacher != null
              ? TextDecoration.lineThrough
              : TextDecoration.none,
        ),
      ),
    if (lesson.substituteTeacher != null)
      Text(
        lesson.substituteTeacher!,
        style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
      ),
    Text(
      '${lesson.start.format(data.l10n, FormatMode.hmm)} - ${lesson.end.format(data.l10n, FormatMode.hmm)}',
      style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
    ),
    SizedBox(height: 20),
    FirkaCard(
      margin: EdgeInsets.all(0),
      padding: EdgeInsets.all(14),
      left: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              data.l10n.lesson_subject,
              style: appStyle.fonts.H_14px.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
            SizedBox(
              width: MediaQuery.of(context).size.width * 0.7,
              child: Text(
                lesson.topic ?? 'N/A',
                style: appStyle.fonts.B_16R.apply(
                  color: appStyle.colors.textPrimary,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    ),
    if (statsForNerds != null) SizedBox(height: 6),
    if (statsForNerds != null)
      FirkaCard.single(
        margin: EdgeInsets.all(0),
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Debug info',
              style: appStyle.fonts.H_14px.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
            SizedBox(height: 10),
            statsForNerds,
          ],
        ),
      ),
    SizedBox(height: 6),
    if (lesson.test.loadAndGet() != null)
      InfoCard.testDesc(lesson.test.loadAndGet()!),
    SizedBox(height: 16),
    GestureDetector(
      child: FirkaCard(
        margin: EdgeInsets.all(0),
        left: [],
        center: [
          Text(
            data.l10n.view_subject_btn,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textSecondary,
            ),
          ),
        ],
        color: appStyle.colors.buttonSecondaryFill,
      ),
      onTap: () {
        context.go('/timetable/subject', extra: lesson.subject.loadAndGet()!);
      },
    ),
  ]);
}

Future<void> showOmissionBottomSheet(
  BuildContext context,
  AppInitialization data,
  String description,
  List<OmissionCacheModel> omissions,
) async {
  showFirkaBottomSheet(context, [
    Text(
      omissions.first.createdAt.format(data.l10n, FormatMode.yyyymmdd),
      style: appStyle.fonts.H_18px.apply(color: appStyle.colors.textPrimary),
    ),
    SizedBox(height: 2),
    Text(
      description,
      style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textSecondary),
    ),
    SizedBox(height: 2),
    LimitedBox(
      maxHeight: 336,
      child: ListView.separated(
        itemCount: omissions.length,
        separatorBuilder: (ctx, i) {
          return const SizedBox(height: 10);
        },
        itemBuilder: (b, i) {
          final o = omissions[i];
          return LessonWidget(data, o.lesson.loadAndGet()!);
        },
      ),
    ),
  ]);
}

Future<void> showTestBottomSheet(
  BuildContext context,
  AppInitialization data,
  TestCacheModel test,
) async {
  final lesson = test.lesson.loadAndGet()!;
  final subject = lesson.subject.loadAndGet()!;
  final date = lesson.start;
  final formattedDate =
      "${date.format(data.l10n, FormatMode.yearly).firstUpper()}, ${DateFormat.EEEE(data.l10n.localeName).format(date).firstUpper()}";

  showFirkaBottomSheet(context, [
    FilledCircle(
      diameter: 40,
      color: appStyle.colors.a15p,
      child: FirkaIconWidget(
        FirkaIconType.majesticons,
        Majesticon.editPen4Solid,
        size: 26.0,
        color: appStyle.colors.accent,
      ),
    ),
    SizedBox(height: 20),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Text(
          test.topic ?? test.method,
          style: appStyle.fonts.H_18px.apply(
            color: appStyle.colors.textPrimary,
          ),
        ),
        Text(
          test.method,
          style: appStyle.fonts.B_16R.apply(
            color: appStyle.colors.textSecondary,
          ),
        ),
      ],
    ),
    SizedBox(height: 20),
    FirkaCard.single(
      height: 48,
      padding: EdgeInsets.symmetric(horizontal: 16),
      margin: EdgeInsets.all(0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "${data.l10n.date}: $formattedDate",
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
    SizedBox(height: 10),
    FirkaCard.single(
      height: 64,
      margin: EdgeInsets.all(0),
      padding: EdgeInsets.only(left: 14, right: 16),
      color: appStyle.colors.card,
      child: Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SvgPicture.asset(
                  "assets/icons/subtract.svg",
                  color: appStyle.colors.a15p,
                  width: 18,
                  height: 18,
                ),
                Text(
                  lesson.dailyNth.toString(),
                  style: appStyle.fonts.B_14SB.apply(
                    color: appStyle.colors.secondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          FilledCircle(
            diameter: 36,
            color: appStyle.colors.a15p,
            child: ClassIconWidget(
              subject: subject,
              color: appStyle.colors.accent,
              size: 24,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              subject.displayName,
              style: appStyle.fonts.B_16SB.apply(
                color: appStyle.colors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  ]);
}

Future<void> showGradeBottomSheet(
  BuildContext context,
  AppInitialization data,
  GradeCacheModel grade,
) async {
  showFirkaBottomSheet(context, [
    grade.numericValue == null
        ? Container(
            height: 40,
            padding: EdgeInsets.symmetric(horizontal: 16),
            decoration: ShapeDecoration(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              color: appStyle.colors.a15p,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  grade.textValue,
                  style: appStyle.fonts.H_18px.apply(
                    color: appStyle.colors.accent,
                  ),
                ),
              ],
            ),
          )
        : GradeWidget(grade, size: 40),
    SizedBox(height: 20),
    Text(
      (grade.topic ?? grade.type).firstUpper(),
      style: appStyle.fonts.H_18px.apply(color: appStyle.colors.textPrimary),
    ),
    grade.mode != null
        ? Text(
            grade.mode!,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textSecondary,
            ),
          )
        : SizedBox(),
    SizedBox(height: 8),
    Text(
      grade.writtenAt.format(data.l10n, FormatMode.yyyymmdd),
      style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
    ),
    SizedBox(height: 20),
    GradeSmallCard(null, null, grade.subject.loadAndGet()!),
    SizedBox(height: 10),
    FirkaCard(
      margin: EdgeInsets.all(0),
      left: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${data.l10n.grade_teacherName}${grade.subject.loadAndGet()?.displayTeacher(grade.teacherName) ?? grade.teacherName}",
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
            Text(
              "${data.l10n.tt_added}${grade.createdAt.format(data.l10n, FormatMode.yyyymmdd)}",
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    ),
    SizedBox(height: 20),
    GestureDetector(
      child: FirkaCard(
        margin: EdgeInsets.all(0),
        left: [],
        center: [
          Text(
            data.l10n.view_subject_btn,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textSecondary,
            ),
          ),
        ],
        color: appStyle.colors.buttonSecondaryFill,
      ),
      onTap: () {
        context.go('/grades/subject', extra: grade.subject.loadAndGet());
      },
    ),
  ]);
}

Future<void> showHomeworkBottomSheet(
  BuildContext context,
  AppInitialization data,
  HomeworkCacheModel homework,
) async {
  final subject = homework.subject.loadAndGet()!;
  showFirkaBottomSheet(context, [
    Text(
      headingText(data.l10n.homework),
      style: appStyle.fonts.H_18px.apply(color: appStyle.colors.textPrimary),
    ),
    SizedBox(height: 4),
    Text(
      homework.dueDate.format(data.l10n, FormatMode.yyyymmdd),
      style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
    ),
    SizedBox(height: 20),
    GradeSmallCard(null, null, subject),
    SizedBox(height: 20),
    Flexible(
      fit: FlexFit.loose,
      child: FirkaCard.single(
        margin: EdgeInsets.all(0),
        padding: EdgeInsets.all(12),
        child: Html(
          data: homework.description.withoutFontFeatureSettings(),
          style: {
            "*": Style.fromTextStyle(
              appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
            ),
          },
        ),
      ),
    ),
    SizedBox(height: 20),
    Column(
      children: [
        GestureDetector(
          child: FirkaCard(
            margin: EdgeInsets.all(0),
            left: [],
            center: [
              Text(
                !homework.isDone
                    ? data.l10n.mark_as_done
                    : data.l10n.mark_as_not_done,
                style: appStyle.fonts.B_16SB.apply(
                  color: appStyle.colors.textPrimaryLight,
                ),
              ),
            ],
            color: appStyle.colors.accent,
          ),
          onTap: () async {
            await isarWrite(() {
              data.isar.writeTxnSync(() {
                homework.isDone = true;
                data.isar.homeworkCacheModels.putSync(homework);
              });
            });
            if (!context.mounted) return;
            context.read<HomeRefreshCubit>().requestRefresh();
            Navigator.pop(context);
          },
        ),
      ],
    ),
    SizedBox(height: 8),
    GestureDetector(
      child: FirkaCard(
        margin: EdgeInsets.all(0),
        left: [],
        center: [
          Text(
            data.l10n.view_subject_btn,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textSecondary,
            ),
          ),
        ],
        color: appStyle.colors.buttonSecondaryFill,
      ),
      onTap: () {
        context.go('/home/subject', extra: subject);
      },
    ),
  ]);
}

Future<void> showMessageBottomSheet(
  BuildContext context,
  AppInitialization data,
  MessageCacheModel message,
) async {
  Widget? statsForNerds;
  if (Settings.statsForNerds.value) {
    final y2k = DateTime(2000, 1);
    String fmt(DateTime? dt) => (dt != null && dt.isAfter(y2k))
        ? dt.format(data.l10n, FormatMode.yyyymmddhhmmss)
        : '-';
    final student = message.student.loadAndGet();
    statsForNerds = StatsForNerdsTable(
      rows: [
        ('id (cache key)', message.cacheKey.toString()),
        ('uid (kréta)', message.uid ?? '-'),
        ('type', message.type ?? '-'),
        ('title', message.title),
        ('author', message.author),
        ('date', fmt(message.createdAt)),
        if (message.itemCreatedAt != null)
          ('created at', fmt(message.itemCreatedAt)),
        if (message.validFrom != null) ('valid from', fmt(message.validFrom)),
        if (message.validTo != null) ('valid to', fmt(message.validTo)),
        ('student', student?.name ?? '-'),
        ('student id', student?.cacheKey.toString() ?? '-'),
        ('html length', '${message.contentHtml.length} chars'),
        if (message.contentText != null && message.contentText!.isNotEmpty)
          ('text length', '${message.contentText!.length} chars'),
      ],
    );
  }

  showFirkaBottomSheet(context, [
    Text(
      message.title,
      style: appStyle.fonts.H_18px.apply(color: appStyle.colors.textPrimary),
    ),
    SizedBox(height: 4),
    Text(
      message.createdAt.format(data.l10n, FormatMode.yyyymmdd),
      style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
    ),
    SizedBox(height: 20),
    Row(
      spacing: 12,
      children: [
        FilledCircle(
          diameter: 40,
          color: appStyle.colors.accent,
          child: Text(
            message.author.isNotEmpty ? message.author[0] : '?',
            style: appStyle.fonts.H_H2.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            message.author,
            style: appStyle.fonts.B_16SB.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        ),
      ],
    ),
    SizedBox(height: 20),
    FirkaCard.single(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: Html(
          data: message.contentHtml.withoutFontFeatureSettings(),
          onLinkTap: (url, map, element) {
            if (url != null) launchUrlString(url);
          },
          style: {
            "*": Style.fromTextStyle(
              appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
            ),
          },
        ),
      ),
    ),
    if (statsForNerds != null) ...[
      SizedBox(height: 20),
      FirkaCard.single(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Text(
              'Debug info',
              style: appStyle.fonts.H_14px.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
            statsForNerds,
          ],
        ),
      ),
    ],
  ]);
}

Future<void> showGradeCalculatorBottomSheet(
  BuildContext context,
  AppInitialization data,
  SubjectCacheModel subject, {
  void Function(int grade, int weight)? onAdd,
}) async {
  showFirkaBottomSheet(context, [
    _GradeCalculatorSheetContent(data: data, subject: subject, onAdd: onAdd),
  ]);
}

class _GradeCalculatorSheetContent extends StatefulWidget {
  final AppInitialization data;
  final SubjectCacheModel subject;
  final void Function(int grade, int weight)? onAdd;

  const _GradeCalculatorSheetContent({
    required this.data,
    required this.subject,
    this.onAdd,
  });

  @override
  State<_GradeCalculatorSheetContent> createState() =>
      _GradeCalculatorSheetContentState();
}

class _GradeCalculatorSheetContentState
    extends State<_GradeCalculatorSheetContent> {
  int selectedGrade = 3;
  int weightIndex = 1; // 0-based index into _snapPoints
  final List<(int grade, int weight)> entries = [];

  static const _snapPoints = [50, 100, 200, 300, 400, 500];

  int get weightPercent => _snapPoints[weightIndex];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                headingText(widget.data.l10n.grade_calculator),
                style: appStyle.fonts.H_H2.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: appStyle.colors.buttonSecondaryFill,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: appStyle.colors.shadowColor,
                      blurRadius: appStyle.colors.shadowBlur.toDouble(),
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.closeLine,
                  size: 20,
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 20),
        Container(
          height: 64,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: appStyle.colors.card,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: appStyle.colors.shadowColor,
                blurRadius: appStyle.colors.shadowBlur.toDouble(),
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [1, 2, 3, 4, 5].map((grade) {
              final isSelected = selectedGrade == grade;
              return GestureDetector(
                onTap: () => setState(() => selectedGrade = grade),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? getGradeColor(grade.toDouble()).withAlpha(15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(child: GradeWidget.gradeValue(grade, size: 32)),
                ),
              );
            }).toList(),
          ),
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: appStyle.colors.card,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: appStyle.colors.shadowColor,
                      blurRadius: appStyle.colors.shadowBlur.toDouble(),
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: appStyle.colors.accent,
                    inactiveTrackColor: appStyle.colors.card,
                    thumbColor: appStyle.colors.accent,
                    overlayColor: appStyle.colors.a10p,
                    trackHeight: 8,
                  ),
                  child: Slider(
                    value: weightIndex.toDouble(),
                    min: 0,
                    max: (_snapPoints.length - 1).toDouble(),
                    divisions: _snapPoints.length - 1,
                    label: '$weightPercent%',
                    onChanged: (v) => setState(() => weightIndex = v.round()),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12),
            SizedBox(
              width: 56,
              child: Text(
                '$weightPercent%',
                style: appStyle.fonts.B_16R.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: appStyle.colors.accent,
              foregroundColor: appStyle.colors.textPrimary,
              elevation: 1,
              shadowColor: appStyle.colors.shadowColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              setState(() {
                entries.add((selectedGrade, weightPercent));
              });
              widget.onAdd?.call(selectedGrade, weightPercent);
            },
            child: Text(
              headingText(widget.data.l10n.grade_calculator_add),
              style: appStyle.fonts.H_18px.apply(
                color: appStyle.colors.textPrimaryLight,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> showSubjectBottomSheetSettings(
  BuildContext context,
  AppInitialization data,
  SubjectCacheModel subject, {
  void Function(int grade, int weight)? onAddFromCalculator,
}) async {
  showFirkaBottomSheet(context, [
    Text(
      headingText(data.l10n.subject),
      style: appStyle.fonts.H_H2.apply(color: appStyle.colors.textPrimary),
    ),
    SizedBox(height: 20),
    GestureDetector(
      onTap: () {
        Navigator.pop(context);
        showGradeCalculatorBottomSheet(
          context,
          data,
          subject,
          onAdd: onAddFromCalculator,
        );
      },
      child: FirkaCard.single(
        margin: EdgeInsets.all(0),
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            FirkaIconWidget(
              FirkaIconType.majesticons,
              Majesticon.calculatorSolid,
              size: 24,
              color: appStyle.colors.accent,
            ),
            SizedBox(width: 8),
            Text(
              data.l10n.grade_calculator,
              style: appStyle.fonts.B_16SB.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    ),
    SizedBox(height: 10),
    GestureDetector(
      onTap: () {
        Navigator.pop(context);
        context.push('/subject-customize', extra: subject);
      },
      child: FirkaCard.single(
        margin: EdgeInsets.all(0),
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            FirkaIconWidget(
              FirkaIconType.majesticons,
              Majesticon.flower2Solid,
              size: 24,
              color: appStyle.colors.accent,
            ),
            SizedBox(width: 8),
            Text(
              data.l10n.s_subj_customize,
              style: appStyle.fonts.B_16SB.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    ),
  ]);
}

/// A news item or update note, with the buttons set on services.firka.app.
/// Completes when the sheet is closed.
Future<void> showNewsBottomSheet(
  BuildContext context,
  AppInitialization data,
  NewsItem news,
) {
  final buttons = news.buttons.isEmpty
      ? [NewsButton(data.l10n.news_ok, '', primary: true)]
      : news.buttons;

  return showFirkaBottomSheet(context, [
    Text(
      news.title,
      style: appStyle.fonts.H_18px.apply(color: appStyle.colors.textPrimary),
    ),
    SizedBox(height: 4),
    Text(
      [
        news.createdAt.format(data.l10n, FormatMode.yyyymmdd),
        if (news.version != null) 'v${news.version}',
      ].join(' · '),
      style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
    ),
    SizedBox(height: 20),
    FirkaCard.single(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: Html(
          data: news.html,
          onLinkTap: (url, map, element) {
            if (url != null) launchUrlString(url);
          },
          style: {
            "*": Style.fromTextStyle(
              appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
            ),
            "img": Style(width: Width(100, Unit.percent)),
          },
        ),
      ),
    ),
    SizedBox(height: 20),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final button in buttons)
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop();
              if (button.url.startsWith('/')) {
                appRouter?.push(button.url);
              } else if (button.url.isNotEmpty) {
                launchUrlString(
                  button.url,
                  mode: LaunchMode.externalApplication,
                );
              }
            },
            child: FirkaButton(
              text: button.label,
              bgColor: button.primary
                  ? appStyle.colors.accent
                  : appStyle.colors.buttonSecondaryFill,
              fontStyle: appStyle.fonts.B_16SB.apply(
                color: button.primary
                    ? appStyle.colors.textPrimaryLight
                    : appStyle.colors.textPrimary,
              ),
            ),
          ),
      ],
    ),
  ]);
}
