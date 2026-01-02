import 'package:hive/hive.dart';
import 'package:json_annotation/json_annotation.dart';

part 'habit_model.g.dart';

@JsonSerializable()
@HiveType(typeId: 0)
class HabitModel extends HiveObject {
  @JsonKey(name: '\$id')
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title; // Gunakan 'title' agar cocok dengan Statistik/Dashboard

  @HiveField(2)
  int progress; // Bisa diubah (tidak final) agar mudah di-update

  @HiveField(3)
  final int target;

  @JsonKey(name: '\$createdAt')
  @HiveField(4)
  final DateTime createdAt; // Wajib untuk Statistik Harian

  @HiveField(5)
  final String userId; // Wajib untuk Appwrite/Sync

  @HiveField(6)
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool needsSync;

  @HiveField(7)
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? tempId;

  HabitModel({
    required this.id,
    required this.title,
    required this.progress,
    required this.target,
    required this.createdAt,
    required this.userId,
    this.needsSync = false,
    this.tempId,
  });

  // Factory Methods (Penting untuk Appwrite Service)
  factory HabitModel.fromJson(Map<String, dynamic> json) =>
      _$HabitModelFromJson(json);

  Map<String, dynamic> toJson() => _$HabitModelToJson(this);

  // CopyWith (Penting untuk HabitProvider)
  HabitModel copyWith({
    String? id,
    String? title,
    int? progress,
    int? target,
    DateTime? createdAt,
    String? userId,
    bool? needsSync,
    String? tempId,
  }) {
    return HabitModel(
      id: id ?? this.id,
      title: title ?? this.title,
      progress: progress ?? this.progress,
      target: target ?? this.target,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
      needsSync: needsSync ?? this.needsSync,
      tempId: tempId ?? this.tempId,
    );
  }
}