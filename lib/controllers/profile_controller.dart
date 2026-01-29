import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:jg_chat/controllers/auth_controller.dart';
import 'package:jg_chat/models/user_model.dart';
import 'package:jg_chat/services/firestore_service.dart';

class ProfileController extends GetxController {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthController _authController = Get.find<AuthController>();
  final TextEditingController displayNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();

  final RxBool _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  final RxBool _isEditing = false.obs;
  bool get isEditing => _isEditing.value;

  final RxString _error = ''.obs;
  String get error => _error.value;

  final Rx<UserModel?> _currentUser = Rx<UserModel?>(null);
  UserModel? get currentUser => _currentUser.value;

  @override
  void onInit() {
    super.onInit();
    _loadUserData();
  }

  void _loadUserData() async {
    final currentUserid = _authController.user?.uid;
    if (currentUserid != null) {
      _currentUser.bindStream(_firestoreService.getUserStream(currentUserid));

      ever(_currentUser, (UserModel? user) {
        if (user != null) {
          displayNameController.text = user.displayName;
          emailController.text = user.email;
        }
      });
    }
  }

  void toggleEditing() {
    _isEditing.value = !_isEditing.value;

    if (!_isEditing.value) {
      final user = _currentUser.value;

      if (user != null) {
        displayNameController.text = user.displayName;
        emailController.text = user.email;
      }
    }
  }

  Future<void> updateProfile() async {
    try {
      _isLoading.value = true;
      _error.value = '';

      final user = _currentUser.value;
      if (user == null) return;

      final updatedUser = user.copyWith(
        displayName: displayNameController.text,
      );

      await _firestoreService.updateUser(updatedUser);
      _isEditing.value = false;
      Get.snackbar('Success', "Changeds");
    } catch (e) {
      _error.value = e.toString();
      print('e.toString() : ${e.toString()}');
      Get.snackbar('Error', e.toString());
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> signOut() async {
    try {
      await _authController.signOut();
    } catch (e) {
      Get.snackbar('Error', 'Faied to Sign out');
    }
  }

  Future<void> deleteAccount() async {
    try {
      final result = await Get.dialog(
        AlertDialog.adaptive(
          title: Text('Are you sure want to delete your account ?'),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: true),
              child: Text('OK'),
            ),
            TextButton(
              onPressed: () => Get.back(result: false),
              child: Text('Cancel'),
            ),
          ],
        ),
      );

      if (result == true) {
        _isLoading.value = true;
        await _authController.deleteAccount();
      }
    } catch (e) {
      Get.snackbar('Error', 'Faied to deleteAccount');
    } finally {
      _isLoading.value = false;
    }
  }

  String getJoinedData() {
    final user = _currentUser.value;
    if (user == null) return '';
    final date = user.createAt;

    return 'Joined ${date.month} ${date.year}';
  }

  void clearError() {
    _error.value = '';
  }
}
