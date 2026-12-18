import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/technical/AppShell/app_version.dart';

void main() {
  test('shows the version declared in pubspec.yaml', () {
    final declaredVersion = RegExp(r'^version: *([0-9.]+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);

    expect(appVersionName, declaredVersion);
  });
}
