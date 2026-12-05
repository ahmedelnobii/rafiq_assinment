import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../viewmodels/inbox_cubit.dart';
import '../widgets/channel_filter_bar.dart';
import '../widgets/chat_thread_tile.dart';
import '../widgets/connection_status_banner.dart';
import '../widgets/open_chat_bottom_sheet.dart';

class InboxView extends StatelessWidget {
  const InboxView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<InboxCubit>()..loadChats(),
      child: const _InboxBody(),
    );
  }
}

class _InboxBody extends StatelessWidget {
  const _InboxBody();

  void _showNewChatSheet(BuildContext context) {
    final cubit = context.read<InboxCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => OpenChatBottomSheet(
        onOpenChat: (channel, providerId) {
          cubit.openChat(channel: channel, providerId: providerId);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InboxCubit, InboxState>(
      listenWhen: (prev, curr) =>
          prev.openedChat != curr.openedChat ||
          prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        if (state.openedChat != null) {
          final thread = state.openedChat!;
          context.read<InboxCubit>().clearOpenedChat();
          context.push(AppRoutes.chatRoom, extra: thread).then((_) {
            if (context.mounted) {
              context.read<InboxCubit>().markThreadReadLocally(thread.id);
              context.read<InboxCubit>().loadChats(silent: true);
            }
          });
        } else if (state.errorMessage != null &&
            state.status == InboxStatus.loaded) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
              ),
            );
          context.read<InboxCubit>().clearError();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('المحادثات الفورية'),
            actions: [
              Padding(
                padding: EdgeInsetsDirectional.only(end: 12.w),
                child: Center(
                  child: LiveStatusDot(status: state.connectionState.status),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed:
                state.isOpeningChat ? null : () => _showNewChatSheet(context),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: state.isOpeningChat
                ? SizedBox(
                    width: 18.w,
                    height: 18.w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(Icons.add_comment_rounded, size: 20.sp),
            label: Text(
              'محادثة جديدة',
              style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
            ),
          ),
          body: Column(
            children: [
              ConnectionStatusBanner(
                connectionState: state.connectionState,
                onRetry: () => context.read<InboxCubit>().reconnectRealtime(),
              ),
              if (state.channels.isNotEmpty)
                ChannelFilterBar(
                  channels: state.channels,
                  selectedChannel: state.selectedChannel,
                  unreadOnly: state.unreadOnly,
                  onSelectChannel: (key) =>
                      context.read<InboxCubit>().selectChannel(key),
                  onToggleUnread: () =>
                      context.read<InboxCubit>().toggleUnreadOnly(),
                ),
              const Divider(height: 1, color: AppColors.border),
              if (state.status == InboxStatus.loading &&
                  state.threads.isNotEmpty)
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primarySoft,
                ),
              Expanded(child: _buildContent(context, state)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, InboxState state) {
    if (state.status == InboxStatus.loading && state.threads.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.status == InboxStatus.failure && state.threads.isEmpty) {
      return AppErrorRetryView(
        message: state.errorMessage ?? 'تعذر تحميل المحادثات',
        onRetry: () => context.read<InboxCubit>().loadChats(),
      );
    }

    if (state.threads.isEmpty) {
      return AppEmptyStateView(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'لا توجد محادثات حالياً',
        subtitle: 'ابدأ محادثة فورية مع الدعم الفني أو أي مزود خدمة في رفيق',
        actionLabel: 'تواصل مع الدعم',
        onAction: () => context.read<InboxCubit>().openChat(channel: 'support'),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => context.read<InboxCubit>().loadChats(silent: true),
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 88.h),
        itemCount: state.threads.length,
        separatorBuilder: (_, _) => SizedBox(height: 10.h),
        itemBuilder: (context, index) {
          final thread = state.threads[index];
          return ChatThreadTile(
            thread: thread,
            onTap: () {
              context.push(AppRoutes.chatRoom, extra: thread).then((_) {
                if (context.mounted) {
                  context.read<InboxCubit>().markThreadReadLocally(thread.id);
                  context.read<InboxCubit>().loadChats(silent: true);
                }
              });
            },
          );
        },
      ),
    );
  }
}
