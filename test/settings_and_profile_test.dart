import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get/get.dart';
import 'package:tikdone_app/core/errors/failure.dart';
import 'package:tikdone_app/core/themes/light_theme.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/profile/repository/profile_repository.dart';
import 'package:tikdone_app/features/profile/view_model/profile_view_model.dart';
import 'package:tikdone_app/features/profile/views/pages/profile_page.dart';
import 'package:tikdone_app/features/settings/repository/settings_repository.dart';
import 'package:tikdone_app/features/settings/view_model/setting_view_model.dart';
import 'package:tikdone_app/features/settings/views/settings_page.dart';

class _FakeAuthViewModel extends GetxController implements AuthViewModel {
  @override
  final Rxn<UserModel> currentUser = Rxn<UserModel>(
    UserModel(name: 'علی رضایی', email: 'ali@example.com'),
  );

  @override
  void updateCurrentUser(UserModel updatedUser) {
    currentUser.value = updatedUser;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsRepository implements SettingsRepository {
  String savedTheme = 'light';
  String? lastOldPassword;
  String? lastNewPassword;
  bool loggedOut = false;

  @override
  String getAppVersion() => '1.0.0';

  @override
  String getThemeMode() => savedTheme;

  @override
  Future<void> saveThemeMode(String mode) async {
    savedTheme = mode;
  }

  @override
  Future<Either<Failure, void>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    lastOldPassword = oldPassword;
    lastNewPassword = newPassword;
    return right(null);
  }

  @override
  Future<Either<Failure, void>> logout() async {
    loggedOut = true;
    return right(null);
  }
}

class _FakeProfileRepository implements ProfileRepository {
  String? lastUpdatedName;
  File? lastUploadedFile;

  @override
  Future<Either<Failure, UserModel>> getProfile() async {
    return right(UserModel(name: 'علی رضایی', email: 'ali@example.com'));
  }

  @override
  Future<Either<Failure, String>> uploadProfileImage({
    required File imageFile,
  }) async {
    lastUploadedFile = imageFile;
    return right('https://example.com/avatar.png');
  }

  @override
  Future<Either<Failure, UserModel>> updateProfile({
    required String name,
    required String email,
    String? currentImageUrl,
    File? newImageFile,
  }) async {
    lastUpdatedName = name;
    lastUploadedFile = newImageFile;
    return right(
      UserModel(
        name: name,
        email: email,
        image: newImageFile != null
            ? 'https://example.com/avatar.png'
            : currentImageUrl,
      ),
    );
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('SettingsPage omits stats row and reflects user updates',
      (tester) async {
    final fakeAuth = _FakeAuthViewModel();
    final fakeRepo = _FakeSettingsRepository();
    Get.put<AuthViewModel>(fakeAuth);
    Get.put<SettingsViewModel>(SettingsViewModel(repository: fakeRepo));

    await tester.pumpWidget(
      GetMaterialApp(
        theme: lightTheme(),
        home: const SettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تنظیمات'), findsOneWidget);
    expect(find.text('علی رضایی'), findsOneWidget);
    expect(find.text('ali@example.com'), findsOneWidget);

    // Ensure old stat containers are removed
    expect(find.text('تسک تکمیل‌شده'), findsNothing);
    expect(find.text('زنجیره پیوسته'), findsNothing);
    expect(find.text('بهره‌وری امروز'), findsNothing);

    // Ensure footer displays Vernacode credit and version
    expect(find.text('قدرت گرفته شده توسط ورناکد'), findsOneWidget);
    expect(find.text('نسخه 1.0.0'), findsOneWidget);

    // Ensure reactive update works when user edits profile
    fakeAuth.updateCurrentUser(
      UserModel(name: 'محمد کریمی', email: 'ali@example.com'),
    );
    await tester.pump();
    expect(find.text('محمد کریمی'), findsOneWidget);
  });

  testWidgets('ProfilePage allows editing account name and saves via repository',
      (tester) async {
    final fakeAuth = _FakeAuthViewModel();
    final fakeProfileRepo = _FakeProfileRepository();
    Get.put<AuthViewModel>(fakeAuth);
    final profileVM =
        Get.put<ProfileViewModel>(ProfileViewModel(repository: fakeProfileRepo));

    await tester.pumpWidget(
      GetMaterialApp(
        theme: lightTheme(),
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );
    Get.to(() => const ProfilePage());
    await tester.pumpAndSettle();

    expect(find.text('پروفایل و حساب کاربری'), findsOneWidget);
    expect(find.text('ali@example.com'), findsWidgets);

    final nameField = find.byType(TextFormField);
    expect(nameField, findsOneWidget);

    await tester.enterText(nameField, 'محمد رضایی');
    await tester.pump();
    expect(profileVM.namePreview.value, 'محمد رضایی');

    await tester.ensureVisible(find.text('ذخیره تغییرات'));
    await tester.tap(find.text('ذخیره تغییرات'));
    await tester.pumpAndSettle();

    expect(fakeProfileRepo.lastUpdatedName, 'محمد رضایی');
    expect(fakeAuth.currentUser.value?.name, 'محمد رضایی');
  });

  testWidgets(
      'Change password sheet handles keyboard insets cleanly and closes on submit',
      (tester) async {
    addTearDown(tester.view.resetViewInsets);
    final fakeAuth = _FakeAuthViewModel();
    final fakeRepo = _FakeSettingsRepository();
    Get.put<AuthViewModel>(fakeAuth);
    Get.put<SettingsViewModel>(SettingsViewModel(repository: fakeRepo));

    await tester.pumpWidget(
      GetMaterialApp(
        theme: lightTheme(),
        home: const SettingsPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('تغییر رمز عبور'));
    await tester.tap(find.text('تغییر رمز عبور'));
    await tester.pumpAndSettle();

    // Simulate open keyboard
    tester.view.viewInsets = FakeViewPadding(
      bottom: 320 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));

    await tester.enterText(fields.at(0), 'oldpass123');
    await tester.enterText(fields.at(1), 'newpass123');
    await tester.enterText(fields.at(2), 'newpass123');

    await tester.ensureVisible(find.text('ثبت رمز عبور جدید'));
    await tester.tap(find.text('ثبت رمز عبور جدید'));
    await tester.pumpAndSettle();

    expect(fakeRepo.lastOldPassword, 'oldpass123');
    expect(fakeRepo.lastNewPassword, 'newpass123');
    expect(find.text('ثبت رمز عبور جدید'), findsNothing);
  });
}
