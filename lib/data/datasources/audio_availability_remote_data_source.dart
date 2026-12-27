import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/audio_availability_manifest.dart';
import 'audio_catalog_data_source.dart';

class AudioAvailabilityRemoteDataSource {
  final Dio _dio;

  /// Receives the voices of each list.
  final AudioCatalogDataSource? _catalog;

  /// Another list for a trial build, with
  /// `--dart-define=AUDIO_CATALOG_URL=…`.
  static const String _manifestUrl = String.fromEnvironment(
    'AUDIO_CATALOG_URL',
    defaultValue:
        'https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main/availability.json',
  );

  /// The reciters are asked for one after the other: one download serves them
  /// all.
  static const Duration _shared = Duration(seconds: 30);
  Future<AudioAvailabilityManifest>? _last;
  DateTime? _lastAt;

  AudioAvailabilityRemoteDataSource(
    this._dio, {
    AudioCatalogDataSource? catalog,
  }) : _catalog = catalog;

  /// Whether this phone has never had the list of the voices, as right after
  /// an update from an app that knew only Imam Sarr.
  Future<bool> isListMissing() async {
    final catalog = _catalog;
    return catalog != null && !(await catalog.load()).isReceived;
  }

  Future<AudioAvailabilityManifest> fetchManifest() {
    final now = DateTime.now();
    final last = _last;
    if (last != null && now.difference(_lastAt!) < _shared) return last;
    _lastAt = now;
    final fetched = _fetchManifest();
    _last = fetched;
    fetched.then((_) {}, onError: (Object _) => _last = null);
    return fetched;
  }

  Future<AudioAvailabilityManifest> _fetchManifest() async {
    final response = await _dio.get(_manifestUrl);

    dynamic payload = response.data;
    if (payload is String) {
      payload = json.decode(payload);
    }

    if (payload is! Map) {
      throw const FormatException(
        'Invalid availability manifest: payload must be an object',
      );
    }

    final normalizedPayload = payload.map(
      (key, value) => MapEntry('$key', value),
    );

    final manifest = AudioAvailabilityManifest.fromJson(normalizedPayload);
    await _catalog?.save(manifest.archives);
    return manifest;
  }

  Future<AudioReciterAvailabilityEntry?> fetchReciterAvailability(
    String reciterId,
  ) async {
    final manifest = await fetchManifest();
    return manifest.reciterById(reciterId);
  }
}
