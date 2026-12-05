import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../data/models/ai_models.dart';
import '../viewmodels/ai_chat_cubit.dart';

class AiChatView extends StatelessWidget {
  const AiChatView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AiChatCubit>()..loadHistory(),
      child: const _AiChatBody(),
    );
  }
}

class _AiChatBody extends StatefulWidget {
  const _AiChatBody();

  @override
  State<_AiChatBody> createState() => _AiChatBodyState();
}

class _AiChatBodyState extends State<_AiChatBody> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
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

  void _send(BuildContext context, [String? preset]) {
    final text = preset ?? _controller.text;
    if (text.trim().isEmpty) return;
    if (preset == null) _controller.clear();
    context.read<AiChatCubit>().sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AiChatCubit, AiChatState>(
      listenWhen: (prev, curr) =>
          prev.messages.length != curr.messages.length ||
          prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
              ),
            );
          context.read<AiChatCubit>().clearError();
        }
        _scrollToBottom();
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.chatCanvas,
          appBar: AppBar(
            title: const Text('مساعد رفيق الذكي'),
            actions: [
              IconButton(
                tooltip: 'قاعدة المعرفة والأسئلة الشائعة',
                icon: Icon(Icons.menu_book_rounded, size: 22.sp),
                onPressed: () => context.push(AppRoutes.knowledgeBase),
              ),
              IconButton(
                tooltip: 'مسح المحادثة',
                icon: Icon(Icons.delete_sweep_outlined, size: 22.sp),
                onPressed: state.messages.isEmpty ||
                        state.status == AiChatStatus.clearing
                    ? null
                    : () => context.read<AiChatCubit>().clearConversation(),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: state.status == AiChatStatus.loadingHistory
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : state.messages.isEmpty
                        ? _WelcomeAiEmpty(
                            suggestedActions: state.suggestedActions,
                            onTapAction: (q) => _send(context, q),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 14.h,
                            ),
                            itemCount: state.messages.length +
                                (state.status == AiChatStatus.sending ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index == state.messages.length) {
                                return const _TypingBubble();
                              }
                              return _AiMessageBubble(
                                message: state.messages[index],
                              );
                            },
                          ),
              ),
              if (state.messages.isNotEmpty &&
                  state.suggestedActions.isNotEmpty)
                Container(
                  height: 44.h,
                  color: AppColors.surface,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    itemCount: state.suggestedActions.length,
                    separatorBuilder: (_, _) => SizedBox(width: 8.w),
                    itemBuilder: (context, index) {
                      final action = state.suggestedActions[index];
                      return ActionChip(
                        label: Text(
                          action,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.primaryDeep,
                          ),
                        ),
                        backgroundColor: AppColors.primarySoft,
                        side: BorderSide.none,
                        onPressed: state.status == AiChatStatus.sending
                            ? null
                            : () => _send(context, action),
                      );
                    },
                  ),
                ),
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(context),
                            decoration: InputDecoration(
                              hintText: 'اسأل رفيق عن أي خدمة...',
                              filled: true,
                              fillColor: AppColors.surfaceVariant,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 10.h,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22.r),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22.r),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(
                          width: 44.w,
                          height: 44.w,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: state.status == AiChatStatus.sending
                                ? null
                                : () => _send(context),
                            icon: Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 20.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WelcomeAiEmpty extends StatelessWidget {
  const _WelcomeAiEmpty({
    required this.suggestedActions,
    required this.onTapAction,
  });

  final List<String> suggestedActions;
  final ValueChanged<String> onTapAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(20.r),
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 40.sp,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'مرحباً! أنا رفيق الذكي',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              'اسألني عن الأطباء، الفنادق، الطيران، السيارات، الصيدليات، أو حجوزاتك',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            SizedBox(height: 20.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              alignment: WrapAlignment.center,
              children: suggestedActions
                  .map(
                    (q) => ActionChip(
                      label: Text(q),
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.primary),
                      labelStyle: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                      onPressed: () => onTapAction(q),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiMessageBubble extends StatelessWidget {
  const _AiMessageBubble({required this.message});

  final AiMessageModel message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 0.8.sw),
        child: Container(
          margin: EdgeInsets.symmetric(vertical: 5.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: isUser ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadiusDirectional.only(
              topStart: Radius.circular(16.r),
              topEnd: Radius.circular(16.r),
              bottomStart: Radius.circular(isUser ? 16.r : 4.r),
              bottomEnd: Radius.circular(isUser ? 4.r : 16.r),
            ),
            border: isUser ? null : Border.all(color: AppColors.border),
          ),
          child: Text(
            message.content,
            style: TextStyle(
              fontSize: 14.sp,
              color: isUser ? Colors.white : AppColors.textPrimary,
              height: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 5.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14.w,
              height: 14.w,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              'رفيق يكتب...',
              style: TextStyle(
                fontSize: 12.sp,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
