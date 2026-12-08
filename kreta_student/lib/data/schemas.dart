import 'package:isar_community/isar.dart';
import 'package:kreta_student/data/models/class_average_cache_model.dart';
import 'package:kreta_student/data/models/class_group_cache_model.dart';
import 'package:kreta_student/data/models/grade_cache_model.dart';
import 'package:kreta_student/data/models/homework_cache_model.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:kreta_student/data/models/message_cache_model.dart';
import 'package:kreta_student/data/models/omission_cache_model.dart';
import 'package:kreta_student/data/models/student_cache_model.dart';
import 'package:kreta_student/data/models/subject_cache_model.dart';
import 'package:kreta_student/data/models/teacher_model.dart';
import 'package:kreta_student/data/models/test_cache_model.dart';
import 'package:kreta_student/data/models/token_model.dart';

const kretaStudentSchemas = <CollectionSchema<dynamic>>[
  TokenModelSchema,
  TeacherModelSchema,
  ClassAverageCacheModelSchema,
  ClassGroupCacheModelSchema,
  GradeCacheModelSchema,
  LessonCacheModelSchema,
  MessageCacheModelSchema,
  OmissionCacheModelSchema,
  TestCacheModelSchema,
  HomeworkCacheModelSchema,
  SubjectCacheModelSchema,
  StudentCacheModelSchema,
];
