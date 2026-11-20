import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:tikdone_app/binding.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/routes/routes.dart';

// ایمپورت کردن هر دو تم
import 'core/themes/light_theme.dart';
import 'core/themes/dark_theme.dart';

// متد کمکی برای خواندن تم قبل از ران شدن اپ
ThemeMode getInitialTheme() {
  final box = GetStorage();
  final savedTheme = box.read('themeMode') ?? 'light';

  if (savedTheme == 'dark') {
    return ThemeMode.dark;
  } else if (savedTheme == 'auto') {
    return ThemeMode.system;
  }
  return ThemeMode.light;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init(); // صبر کردن برای لود کامل استوریج
  setUpLocator();
  runApp(
    const MyApp(),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ToDo Infinity',
      debugShowCheckedModeBanner: false,

      // =====================================
      // تنظیمات هسته تم‌ها
      // =====================================
      theme: lightTheme(), // تم روشن
      darkTheme: darkTheme(), // تم تاریک
      themeMode: getInitialTheme(), // خواندن ایمن تم از استوریج در لحظه استارت

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fa', 'IR'), // Farsi, IRAN
      ],
      locale: const Locale('fa', 'IR'),
      initialBinding: AuthBinding(),
      getPages: routes,
      initialRoute: AppPages.splash,
    );
  }
}
