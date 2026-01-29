import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:jg_chat/controllers/friends_controller.dart';
import 'package:jg_chat/controllers/profile_controller.dart';
import 'package:jg_chat/controllers/users_list_controller.dart';

class MainController extends GetxController {
  final _currentIndex = 0.obs;
  final PageController pageController = PageController();

  int get currentIndex => _currentIndex.value;

  @override
  void onInit() {
    super.onInit();
    // Get.lazyPut(() => HomeController());
    Get.lazyPut(() => FriendsController());
    Get.lazyPut(() => UsersListController());
    Get.lazyPut(() => ProfileController());
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  void changeTapIndex(int index) {
    _currentIndex.value = index;
    pageController.animateToPage(
      index,
      duration: Duration(milliseconds: 300),
      curve: Curves.ease,
    );
  }

  void onPageChanged(int index) {
    _currentIndex.value = index;
  }

  int getUnreadCount() {
    try {
      // final homeConroller = Get.find<HomeController>();
      // return homeController.getTotalUnreadCount();
      return 5;
    } catch (e) {
      return 0;
    }
  }

  int getNotificationCount() {
    try {
      // final homeConroller = Get.find<HomeController>();
      // return homeController.getTotalUnreadCount();
      return 7;
    } catch (e) {
      return 0;
    }
  }
}
