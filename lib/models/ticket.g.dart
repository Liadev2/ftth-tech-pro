// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TicketAdapter extends TypeAdapter<Ticket> {
  @override
  final int typeId = 0;

  @override
  Ticket read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Ticket(
      id: fields[0] as String,
      tipo: fields[1] as String,
      direccion: fields[2] as String,
      cliente: fields[3] as String,
      descripcion: fields[4] as String,
      materialRecomendado: (fields[5] as List).cast<String>(),
      estado: fields[6] as String,
      notas: fields[7] as String?,
      fotos: (fields[8] as List).cast<String>(),
      formDataJson: (fields[9] as String?) ?? '{}',
    );
  }

  @override
  void write(BinaryWriter writer, Ticket obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.tipo)
      ..writeByte(2)
      ..write(obj.direccion)
      ..writeByte(3)
      ..write(obj.cliente)
      ..writeByte(4)
      ..write(obj.descripcion)
      ..writeByte(5)
      ..write(obj.materialRecomendado)
      ..writeByte(6)
      ..write(obj.estado)
      ..writeByte(7)
      ..write(obj.notas)
      ..writeByte(8)
      ..write(obj.fotos)
      ..writeByte(9)
      ..write(obj.formDataJson);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TicketAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
