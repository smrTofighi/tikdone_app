import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:tikdone_app/binding.dart';
import 'package:tikdone_app/core/locator/locator.dart';
import 'package:tikdone_app/core/routes/pages.dart';
import 'package:tikdone_app/core/routes/routes.dart';
import 'package:tikdone_app/data/services/notification_service.dart';
import 'core/themes/light_theme.dart';
import 'core/themes/dark_theme.dart';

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
  await GetStorage.init();
  setUpLocator();
  await   locator<NotificationService>().init();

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
      theme: lightTheme(), 
      darkTheme: darkTheme(), 
      themeMode: getInitialTheme(),
      localizationsDelegates: [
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
