import 'package:get/get.dart';

class MainViewModel extends GetxController {
  var selectedIndex = 0.obs;
  final isCreateMenuOpen = false.obs;

  void changePage(int index) {
    isCreateMenuOpen.value = false;
    selectedIndex.value = index;
  }

  void toggleCreateMenu() {
    isCreateMenuOpen.toggle();
  }

  void closeCreateMenu() {
    if (isCreateMenuOpen.value) {
      isCreateMenuOpen.value = false;
    }
  }
}