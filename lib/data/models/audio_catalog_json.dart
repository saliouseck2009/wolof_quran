import 'package:flutter/foundation.dart' show kDebugMode;

import '../../domain/entities/audio_catalog.dart';
import '../../domain/entities/audio_mode.dart';

/// The app downloads from nowhere else, whatever the catalogue says. Another
/// platform needs a new version of the app: its format must be tried first.
const _allowedAddresses = ['https://github.com/saliouseck2009/'];

/// The sites that Quran Foundation gives in its answers.
const _foundationHosts = {
  'quranicaudio.com',
  'download.quranicaudio.com',
  'mirrors.quranicaudio.com',
  'everyayah.com',
  'verses.quran.com',
  'verses.quran.foundation',
  'audio.qurancdn.com',
};

/// Only for the trials on this computer, before a voice is published.
const _localAddress = r'^http://(10\.0\.2\.2|127\.0\.0\.1|localhost):\d+/';

bool isAllowedAudioAddress(String url) {
  // Once read, an address has no « /../ » left that would lead elsewhere.
  final address = '${Uri.tryParse(url) ?? ''}';
  return _allowedAddresses.any(address.startsWith) || _isLocal(address);
}

/// Whether a verse of Quran Foundation may be taken there.
bool isFoundationAddress(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      (uri.isScheme('https') &&
              uri.port == 443 &&
              uri.userInfo.isEmpty &&
              _foundationHosts.contains(uri.host) ||
          _isLocal('$uri'));
}

bool _isLocal(String address) =>
    kDebugMode && RegExp(_localAddress).hasMatch(address);

bool _isPattern(Object? url) =>
    url is String && url.contains('{surah}') && url.contains('{ayah}');

/// The address of one verse, 0 for the introduction.
String verseAddress(String verseUrl, int surah, int ayah) => verseUrl
    .replaceAll('{surah}', '$surah'.padLeft(3, '0'))
    .replaceAll('{ayah}', '$ayah'.padLeft(3, '0'));

/// Reads the voices of a list, and leaves out those it cannot trust: one bad
/// entry never hides the others.
List<AudioArchive> archivesFromJson(Object? list) => [
  if (list is List)
    for (final entry in list)
      if (entry is Map) ?_archiveFromJson(entry),
];

/// -9 dB and +1.5 dB: our Wolof is already close to the loudest it can be.
const _minWolofGain = -6;
const _maxWolofGain = 1;

AudioArchive? _archiveFromJson(Map<dynamic, dynamic> json) {
  final AudioArchiveContent content;
  switch (json['content']) {
    case 'arabic':
      content = AudioArchiveContent.arabic;
    case 'wolof':
      content = AudioArchiveContent.wolof;
    default:
      return null; // Imam Sarr, whose archives keep their own way.
  }
  final id = json['id'];
  final name = json['name'];
  final baseUrl = json['baseUrl'];
  final surahs = json['surahs'];
  // The id names a folder of the phone.
  if (id is! String || !RegExp(r'^[a-z0-9][a-z0-9-]*$').hasMatch(id)) {
    return null;
  }
  if (name is! String || name.trim().isEmpty) return null;
  if (surahs is! Map) return null;
  final isFoundation = json['layout'] == 'foundation';
  // Their voices have no archive of ours: it would be a copy.
  if (isFoundation != isFoundationVoice(id)) return null;
  if (!isFoundation &&
      (baseUrl is! String || !isAllowedAudioAddress(baseUrl))) {
    return null;
  }
  final String? verseUrl;
  switch (json['layout']) {
    case null || 'zip':
      verseUrl = null;
    case 'files':
      final url = json['verseUrl'];
      if (!_isPattern(url) ||
          !isAllowedAudioAddress(verseAddress(url as String, 1, 1))) {
        return null;
      }
      verseUrl = url;
    case 'foundation':
      final url = json['verseUrl'];
      if (!_isPattern(url) ||
          !isFoundationAddress(verseAddress(url as String, 1, 1))) {
        return null;
      }
      verseUrl = url;
    default:
      return null; // For a later version of the app.
  }

  final arabicName = json['arabicName'];
  return AudioArchive(
    id: id,
    name: name,
    arabicName: arabicName is String ? arabicName : '',
    content: content,
    baseUrl: isFoundation ? '' : baseUrl as String,
    verseUrl: verseUrl,
    allowVideoExport: json['allowVideoExport'] == true,
    isWithdrawn: json['withdrawn'] == true,
    wolofGains: {
      for (final MapEntry(:key, :value) in surahs.entries)
        if (int.tryParse('$key') case final surah?)
          if (value case {'wolofGain': final int gain})
            surah: gain.clamp(_minWolofGain, _maxWolofGain),
    },
    surahs: {
      for (final MapEntry(:key, :value) in surahs.entries)
        if (int.tryParse('$key') case final surah?
            when surah >= 1 && surah <= 114)
          if (value case {
            'bytes': final int bytes,
            'version': final int version,
          } when bytes > 0)
            surah: (bytes: bytes, version: version),
    },
  );
}

List<Map<String, Object?>> archivesToJson(List<AudioArchive> archives) => [
  for (final archive in archives)
    {
      'id': archive.id,
      'name': archive.name,
      'arabicName': archive.arabicName,
      'content': archive.content.name,
      if (!archive.isFoundation) 'baseUrl': archive.baseUrl,
      if (archive.verseUrl case final url?) ...{
        'layout': archive.isFoundation ? 'foundation' : 'files',
        'verseUrl': url,
      },
      'allowVideoExport': archive.allowVideoExport,
      if (archive.isWithdrawn) 'withdrawn': true,
      'surahs': {
        for (final MapEntry(:key, :value) in archive.surahs.entries)
          '$key': {'bytes': value.bytes, 'version': value.version},
      },
    },
];
