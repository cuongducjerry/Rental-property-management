// Script cau hinh Android cho SmartTro sau khi chay `flutter create .`
//
// Chay tai thu muc goc du an:   dart run tool/setup_android.dart
//
// Script se (neu chua co):
//  1. Bat core library desugaring trong android/app/build.gradle(.kts)
//     (bat buoc voi package flutter_local_notifications) va dat minSdk >= 24.
//  2. Them quyen INTERNET vao AndroidManifest.xml (Firebase + ban do OSM
//     can mang o ban release).
//  3. Doi ten hien thi cua app thanh "SmartTro".
//
// Script chay nhieu lan van an toan (idempotent).
import 'dart:io';

void main() {
  final ok = [_patchGradle(), _patchManifest()].every((r) => r);
  stdout.writeln(ok
      ? '\nXong! Tiep theo: flutterfire configure  ->  flutter run'
      : '\nCo buoc chua tu dong sua duoc - xem huong dan sua tay trong README.md');
  if (!ok) exitCode = 1;
}

bool _patchGradle() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  final isKts = kts.existsSync();
  final file = isKts ? kts : groovy;
  if (!file.existsSync()) {
    stderr.writeln('[X] Khong tim thay android/app/build.gradle(.kts). '
        'Hay chay "flutter create ." truoc.');
    return false;
  }

  var text = file.readAsStringSync();
  var changed = false;

  // 1a. Bat desugaring trong khoi compileOptions.
  if (!text.contains('oreLibraryDesugaringEnabled')) {
    final line = isKts
        ? '        isCoreLibraryDesugaringEnabled = true'
        : '        coreLibraryDesugaringEnabled true';
    final idx = text.indexOf('compileOptions {');
    if (idx < 0) {
      stderr.writeln('[X] Khong tim thay "compileOptions {" trong ${file.path}');
      return false;
    }
    final insertAt = idx + 'compileOptions {'.length;
    text = '${text.substring(0, insertAt)}\n$line${text.substring(insertAt)}';
    changed = true;
  }

  // 1b. Them thu vien desugar_jdk_libs.
  if (!text.contains('desugar_jdk_libs')) {
    final dep = isKts
        ? 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
        : "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'";
    text = '${text.trimRight()}\n\ndependencies {\n    $dep\n}\n';
    changed = true;
  }

  // 1c. Firebase Auth + Local Notifications can minSdk >= 24 va compileSdk >= 37.
  const ktsCompile = 'compileSdk = flutter.compileSdkVersion';
  const groovyCompile = 'compileSdkVersion flutter.compileSdkVersion';
  if (isKts && text.contains(ktsCompile)) {
    text = text.replaceFirst(ktsCompile, 'compileSdk = 37');
    changed = true;
  } else if (!isKts && text.contains(groovyCompile)) {
    text = text.replaceFirst(groovyCompile, 'compileSdkVersion 37');
    changed = true;
  }

  const ktsMin = 'minSdk = flutter.minSdkVersion';
  const groovyMin = 'minSdkVersion flutter.minSdkVersion';
  if (isKts && text.contains(ktsMin)) {
    text = text.replaceFirst(ktsMin, 'minSdk = maxOf(flutter.minSdkVersion, 24)');
    changed = true;
  } else if (!isKts && text.contains(groovyMin)) {
    text = text.replaceFirst(groovyMin, 'minSdkVersion Math.max(flutter.minSdkVersion, 24)');
    changed = true;
  }

  if (changed) {
    file.writeAsStringSync(text);
    stdout.writeln('[OK] Da bat desugaring + minSdk 24 trong ${file.path}');
  } else {
    stdout.writeln('[OK] ${file.path} da duoc cau hinh tu truoc');
  }
  return true;
}

bool _patchManifest() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    stderr.writeln('[X] Khong tim thay ${file.path}');
    return false;
  }
  var text = file.readAsStringSync();
  var changed = false;

  if (!text.contains('android.permission.INTERNET')) {
    final match = RegExp(r'<manifest[^>]*>').firstMatch(text);
    if (match == null) {
      stderr.writeln('[X] AndroidManifest.xml khong hop le');
      return false;
    }
    text = '${text.substring(0, match.end)}\n'
        '    <uses-permission android:name="android.permission.INTERNET"/>'
        '${text.substring(match.end)}';
    changed = true;
  }

  final label = RegExp(r'android:label="[^"]*"');
  if (label.hasMatch(text) && !text.contains('android:label="SmartTro"')) {
    text = text.replaceFirst(label, 'android:label="SmartTro"');
    changed = true;
  }

  if (changed) file.writeAsStringSync(text);
  stdout.writeln('[OK] AndroidManifest.xml: quyen INTERNET + ten app SmartTro');
  return true;
}
