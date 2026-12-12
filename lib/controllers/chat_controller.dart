import 'dart:async';
import 'dart:convert';

import 'package:customer/constant/constant.dart';
import 'package:customer/constant/send_notification.dart';
import 'package:customer/models/conversation_model.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/services/socket_service.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/utils/timestamp.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class ChatController extends GetxController {
  Rx<TextEditingController> messageController = TextEditingController().obs;

  Rx<ScrollController> scrollController = ScrollController().obs;

  RxList<ConversationModel> messages = <ConversationModel>[].obs;
  RxString threadId = "".obs;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  @override
  void onClose() {
    SocketService().off('chat.message');
    super.onClose();
  }

  RxBool isLoading = true.obs;
  RxString orderId = "".obs;
  RxString senderId = "".obs;
  RxString senderName = "".obs;
  RxString senderProfileUrl = "".obs;
  RxString receivedId = "".obs;
  RxString receivedName = "".obs;
  RxString receivedProfileUrl = "".obs;
  RxString token = "".obs;
  RxString chatType = "".obs;
  UserModel? receiverUser;

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      orderId.value = argumentData['orderId'] ?? '';
      threadId.value = argumentData['threadId'] ?? '';
      senderId.value = argumentData['senderId'] ?? '';
      senderName.value = argumentData['senderName'] ?? '';
      senderProfileUrl.value = argumentData['senderProfileUrl'] ?? "";
      receivedId.value = argumentData['receivedId'] ?? '';
      receivedName.value = argumentData['receivedName'] ?? '';
      receivedProfileUrl.value = argumentData['receivedProfileUrl'] ?? "";
      token.value = argumentData['token'] ?? '';
      chatType.value = argumentData['chatType'] ?? "";
    }

    if (threadId.value.isEmpty && orderId.value.isNotEmpty) {
      await _ensureThread();
    }

    await _loadMessages();
    await setSeen();
    _listenSocket();
    isLoading.value = false;
  }

  Future<void> _ensureThread() async {
    try {
      final withParty = (chatType.value == Constant.userRoleVendor ||
              chatType.value.toLowerCase() == 'restaurant')
          ? 'vendor'
          : 'driver';
      final res = await ApiService().post(ApiConfig.chatThreads, {
        'orderId': orderId.value,
        'with': withParty,
      });
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final resolvedId = data['id']?.toString() ?? '';
        if (resolvedId.isNotEmpty) {
          threadId.value = resolvedId;
        }
      }
    } catch (e) {
      debugPrint('Failed to resolve chat thread: $e');
    }
  }

  Future<void> _loadMessages() async {
    if (threadId.value.isEmpty) return;
    try {
      final res = await ApiService().get(ApiConfig.chatMessagesById(threadId.value));
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final rawList = decoded is List
            ? decoded
            : (decoded is Map ? (decoded['messages'] ?? decoded['data'] ?? []) as List : []);
        messages.assignAll(
          rawList
              .map((e) => ConversationModel.fromJson(Map<String, dynamic>.from(e)))
              .toList(),
        );
      }
    } catch (e) {
      debugPrint('Failed to load chat messages: $e');
    }
  }

  void _listenSocket() {
    SocketService().onChatMessage((data) {
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final msgThreadId = map['threadId']?.toString() ?? map['orderId']?.toString() ?? '';
        if (msgThreadId == threadId.value || msgThreadId == orderId.value) {
          final msg = ConversationModel.fromJson(map);
          if (!messages.any((m) => m.id == msg.id)) {
            messages.insert(0, msg);
          }
        }
      }
    });
  }

  Future<void> setSeen() async {
    if (threadId.value.isEmpty) return;
    try {
      await ApiService().post(ApiConfig.chatSeenById(threadId.value), {});
    } catch (_) {}
  }

  Future<void> sendMessage(String message, Url? url, String videoThumbnail, String messageType, ChatController controller) async {
    if (threadId.value.isEmpty && orderId.value.isNotEmpty) {
      await _ensureThread();
    }
    final activeThreadId = threadId.value;
    if (activeThreadId.isEmpty) {
      debugPrint('Cannot send message: no chat threadId');
      return;
    }
    ConversationModel conversationModel = ConversationModel(
        id: const Uuid().v4(),
        message: message,
        senderId: FireStoreUtils.getCurrentUid(),
        receiverId: receivedId.value,
        createdAt: Timestamp.now(),
        url: url,
        orderId: orderId.value,
        messageType: messageType,
        videoThumbnail: videoThumbnail,
        seen: false);

    if (url != null) {
      if (url.mime.contains('image')) {
        conversationModel.message = "sent a message".tr;
      } else if (url.mime.contains('video')) {
        conversationModel.message = "Sent a video".tr;
      } else if (url.mime.contains('audio')) {
        conversationModel.message = "Sent a audio".tr;
      }
    }

    messages.insert(0, conversationModel);

    try {
      await ApiService().post(ApiConfig.chatMessagesById(activeThreadId), {
        'id': conversationModel.id,
        'message': conversationModel.message,
        'messageType': messageType,
        if (url != null) 'url': url.url,
        if (url != null && url.mime.isNotEmpty) 'mime': url.mime,
        'videoThumbnail': videoThumbnail,
        'receiverId': receivedId.value,
        'orderId': orderId.value,
        'chatType': controller.chatType.value,
        'type': 'orderChat',
      });
    } catch (e) {
      debugPrint('Failed to send chat message: $e');
    }

    final targetToken = token.value.isNotEmpty ? token.value : (receiverUser?.fcmToken ?? '');
    if (targetToken.isNotEmpty) {
      await SendNotification.sendChatFcmMessage(
          title: receivedName.value,
          message: conversationModel.message.toString(),
          token: targetToken,
          payload: {'type': 'orderChat', 'chatType': controller.chatType.value, 'orderId': orderId.value, 'senderId': conversationModel.senderId});
    }
  }

  final ImagePicker imagePicker = ImagePicker();
}
