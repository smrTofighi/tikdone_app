import 'package:flutter/material.dart';
import 'package:tikdone_app/gen/fonts.gen.dart';
import '../values/colors.dart';

ThemeData darkTheme() {
  return ThemeData(
    useMaterial3: false,
    fontFamily: FontFamily.samim,
    brightness: Brightness.dark, // این خط کلیدی است
    primaryColor: AppColors.primary,

    // پس‌زمینه اصلی (مثلاً مشکی یا سرمه‌ای خیلی تیره)
    scaffoldBackgroundColor: AppColors.neutral,

    // رنگ کارت‌ها و باکس‌ها
    cardColor: AppColors.cardDark,

    shadowColor: Colors.black.withValues(alpha: 0.3),

    appBarTheme: const AppBarTheme(
      iconTheme: IconThemeData(color: Colors.white),
      backgroundColor: AppColors.neutral,
      elevation: 0,
    ),

    bottomAppBarTheme: const BottomAppBarThemeData(color: AppColors.cardDark),

    // آیکون‌ها و متن‌های عمومی
    iconTheme: const IconThemeData(color: Colors.white),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Colors.white),
      bodyMedium: TextStyle(color: Colors.white70),
    ),
  );
}
