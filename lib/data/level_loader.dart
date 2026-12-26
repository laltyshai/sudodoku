import 'package:flutter/services.dart';
import 'package:sudoku_core/sudoku_core.dart';

/// Names the levels that progress files belong to, so that progress on other
/// levels with the same numbers is refused. Once the real levels are frozen
/// this never changes again, also not when levels are added.
const levelSet = 'draft';

/// Loads all levels in order. Level `n` is at index `n - 1`.
Future<List<Level>> loadLevels(AssetBundle bundle) async =>
    decodeLevels(await bundle.loadString('assets/draft_levels.txt'));
