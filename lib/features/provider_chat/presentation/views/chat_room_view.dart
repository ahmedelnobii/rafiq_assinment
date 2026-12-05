import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/chat_channels.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../data/models/chat_thread_model.dart';
import '../viewmodels/chat_room_cubit.dart';
import '../widgets/connection_status_banner.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_composer.dart';
import '../widgets/typing_indicator.dart';

class ChatRoomView extends StatelessWidget {
  const ChatRoomView({
    required this.thread,
    super.key,
  });

  final ChatThreadModel thread;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ChatRoomCubit>()..init(thread),
      child: _ChatRoomBody(thread: thread),
    );
  }
}

class _ChatRoomBody extends StatefulWidget {
  const _ChatRoomBody({required this.thread});

  final ChatThreadModel thread;

  @override
  State<_ChatRoomBody> createState() => _ChatRoomBodyState();
}

class _ChatRoomBodyState extends State<_ChatRoomBody> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  void _handleSend(BuildContext context) {
    final text = _messageController.text;
    final cubit = context.read<ChatRoomCubit>();
    if (text.trim().isEmpty && cubit.state.selectedImage == null) return;
    _messageController.clear();
    cubit.sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    final channelType = ChatChannelType.fromKey(widget.thread.channel);

    return BlocConsumer<ChatRoomCubit, ChatRoomState>(
      listenWhen: (prev, curr) =>
          prev.messages.length != curr.messages.length ||
          prev.transientError != curr.transientError,
      listener: (context, state) {
        if (state.transientError != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.transientError!),
                backgroundColor: AppColors.error,
              ),
            );
          context.read<ChatRoomCubit>().clearTransientError();
        }
        _scrollToBottom();
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.chatCanvas,
          appBar: AppBar(
            centerTitle: false,
            titleSpacing: 0,
            title: Row(
              children: [
                CircleAvatar(
                  radius: 19.r,
                  backgroundColor: AppColors.primarySoft,
                  child: Icon(
                    channelType.icon,
                    color: AppColors.primaryDark,
                    size: 19.sp,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.thread.name.isNotEmpty
                            ? widget.thread.name
                            : channelType.labelAr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Row(
                        children: [
                          Text(
                            widget.thread.tag.isNotEmpty
                                ? widget.thread.tag
                                : channelType.labelAr,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          LiveStatusDot(status: state.connectionState.status),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'تحديث الرسائل',
                icon: Icon(Icons.refresh_rounded, size: 22.sp),
                onPressed: () =>
                    context.read<ChatRoomCubit>().loadMessages(silent: true),
              ),
            ],
          ),
          body: Column(
            children: [
              ConnectionStatusBanner(
                connectionState: state.connectionState,
                isSyncing: state.isSyncingAfterReconnect,
                onRetry: () =>
                    context.read<ChatRoomCubit>().reconnectRealtime(),
              ),
              Expanded(child: _buildMessagesList(context, state)),
              if (state.isOtherUserTyping)
                TypingIndicatorBar(senderName: state.typingUserName),
              MessageComposer(
                controller: _messageController,
                selectedImage: state.selectedImage,
                onChanged: (text) =>
                    context.read<ChatRoomCubit>().onTextChanged(text),
                onClearImage: () =>
                    context.read<ChatRoomCubit>().clearSelectedImage(),
                onPickImage: (source) =>
                    context.read<ChatRoomCubit>().pickImage(source),
                onSend: () => _handleSend(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessagesList(BuildContext context, ChatRoomState state) {
    if (state.status == ChatRoomStatus.loading && state.messages.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.status == ChatRoomStatus.failure && state.messages.isEmpty) {
      return AppErrorRetryView(
        message: state.errorMessage ?? 'تعذر تحميل الرسائل',
        onRetry: () => context.read<ChatRoomCubit>().loadMessages(),
      );
    }

    if (state.messages.isEmpty) {
      return const AppEmptyStateView(
        icon: Icons.waving_hand_rounded,
        title: 'ابدأ المحادثة الآن',
        subtitle: 'اكتب رسالتك الأولى أو أرفق صورة للتواصل المباشر',
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () =>
          context.read<ChatRoomCubit>().loadMessages(silent: true),
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        itemCount: state.messages.length,
        itemBuilder: (context, index) {
          final msg = state.messages[index];
          return MessageBubble(
            message: msg,
            onRetry: () =>
                context.read<ChatRoomCubit>().retryFailedMessage(msg),
          );
        },
      ),
    );
  }
}
