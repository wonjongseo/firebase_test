import 'package:get/get.dart';
import 'package:jg_chat/controllers/freind_requests_controller.dart';
import 'package:jg_chat/controllers/friends_controller.dart';
import 'package:jg_chat/controllers/main_controller.dart';
import 'package:jg_chat/controllers/profile_controller.dart';
import 'package:jg_chat/controllers/users_list_controller.dart';
import 'package:jg_chat/routes/app_routes.dart';
import 'package:jg_chat/views/auth/forgot_password_view.dart';
import 'package:jg_chat/views/auth/login_view.dart';
import 'package:jg_chat/views/auth/register_view.dart';
import 'package:jg_chat/views/find_people_view.dart';
import 'package:jg_chat/views/friend_requests_view.dart';
import 'package:jg_chat/views/friends_view.dart';
import 'package:jg_chat/views/main_view.dart';
import 'package:jg_chat/views/profile_view.dart';
import 'package:jg_chat/views/splash_view.dart';

class AppPages {
  static const initail = AppRoutes.splash;

  static final routes = [
    GetPage(name: AppRoutes.splash, page: () => SplashView()),
    GetPage(name: AppRoutes.login, page: () => LoginView()),
    GetPage(name: AppRoutes.register, page: () => RegisterView()),
    GetPage(name: AppRoutes.forgotPassword, page: () => ForgotPasswordView()),
    // GetPage(name: AppRoutes.changePassword, page: () => ChangePasswordView()),
    // GetPage(
    //   name: AppRoutes.home,
    //   page: () => HomeView(),
    //   binding: BindingsBuilder(() {
    //     Get.put(HomeController());
    //   }),
    // ),
    GetPage(
      name: AppRoutes.main,
      page: () => MainView(),
      binding: BindingsBuilder.put(() => MainController()),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => ProfileView(),
      binding: BindingsBuilder(() {
        Get.put(ProfileController());
      }),
    ),
    // GetPage(
    //   name: AppRoutes.chat,
    //   page: () => ChatView(),
    //   binding: BindingsBuilder(() {
    //     Get.put(ChatController());
    //   }),
    // ),
    GetPage(
      name: AppRoutes.usersList,
      page: () => FindPeopleView(),
      binding: BindingsBuilder(() {
        Get.put(UsersListController());
      }),
    ),
    GetPage(
      name: AppRoutes.friends,
      page: () => FriendsView(),
      binding: BindingsBuilder(() {
        Get.put(FriendsController());
      }),
    ),
    GetPage(
      name: AppRoutes.friendRequests,
      page: () => FriendRequestsView(),
      binding: BindingsBuilder(() {
        Get.put(FreindRequestsController());
      }),
    ),
    // GetPage(
    //   name: AppRoutes.notifications,
    //   page: () => NotificationsView(),

    //   binding: BindingsBuilder(() {
    //     Get.put(NotificationsController());
    //   }),
    // ),
    // GetPage(name: AppRoutes.profile, page: () => ProfileView()),
  ];
}
