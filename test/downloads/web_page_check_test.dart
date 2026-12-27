// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/downloads/background/web_page_check.dart';

void main() {
  final cases = [
    (name: 'a doctype page', head: '\r\n<!DOCTYPE html>\n<html>', page: true),
    (name: 'a bare html page', head: '<html lang="en"><head>', page: true),
    (
      name: 'a page with a byte order mark',
      head: '\uFEFF<!doctype html>',
      page: true,
    ),
    (name: 'a commented page', head: '<!-- cached --><html>', page: true),
    (name: 'a JPEG', head: '\xFF\xD8\xFF\xE0\x00\x10JFIF', page: false),
    (name: 'a PNG', head: '\x89PNG\r\n\x1A\n', page: false),
    (name: 'an MP4', head: '\x00\x00\x00\x18ftypmp42', page: false),
    (name: 'an empty file', head: '', page: false),
  ];
  for (final c in cases) {
    test('${c.page ? "flags" : "keeps"} ${c.name}', () {
      expect(looksLikeWebPage(utf8.encode(c.head)), c.page);
    });
  }
}
