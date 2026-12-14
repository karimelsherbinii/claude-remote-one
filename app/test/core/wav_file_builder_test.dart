import 'dart:convert';
import 'dart:typed_data';

import 'package:command_center/core/audio/wav_file_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('writes a 16 kHz mono 16-bit WAV header before the samples', () {
    final samples = Uint8List.fromList(List.filled(3200, 7));
    final wav = WavFileBuilder.fromPcm16(samples: samples, sampleRate: 16000);
    final header = ByteData.sublistView(wav, 0, 44);

    expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
    expect(ascii.decode(wav.sublist(8, 16)), 'WAVEfmt ');
    expect(ascii.decode(wav.sublist(36, 40)), 'data');
    expect(header.getUint32(4, Endian.little), 36 + 3200);
    expect(header.getUint16(22, Endian.little), 1); // channels
    expect(header.getUint32(24, Endian.little), 16000); // sample rate
    expect(header.getUint32(28, Endian.little), 32000); // bytes per second
    expect(header.getUint16(34, Endian.little), 16); // bits per sample
    expect(header.getUint32(40, Endian.little), 3200);
    expect(wav.length, 44 + 3200);
    expect(wav.sublist(44), samples);
  });
}
