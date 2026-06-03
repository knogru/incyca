import 'dart:typed_data';

extension ByteListExtensions on List<int> {
  int toUint16({int offset = 0, Endian endian = Endian.little}) {
    final byteData = ByteData.sublistView(Uint8List.fromList(this), offset);
    return byteData.getUint16(0, endian);
  }

  int toUint8({int offset = 0}) {
    return this[offset];
  }

  bool isBitSet(int bitIndex, {int offset = 0}) {
    return (this[offset] & (1 << bitIndex)) != 0;
  }
}
