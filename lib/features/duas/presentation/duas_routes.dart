import 'package:go_router/go_router.dart';

import '../domain/dua_models.dart';
import 'screens/dua_category_screen.dart';
import 'screens/dua_reader_screen.dart';
import 'screens/dua_search_screen.dart';
import 'screens/duas_home_screen.dart';

/// `/duas` and its pages; `/duas/adhkar/<kind.ref>` opens a set. Reader pages take an optional `?dua=<id>` to open on.
final duasRoute = GoRoute(
  path: '/duas',
  builder: (context, state) => const DuasHomeScreen(),
  routes: [
    GoRoute(
      path: 'category/:id',
      builder: (context, state) =>
          DuaCategoryScreen(categoryId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: 'chapter/:id',
      redirect: (context, state) =>
          int.tryParse(state.pathParameters['id']!) == null ? '/duas' : null,
      builder: (context, state) => DuaReaderScreen(
        source: ChapterSource(int.parse(state.pathParameters['id']!)),
        initialDuaId: state.uri.queryParameters['dua'],
      ),
    ),
    GoRoute(
      path: 'adhkar/:kind',
      redirect: (context, state) =>
          _adhkarKind(state.pathParameters['kind']!) == null ? '/duas' : null,
      builder: (context, state) => DuaReaderScreen(
        source: AdhkarSource(_adhkarKind(state.pathParameters['kind']!)!),
        initialDuaId: state.uri.queryParameters['dua'],
      ),
    ),
    GoRoute(
      path: 'search',
      builder: (context, state) => const DuaSearchScreen(),
    ),
    GoRoute(
      path: 'favourites',
      builder: (context, state) => DuaReaderScreen(
        source: const FavouritesSource(),
        initialDuaId: state.uri.queryParameters['dua'],
      ),
    ),
  ],
);

/// `morning`, `after-dhuhr`, or the kind's name (`afterDhuhr`).
AdhkarKind? _adhkarKind(String name) =>
    AdhkarKind.values.where((k) => k.ref == name || k.name == name).firstOrNull;
