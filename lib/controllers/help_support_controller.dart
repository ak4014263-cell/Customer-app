import 'dart:async';
import 'dart:convert';
import 'package:customer/constant/constant.dart';
import 'package:customer/models/conversation_model.dart';
import 'package:customer/models/user_model.dart';
import 'package:customer/services/api_config.dart';
import 'package:customer/services/api_service.dart';
import 'package:customer/services/socket_service.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:customer/utils/preferences.dart';
import 'package:customer/utils/timestamp.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

class HelpSupportController extends GetxController {
  Rx<TextEditingController> messageController = TextEditingController().obs;
  Rx<UserModel> userModel = UserModel().obs;
  Rx<ScrollController> scrollController = ScrollController().obs;
  RxList<ConversationModel> messages = <ConversationModel>[].obs;
  RxString threadId = "".obs;

  @override
  void onInit() {
    setSeen();
    setPref();
    super.onInit();
  }

  @override
  void onClose() {
    SocketService().off('chat.message');
    FireStoreUtils.stopSeenListener();
    super.onClose();
  }

  Future<void> setPref() async {
    await Preferences.setBoolean(Preferences.isClickOnNotification, false);
  }

  Future<void> _ensureThread() async {
    if (threadId.value.isNotEmpty) return;
    try {
      final res = await ApiService().post(ApiConfig.chatThreads, {
        'with': 'admin',
      });
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final resolvedId = data['id']?.toString() ??
            (data['thread'] is Map ? data['thread']['id']?.toString() : null) ??
            '';
        if (resolvedId.isNotEmpty) {
          threadId.value = resolvedId;
        }
      }
    } catch (e) {
      debugPrint('Failed to resolve support chat thread: $e');
    }
  }

  Future<void> setSeen() async {
    final uid = FireStoreUtils.getCurrentUid();
    await FireStoreUtils.getUserProfile(uid).then((value) {
      if (value?.id != null) {
        userModel.value = value!;
      }
    });
    await _ensureThread();
    await _loadMessages();
    if (threadId.value.isNotEmpty) {
      try {
        await ApiService().post(ApiConfig.chatSeenById(threadId.value), {});
      } catch (_) {}
    }
    _listenSocket();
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
      debugPrint('Failed to load support messages: $e');
    }
  }

  void _listenSocket() {
    SocketService().onChatMessage((data) {
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final msgThreadId = map['threadId']?.toString() ?? '';
        if (msgThreadId == threadId.value) {
          final msg = ConversationModel.fromJson(map);
          if (!messages.any((m) => m.id == msg.id)) {
            messages.insert(0, msg);
          }
        }
      }
    });
  }

  Future<void> sendMessage({required String message, Url? url, required String videoThumbnail, required String messageType}) async {
    final uid = userModel.value.id ?? FireStoreUtils.getCurrentUid();
    ConversationModel conversationModel = ConversationModel(
        id: const Uuid().v4(),
        message: message,
        senderId: uid,
        receiverId: Constant.adminType,
        createdAt: Timestamp.now(),
        url: url,
        orderId: null,
        messageType: messageType,
        videoThumbnail: videoThumbnail,
        seen: false);

    if (url != null) {
      if (url.mime.contains('image')) {
        conversationModel.message = "sent an image";
      } else if (url.mime.contains('video')) {
        conversationModel.message = "sent an Video";
      } else if (url.mime.contains('audio')) {
        conversationModel.message = "Sent a voice message";
      }
    }

    messages.insert(0, conversationModel);

    if (threadId.value.isEmpty) {
      await _ensureThread();
    }
    if (threadId.value.isEmpty) {
      debugPrint('Failed to send support message: missing threadId');
      return;
    }

    try {
      await ApiService().post(ApiConfig.chatMessagesById(threadId.value), {
        'id': conversationModel.id,
        'message': conversationModel.message,
        'messageType': messageType,
        if (url != null) 'url': url.url,
        if (url != null && url.mime.isNotEmpty) 'mime': url.mime,
        'videoThumbnail': videoThumbnail,
        'receiverId': Constant.adminType,
        'chatType': Constant.userRoleCustomer,
        'type': 'adminchat',
      });
    } catch (e) {
      debugPrint('Failed to send support message: $e');
    }

    Timer(const Duration(milliseconds: 500), () {
      if (scrollController.value.hasClients) {
        scrollController.value.jumpTo(scrollController.value.position.minScrollExtent);
      }
    });
  }
}
