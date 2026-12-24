import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/mushaf_repository.dart';

/// Last page seen in the mushaf, for the home; null until it is known.
class LastReadPageCubit extends Cubit<int?> {
  final MushafRepository _repository;

  LastReadPageCubit(this._repository) : super(null);

  Future<void> load() async {
    final page = await _repository.getLastReadPage();
    if (!isClosed) emit(page);
  }
}
