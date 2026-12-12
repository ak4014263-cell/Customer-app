import 'dart:convert';
import 'package:customer/app/chat_screens/chat_screen.dart';
import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/models/inbox_model.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/themes/app_them_data.dart';
import 'package:customer/themes/responsive.dart';
import 'package:customer/utils/dark_theme_provider.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/utils/network_image_widget.dart';
import 'package:flutter/material.dart';
import 'package:customer/widget/translated_text.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

class RestaurantInboxScreen extends StatelessWidget {
  const RestaurantInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
        centerTitle: false,
        titleSpacing: 0,
        title: TranslatedText(
          "Restaurant Inbox",
          textAlign: TextAlign.start,
          style: TextStyle(
            fontFamily: AppThemeData.medium,
            fontSize: 16,
            color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
          ),
        ),
      ),
      body: FutureBuilder<List<InboxModel>>(
        future: _fetchThreads(),
        builder: (context, threadSnapshot) {
          if (threadSnapshot.connectionState == ConnectionState.waiting) {
            return Constant.loader();
          }
          final threads = threadSnapshot.data ?? [];
          if (threads.isEmpty) {
            return Constant.showEmptyView(message: "No Conversion found");
          }
          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            shrinkWrap: true,
            itemCount: threads.length,
            itemBuilder: (context, index) {
              final InboxModel inboxModel = threads[index];
              final otherId = inboxModel.receiverId == FireStoreUtils.getCurrentUid()
                  ? (inboxModel.senderId ?? '')
                  : (inboxModel.receiverId ?? '');
              return FutureBuilder<UserModel?>(
                  future: FireStoreUtils.getUserProfile(otherId),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.hasError || snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox();
                    } else {
                      UserModel? restaurant = snapshot.data;
                      return InkWell(
                        onTap: () async {
                          ShowToastDialog.showLoader("Please wait");
                          UserModel? customer = await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid());

                          ShowToastDialog.closeLoader();

                          Get.to(const ChatScreen(), arguments: {
                            "senderName": customer!.fullName(),
                            "senderId": customer.id,
                            "senderProfileUrl": customer.profilePictureURL,
                            "receivedName": restaurant!.fullName(),
                            "receivedId": restaurant.id,
                            "receivedProfileUrl": restaurant.profilePictureURL,
                            "orderId": inboxModel.orderId,
                            "token": restaurant.fcmToken,
                            "chatType": Constant.userRoleVendor,
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                          child: Container(
                            decoration: ShapeDecoration(
                              color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                                    child: NetworkImageWidget(
                                      imageUrl: restaurant?.profilePictureURL ?? '',
                                      fit: BoxFit.cover,
                                      height: Responsive.height(6, context),
                                      width: Responsive.width(12, context),
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 10,
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: TranslatedText(
                                                "${restaurant?.fullName()}",
                                                textAlign: TextAlign.start,
                                                style: TextStyle(
                                                  fontFamily: AppThemeData.semiBold,
                                                  fontSize: 16,
                                                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                                ),
                                              ),
                                            ),
                                            if (inboxModel.createdAt != null)
                                              TranslatedText(
                                                Constant.timestampToDate(inboxModel.createdAt!),
                                                textAlign: TextAlign.start,
                                                style: TextStyle(
                                                  fontFamily: AppThemeData.regular,
                                                  fontSize: 16,
                                                  color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey500,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(
                                          height: 5,
                                        ),
                                        TranslatedText(
                                          "${"Order"} ${Constant.orderId(orderId: inboxModel.orderId.toString())}",
                                          textAlign: TextAlign.start,
                                          style: TextStyle(
                                            fontFamily: AppThemeData.medium,
                                            fontSize: 14,
                                            color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                          ),
                                        )
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                  });
            },
          );
        },
      ),
    );
  }

  Future<List<InboxModel>> _fetchThreads() async {
    try {
      final res = await ApiService().get(
        ApiConfig.chatThreads,
        queryParams: {
          'chatType': 'customer_vendor',
          'type': 'orderChat',
        },
      );
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final list = decoded is List
            ? decoded
            : (decoded is Map ? (decoded['threads'] ?? decoded['data'] ?? []) as List : []);
        return list.map((e) => InboxModel.fromJson(Map<String, dynamic>.from(e))).toList();
      }
    } catch (_) {}
    return [];
  }
}
