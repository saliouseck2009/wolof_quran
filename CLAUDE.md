# Coran Wolof (`wolof_quran`)

Flutter app: Quran reading with Wolof audio tafsir.

## Commands

Flutter is pinned with FVM (`.fvmrc`). Always use `fvm flutter …`, never `flutter` alone.

- `fvm flutter pub get`
- `fvm flutter analyze` (no new warning allowed)
- `fvm flutter test`
- `fvm flutter run --dart-define=QUIZ_PROTOTYPE=true` (shows the quiz prototype entry)
- Format only the files you touched (`fvm dart format <files>`), never the whole tree.

## Architecture

Layered, under `lib/`:

- `core/`: config, theme, navigation (`AppRoutes`, named string routes), services, reading, helpers, widgets
- `data/`: datasources (sqflite `DatabaseHelper`, remote), models, repository implementations
- `domain/`: entities, abstract repositories, use cases
- `presentation/`: cubits/blocs (`flutter_bloc`), views, widgets
- Dependency injection with `get_it` in `lib/service_locator.dart`: datasource → repository → use cases → cubit.

Code, names, comments and commit messages are in English.

## Quiz

Before any quiz task, read `docs/quiz/REPRISE.md` first (handoff state and rules), then `docs/quiz/BRIEF-CLAUDE-CODE.md` and `docs/quiz/JOURNAL-IMPLEMENTATION.md`; for phase 2 to phase 4 tasks, also `docs/quiz/BRIEF-PHASE-2.md`, `docs/quiz/BRIEF-PHASE-3.md` and `docs/quiz/BRIEF-PHASE-4.md`.
Quiz code lives in a `quiz/` subfolder of each layer. Quiz UI texts come from the downloaded `textes` pack, never hardcoded.
