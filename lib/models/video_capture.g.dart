// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_capture.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class VideoCaptureAdapter extends TypeAdapter<VideoCapture> {
  @override
  final int typeId = 1;

  @override
  VideoCapture read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return VideoCapture(
      id: fields[0] as String,
      ticketId: fields[1] as String,
      idCliente: fields[2] as String,
      serialOnu: fields[3] as String,
      senalDbm: fields[4] as String,
      confidence: fields[5] as double,
      timestamp: fields[6] as DateTime,
      framePaths: (fields[7] as List).cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, VideoCapture obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.ticketId)
      ..writeByte(2)
      ..write(obj.idCliente)
      ..writeByte(3)
      ..write(obj.serialOnu)
      ..writeByte(4)
      ..write(obj.senalDbm)
      ..writeByte(5)
      ..write(obj.confidence)
      ..writeByte(6)
      ..write(obj.timestamp)
      ..writeByte(7)
      ..write(obj.framePaths);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoCaptureAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
