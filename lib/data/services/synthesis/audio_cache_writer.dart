import 'dart:io';
import 'dart:typed_data';

import 'package:neiroha/data/ai/protocols/audio/wav_utils.dart';
import 'package:neiroha/domain/synthesis/tts_event.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:neiroha/data/storage/browser_fs/browser_file_system.dart';

/// Writes beside the destination so rename is atomic on the same volume.
///
/// Browsers buffer in memory instead: the browser file system copies the
/// whole file on every append and is not told about renames, so the file
/// is written once on commit and stored right away.
class AudioCacheWriter {
  AudioCacheWriter(this.destination, this.format);

  final String destination;
  final TtsAudioFormat format;
  RandomAccessFile? _file;
  late final File _temporary = File(
    '$destination.${const Uuid().v4()}.partial',
  );
  int _length = 0;
  bool _committed = false;
  BytesBuilder? _buffer;

  Future<void> open() async {
    format.validate();
    await File(destination).parent.create(recursive: true);
    if (kIsWeb) {
      _buffer = BytesBuilder(copy: false);
      if (format.encoding == AudioEncoding.pcmS16le) {
        _buffer!.add(Uint8List(44));
      }
      return;
    }
    _file = await _temporary.open(mode: FileMode.write);
    if (format.encoding == AudioEncoding.pcmS16le) {
      await _file!.writeFrom(Uint8List(44));
    }
  }

  Future<void> add(Uint8List bytes) async {
    // A single utterance cannot grow without bound on disk or in the player.
    if (_length + bytes.length > 256 * 1024 * 1024) {
      throw const FormatException(
        'Audio exceeded the 256 MiB utterance limit.',
      );
    }
    if (_buffer case final buffer?) {
      buffer.add(Uint8List.fromList(bytes));
    } else {
      await _file!.writeFrom(bytes);
    }
    _length += bytes.length;
  }

  Future<String> commit() async {
    if (_length == 0) throw const FormatException('Empty synthesis audio.');
    if (format.encoding == AudioEncoding.pcmS16le) {
      if (_length % (2 * format.channels!) != 0) {
        throw const FormatException('Incomplete PCM sample frame.');
      }
      final header = wrapPcmAsWav(
        Uint8List(0),
        sampleRate: format.sampleRate!,
        channels: format.channels!,
      );
      final view = ByteData.sublistView(header);
      view.setUint32(4, 36 + _length, Endian.little);
      view.setUint32(40, _length, Endian.little);
      if (_buffer case final buffer?) {
        final bytes = buffer.takeBytes()..setRange(0, 44, header);
        buffer.add(bytes);
      } else {
        await _file!.setPosition(0);
        await _file!.writeFrom(header);
      }
    }
    if (_buffer case final buffer?) {
      if (await File(destination).exists()) {
        throw FileSystemException(
          'Audio destination already exists',
          destination,
        );
      }
      await File(destination).writeAsBytes(buffer.takeBytes(), flush: true);
      _buffer = null;
      _committed = true;
      await flushBrowserFileSystem();
      return destination;
    }
    await _file!.flush();
    await _file!.close();
    _file = null;
    // Callers choose a unique destination; never replace an existing cache.
    if (await File(destination).exists()) {
      throw FileSystemException(
        'Audio destination already exists',
        destination,
      );
    }
    await _temporary.rename(destination);
    _committed = true;
    return destination;
  }

  Future<void> abort() async {
    _buffer = null;
    final file = _file;
    _file = null;
    await file?.close();
    if (!_committed && await _temporary.exists()) await _temporary.delete();
  }
}
