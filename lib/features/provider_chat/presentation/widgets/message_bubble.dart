import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/chat_message_model.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.message,
    this.onRetry,
    super.key,
  });

  final ChatMessageModel message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine;
    final isSending = message.deliveryStatus == MessageDeliveryStatus.sending;
    final isFailed = message.deliveryStatus == MessageDeliveryStatus.failed;

    final bubbleColor = isMine
        ? (isFailed
            ? AppColors.error.withValues(alpha: 0.9)
            : (isSending
                ? AppColors.outgoingBubbleSending
                : AppColors.outgoingBubble))
        : AppColors.incomingBubble;

    final textColor = isMine ? Colors.white : AppColors.textPrimary;
    final metaColor = isMine
        ? Colors.white.withValues(alpha: 0.85)
        : AppColors.textHint;

    return Align(
      alignment: isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 0.76.sw),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              margin: EdgeInsets.symmetric(vertical: 4.h),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadiusDirectional.only(
                  topStart: Radius.circular(16.r),
                  topEnd: Radius.circular(16.r),
                  bottomStart: Radius.circular(isMine ? 16.r : 4.r),
                  bottomEnd: Radius.circular(isMine ? 4.r : 16.r),
                ),
                border: isMine
                    ? null
                    : Border.all(color: AppColors.border, width: 0.9),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6.r,
                    offset: Offset(0, 2.h),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.hasImage) ...[
                    _MessageImagePreview(
                      imageUrl: message.imageUrl,
                      localPath: message.localImagePath,
                    ),
                    if (message.text.isNotEmpty) SizedBox(height: 8.h),
                  ],
                  if (message.text.isNotEmpty)
                    Text(
                      message.text,
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: textColor,
                        height: 1.45,
                      ),
                    ),
                  SizedBox(height: 5.h),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message.time,
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: metaColor,
                        ),
                      ),
                      if (isMine) ...[
                        SizedBox(width: 5.w),
                        _DeliveryStatusIcon(
                          status: message.deliveryStatus,
                          color: metaColor,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (isFailed && onRetry != null)
              Padding(
                padding: EdgeInsets.only(bottom: 4.h),
                child: InkWell(
                  onTap: onRetry,
                  borderRadius: BorderRadius.circular(8.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w,
                      vertical: 2.h,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.refresh_rounded,
                          size: 14.sp,
                          color: AppColors.error,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          'فشل الإرسال — اضغط لإعادة المحاولة',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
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
    );
  }
}

class _DeliveryStatusIcon extends StatelessWidget {
  const _DeliveryStatusIcon({
    required this.status,
    required this.color,
  });

  final MessageDeliveryStatus status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case MessageDeliveryStatus.sending:
        return SizedBox(
          width: 11.w,
          height: 11.w,
          child: CircularProgressIndicator(
            strokeWidth: 1.6,
            color: color,
          ),
        );
      case MessageDeliveryStatus.sent:
        return Icon(Icons.done_all_rounded, size: 14.sp, color: color);
      case MessageDeliveryStatus.failed:
        return Icon(Icons.error_outline_rounded, size: 14.sp, color: color);
    }
  }
}

class _MessageImagePreview extends StatelessWidget {
  const _MessageImagePreview({
    this.imageUrl,
    this.localPath,
  });

  final String? imageUrl;
  final String? localPath;

  void _openFullScreen(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.all(12.r),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Center(
                child: localPath != null
                    ? Image.file(File(localPath!))
                    : CachedNetworkImage(imageUrl: imageUrl!),
              ),
            ),
            Positioned(
              top: 8.h,
              right: 8.w,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openFullScreen(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12.r),
        child: SizedBox(
          width: 210.w,
          height: 165.h,
          child: localPath != null
              ? Image.file(File(localPath!), fit: BoxFit.cover)
              : CachedNetworkImage(
                  imageUrl: imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Container(
                    color: AppColors.surfaceVariant,
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  errorWidget: (_, _, _) => Container(
                    color: AppColors.surfaceVariant,
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 30.sp,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
