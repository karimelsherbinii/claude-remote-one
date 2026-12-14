import 'dart:typed_data';

/// Wraps raw 16-bit little-endian PCM samples in a WAV (RIFF) header.
abstract final class WavFileBuilder {
  static const int _headerLength = 44;
  static const int _bitsPerSample = 16;

  static Uint8List fromPcm16({
    required Uint8List samples,
    required int sampleRate,
    int channelCount = 1,
  }) {
    final bytesPerSecond = sampleRate * channelCount * _bitsPerSample ~/ 8;
    final blockAlign = channelCount * _bitsPerSample ~/ 8;
    final header = ByteData(_headerLength)
      ..setUint32(0, 0x52494646) // "RIFF"
      ..setUint32(4, 36 + samples.length, Endian.little)
      ..setUint32(8, 0x57415645) // "WAVE"
      ..setUint32(12, 0x666d7420) // "fmt "
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little) // PCM
      ..setUint16(22, channelCount, Endian.little)
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, bytesPerSecond, Endian.little)
      ..setUint16(32, blockAlign, Endian.little)
      ..setUint16(34, _bitsPerSample, Endian.little)
      ..setUint32(36, 0x64617461) // "data"
      ..setUint32(40, samples.length, Endian.little);
    return (BytesBuilder(copy: false)
          ..add(header.buffer.asUint8List())
          ..add(samples))
        .takeBytes();
  }
}
