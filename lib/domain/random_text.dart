import 'dart:math';

String randomText(Random random, int length) {
  const characters = '0123456789abcdefghijklmnopqrstuvwxyz';

  return String.fromCharCodes(
    Iterable.generate(
      length,
      (_) => characters.codeUnitAt(random.nextInt(characters.length)),
    ),
  );
}
