// Renames the game everywhere a player can see the title.
//
//   dart run tool/rename.dart "New Title"
//
// Updates lib/app/brand.dart (used by every screen), the browser tab and
// install name (web/index.html, web/manifest.json), the Windows window title
// and file properties, the pubspec description and the README heading.
// Package and folder names (starship_frontier) are not player-facing and stay.

import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  if (args.length != 1 || args.first.trim().isEmpty) {
    stderr.writeln('Usage: dart run tool/rename.dart "New Title"');
    exit(64);
  }
  final title = args.first.trim();
  if (RegExp(r'["\\$]').hasMatch(title)) {
    stderr.writeln('A title cannot contain double quotes, backslashes or dollar signs.');
    exit(64);
  }
  final html = const HtmlEscape().convert(title);
  final brand = File('lib/app/brand.dart').readAsStringSync();
  final desc = RegExp(r'''const kGameDescription = (['"])(.*?)\1;''').firstMatch(brand)!.group(2)!;

  edit('lib/app/brand.dart', (s) => s.replaceFirst(RegExp(r'''const kGameTitle = (['"]).*?\1;'''), 'const kGameTitle = "$title";'));

  edit('web/index.html', (s) => s
      .replaceFirst(RegExp(r'<title>.*?</title>'), '<title>$html</title>')
      .replaceFirst(RegExp(r'<meta name="apple-mobile-web-app-title" content="[^"]*">'), '<meta name="apple-mobile-web-app-title" content="$html">')
      .replaceFirst(RegExp(r'<meta name="description" content="[^"]*">'), '<meta name="description" content="${const HtmlEscape().convert('$title: $desc')}">'));

  edit('web/manifest.json', (s) {
    final j = jsonDecode(s) as Map<String, dynamic>;
    j['name'] = title;
    j['short_name'] = title.length <= 12 ? title : title.split(' ').first;
    j['description'] = '$title: $desc';
    return '${const JsonEncoder.withIndent('    ').convert(j)}\n';
  });

  edit('windows/runner/main.cpp', (s) => s.replaceFirst(RegExp(r'window\.Create\(L"[^"]*"'), 'window.Create(L"$title"'));
  edit('windows/runner/Runner.rc', (s) => s
      .replaceFirst(RegExp(r'VALUE "FileDescription", "[^"]*"'), 'VALUE "FileDescription", "$title"')
      .replaceFirst(RegExp(r'VALUE "ProductName", "[^"]*"'), 'VALUE "ProductName", "$title"'));

  edit('pubspec.yaml', (s) => s.replaceFirst(RegExp(r'^description: .*$', multiLine: true), 'description: "$title: $desc"'));
  edit('README.md', (s) => s.replaceFirst(RegExp(r'^# .*$', multiLine: true), '# $title'));

  stdout.writeln('Renamed to "$title". Rebuild to see it: rm -rf build/web && flutter build web --release --no-wasm-dry-run');
}

void edit(String path, String Function(String) f) {
  final file = File(path);
  final before = file.readAsStringSync();
  final after = f(before);
  file.writeAsStringSync(after);
  stdout.writeln('${before == after ? 'unchanged' : 'updated  '}  $path');
}
