
import 'dart:math';

class Tile {
  final int value;
  final String id;
  bool isNew;
  bool isMerged;

  Tile(this.value, {this.isNew = false, this.isMerged = false})
      : id = '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(99999)}';
}
