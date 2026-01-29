import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:jg_chat/services/auth_service.dart';

class ForgotPasswordController extends GetxController {
  final AuthService _authService = AuthService();
  final TextEditingController emailController = TextEditingController(
    text: 'visionwill3322@gmail.com',
  );
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  final RxBool _isLoading = false.obs;
  final RxString _error = ''.obs;
  final RxBool _emailSent = false.obs;

  bool get isLoading => _isLoading.value;
  String get error => _error.value;
  bool get emailSent => _emailSent.value;

  @override
  void onClose() {
    emailController.dispose();
    super.onClose();
  }

  Future<void> sendPasswordResetEmail() async {
    if (formKey.currentState?.validate() ?? false) {
      try {
        _isLoading.value = true;
        _error.value = '';
        await _authService.sendPasswordResetEmail(emailController.text.trim());

        _emailSent.value = true;
        Get.snackbar(
          'Success',
          'Password reset email sent to ${emailController.text.trim()}',
          backgroundColor: Colors.green.withValues(alpha: .1),
          colorText: Colors.green,
          duration: Duration(seconds: 4),
        );
      } catch (e) {
        _error.value = e.toString();
        print('e.toString() : ${e.toString()}');
        Get.snackbar(
          'Error',
          e.toString(),
          backgroundColor: Colors.redAccent.withValues(alpha: .1),
          colorText: Colors.redAccent,
          duration: Duration(seconds: 4),
        );
      } finally {
        _isLoading.value = false;
      }
    }
  }

  void getBackToLogin() {
    Get.back();
  }

  void resendEmail() {
    _emailSent.value = false;
    sendPasswordResetEmail();
  }

  String? validateEmail(String? value) {
    if (value?.isEmpty ?? true) {
      return 'Please enter your email';
    }
    if (!GetUtils.isEmail(value!)) {
      return 'Please enter a valid email';
    }
  }

  void _clearErorr() {
    _error.value = '';
  }
}
