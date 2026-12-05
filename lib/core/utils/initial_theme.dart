import 'package:flutter/material.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/data/services/storage_service.dart';

ThemeMode getInitialTheme() {
  final storage = locator<StorageService>();
  final savedTheme = storage.getValue("themeMode") ?? 'light';

  if (savedTheme == 'dark') {
    return ThemeMode.dark;
  } else if (savedTheme == 'auto') {
    return ThemeMode.system;
  }
  return ThemeMode.light;
}