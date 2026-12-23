import '../enums.dart';
import '../identity.dart';

class MessageRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final String author;
  final String title;
  final String contentHtml;
  final String? contentText;
  final DateTime createdAt;
  final DateTime? validFrom;
  final DateTime? validTo;
  final DateTime? itemCreatedAt;
  final MessageKind kind;

  /// The backend's own label, for display only
  final String rawType;

  MessageRecord({
    required this.uid,
    int? id,
    required this.author,
    required this.title,
    required this.contentHtml,
    this.contentText,
    required this.createdAt,
    this.validFrom,
    this.validTo,
    this.itemCreatedAt,
    required this.kind,
    required this.rawType,
  }) : id = id ?? stableIdOf(uid);
}
