import 'dart:io';
import 'dart:typed_data';

import 'package:design_maker/services/font_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('FontStore rejects non-font extensions and empty bytes', () async {
    final tmp = await Directory.systemTemp.createTemp('font_store_test');
    addTearDown(() => tmp.delete(recursive: true));

    expect(
      () => FontStore.importBytes(
        fileName: 'notes.txt',
        bytes: Uint8List(32),
        directoryOverride: tmp,
      ),
      throwsFormatException,
    );
    expect(
      () => FontStore.importBytes(
        fileName: 'tiny.ttf',
        bytes: Uint8List(4),
        directoryOverride: tmp,
      ),
      throwsFormatException,
    );
  });

  test(
    'FontStore imports, persists, reloads, and removes a valid TTF',
    () async {
      final tmp = await Directory.systemTemp.createTemp('font_store_test');
      addTearDown(() => tmp.delete(recursive: true));

      final bytes = await File('assets/fonts/Poppins-Regular.ttf')
          .readAsBytes();
      final imported = await FontStore.importBytes(
        fileName: 'My_Preeti.ttf',
        bytes: bytes,
        directoryOverride: tmp,
      );

      expect(imported.label, 'My Preeti');
      expect(imported.family, startsWith('custom_my_preeti_'));
      expect(await File(imported.path).exists(), isTrue);
      expect(FontStore.fonts.any((f) => f.family == imported.family), isTrue);

      await FontStore.loadAll();
      expect(FontStore.fonts.any((f) => f.family == imported.family), isTrue);

      await FontStore.remove(imported);
      expect(await File(imported.path).exists(), isFalse);
      expect(FontStore.fonts.any((f) => f.family == imported.family), isFalse);
    },
  );
}
