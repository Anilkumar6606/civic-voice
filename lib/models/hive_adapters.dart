import 'package:hive/hive.dart';
import '../utils/constants.dart';

// SyncStatus adapter
class SyncStatusAdapter extends TypeAdapter<SyncStatus> {
  @override
  final typeId = 1;

  @override
  SyncStatus read(BinaryReader reader) {
    final index = reader.readByte();
    return SyncStatus.values[index];
  }

  @override
  void write(BinaryWriter writer, SyncStatus obj) {
    writer.writeByte(obj.index);
  }
}

// ReportPriority adapter
class ReportPriorityAdapter extends TypeAdapter<ReportPriority> {
  @override
  final typeId = 2;

  @override
  ReportPriority read(BinaryReader reader) {
    final index = reader.readByte();
    return ReportPriority.values[index];
  }

  @override
  void write(BinaryWriter writer, ReportPriority obj) {
    writer.writeByte(obj.index);
  }
}

// Priority adapter
class PriorityAdapter extends TypeAdapter<Priority> {
  @override
  final typeId = 3;

  @override
  Priority read(BinaryReader reader) {
    final index = reader.readByte();
    return Priority.values[index];
  }

  @override
  void write(BinaryWriter writer, Priority obj) {
    writer.writeByte(obj.index);
  }
}

// Enum for sync status
enum SyncStatus {
  pending,
  syncing,
  synced,
  failed,
}

extension SyncStatusExtension on SyncStatus {
  String get value => toString().split('.').last;
  
  String get display {
    switch (this) {
      case SyncStatus.pending:
        return '⏳ Pending';
      case SyncStatus.syncing:
        return '🔄 Syncing';
      case SyncStatus.synced:
        return '✅ Synced';
      case SyncStatus.failed:
        return '❌ Failed';
    }
  }
}