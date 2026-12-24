import 'package:uuid/uuid.dart';

class UuidGenerator {
  static const Uuid _uuid = Uuid();

  /// Generates a random UUID v4 string.
  static String generate() {
    return _uuid.v4();
  }
}
