import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tikdone_app/core/utils/custom_snackbar.dart';
import 'package:tikdone_app/data/models/user_model.dart';
import 'package:tikdone_app/features/auth/view_model/auth_view_model.dart';
import 'package:tikdone_app/features/profile/repository/profile_repository.dart';

class ProfileViewModel extends GetxController {
  late final ProfileRepository _profileRepository;
  final ImagePicker _picker = ImagePicker();

  ProfileViewModel({ProfileRepository? repository}) {
    _profileRepository = repository ?? ProfileRepository();
  }

  final Rxn<UserModel> user = Rxn<UserModel>();
  final Rx<File?> selectedImage = Rx<File?>(null);
  final RxBool isLoading = false.obs;
  final RxBool isFetching = false.obs;
  final RxString namePreview = ''.obs;

  final TextEditingController nameController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  String get currentEmail => user.value?.email ?? '';
  String get currentAvatarUrl => user.value?.image ?? '';

  bool get hasChanges {
    final originalName = user.value?.name.trim() ?? '';
    final currentName = nameController.text.trim();
    return currentName != originalName || selectedImage.value != null;
  }

  @override
  void onInit() {
    super.onInit();
    _loadInitialUser();
    nameController.addListener(() {
      final text = nameController.text.trim();
      namePreview.value = text.isEmpty ? 'کاربر تیک‌دان' : text;
    });
  }

  void _loadInitialUser() {
    if (Get.isRegistered<AuthViewModel>()) {
      final authVM = Get.find<AuthViewModel>();
      final loadedUser = authVM.currentUser.value ?? authVM.repository.userModel;
      _applyUser(loadedUser);
    } else {
      fetchProfile();
    }
  }

  void _applyUser(UserModel loadedUser) {
    user.value = loadedUser;
    nameController.text = loadedUser.name;
    namePreview.value =
        loadedUser.name.trim().isEmpty ? 'کاربر تیک‌دان' : loadedUser.name;
  }

  Future<void> fetchProfile() async {
    isFetching.value = true;
    final res = await _profileRepository.getProfile();
    res.fold(
      (failure) {},
      (fetchedUser) {
        _applyUser(fetchedUser);
        if (Get.isRegistered<AuthViewModel>()) {
          Get.find<AuthViewModel>().updateCurrentUser(fetchedUser);
        }
      },
    );
    isFetching.value = false;
  }

  Future<void> pickImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1024,
    );
    if (pickedFile != null) {
      selectedImage.value = File(pickedFile.path);
    }
  }

  void clearSelectedImage() {
    selectedImage.value = null;
  }

  Future<void> saveProfile(BuildContext context) async {
    final trimmedName = nameController.text.trim();
    if (trimmedName.isEmpty) {
      CustomSnackbar.showError(context, 'لطفاً نام حساب کاربری را وارد کنید.');
      return;
    }
    if (trimmedName.length < 2) {
      CustomSnackbar.showError(
        context,
        'نام حساب کاربری باید حداقل ۲ کاراکتر باشد.',
      );
      return;
    }
    if (!hasChanges) {
      CustomSnackbar.showInfo(context, 'تغییری برای ذخیره ایجاد نشده است.');
      return;
    }

    isLoading.value = true;

    final result = await _profileRepository.updateProfile(
      name: trimmedName,
      email: currentEmail,
      currentImageUrl: user.value?.image,
      newImageFile: selectedImage.value,
    );

    isLoading.value = false;

    result.fold(
      (failure) {
        if (context.mounted) {
          CustomSnackbar.showError(context, failure.message);
        }
      },
      (updatedUser) {
        _applyUser(updatedUser);
        selectedImage.value = null;
        if (Get.isRegistered<AuthViewModel>()) {
          Get.find<AuthViewModel>().updateCurrentUser(updatedUser);
        }
        Get.back();
        final targetCtx = Get.context;
        if (targetCtx != null &&
            targetCtx.mounted &&
            Overlay.maybeOf(targetCtx) != null) {
          CustomSnackbar.showSuccess(
            targetCtx,
            'اطلاعات حساب کاربری با موفقیت به‌روزرسانی شد.',
          );
        }
      },
    );
  }

  @override
  void onClose() {
    nameController.dispose();
    super.onClose();
  }
}
