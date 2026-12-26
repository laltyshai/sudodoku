import 'package:flutter/services.dart';
import 'package:sudoku_core/sudoku_core.dart';

/// Loads all levels in order. Level `n` is at index `n - 1`.
Future<List<Level>> loadLevels(AssetBundle bundle) async =>
    decodeLevels(await bundle.loadString('assets/draft_levels.txt'));
