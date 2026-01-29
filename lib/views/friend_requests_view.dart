import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get/state_manager.dart';
import 'package:jg_chat/controllers/freind_requests_controller.dart';
import 'package:jg_chat/theme/app_theme.dart';

class FriendRequestsView extends GetView<FreindRequestsController> {
  const FriendRequestsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('친구 요청'),
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back),
        ),
      ),
      body: Column(
        children: [
          Container(
            margin: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Obx(
              () => Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => controller.changeTap(0),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color:
                              controller.selectedTabIndex == 0
                                  ? AppTheme.primaryColor
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox,
                              color:
                                  controller.selectedTabIndex == 0
                                      ? Colors.white
                                      : AppTheme.textSecondaryColor,
                            ),
                            SizedBox(width: 8),
                            Text(
                              '받은 요청 (${controller.receivedRequest.length})',
                              style: TextStyle(
                                color:
                                    controller.selectedTabIndex == 0
                                        ? Colors.white
                                        : AppTheme.textPrimaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => controller.changeTap(1),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color:
                              controller.selectedTabIndex == 1
                                  ? AppTheme.primaryColor
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox,
                              color:
                                  controller.selectedTabIndex == 1
                                      ? Colors.white
                                      : AppTheme.textSecondaryColor,
                            ),
                            SizedBox(width: 8),
                            Text(
                              '보낸 요청 (${controller.sendRequests.length})',
                              style: TextStyle(
                                color:
                                    controller.selectedTabIndex == 1
                                        ? Colors.white
                                        : AppTheme.textPrimaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
