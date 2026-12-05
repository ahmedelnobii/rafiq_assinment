import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/realtime/realtime_connection_status.dart';

class ConnectionStatusBanner extends StatelessWidget {
  const ConnectionStatusBanner({
    required this.connectionState,
    required this.onRetry,
    this.isSyncing = false,
    super.key,
  });

  final RealtimeConnectionState connectionState;
  final VoidCallback onRetry;
  final bool isSyncing;

  @override
  Widget build(BuildContext context) {
    if (isSyncing) {
      return _BannerContainer(
        backgroundColor: AppColors.primarySoft,
        textColor: AppColors.primaryDeep,
        icon: SizedBox(
          width: 14.w,
          height: 14.w,
          child: const CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primaryDark,
          ),
        ),
        message: 'تمت استعادة الاتصال — جاري مزامنة الرسائل...',
      );
    }

    switch (connectionState.status) {
      case RealtimeStatus.connected:
        return const SizedBox.shrink();
      case RealtimeStatus.connecting:
        return _BannerContainer(
          backgroundColor: AppColors.warningSoft,
          textColor: AppColors.warning,
          icon: SizedBox(
            width: 14.w,
            height: 14.w,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.warning,
            ),
          ),
          message: 'جاري الاتصال بالمحادثة الفورية...',
        );
      case RealtimeStatus.reconnecting:
        return _BannerContainer(
          backgroundColor: AppColors.warningSoft,
          textColor: AppColors.warning,
          icon: SizedBox(
            width: 14.w,
            height: 14.w,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.warning,
            ),
          ),
          message: 'انقطع الاتصال — جاري إعادة الاتصال...',
          actionLabel: 'الآن',
          onAction: onRetry,
        );
      case RealtimeStatus.offline:
        return _BannerContainer(
          backgroundColor: AppColors.errorSoft,
          textColor: AppColors.error,
          icon: Icon(
            Icons.signal_wifi_connected_no_internet_4_rounded,
            size: 16.sp,
            color: AppColors.error,
          ),
          message: 'لا يوجد اتصال بالإنترنت — بانتظار عودة الشبكة',
          actionLabel: 'تحديث',
          onAction: onRetry,
        );
      case RealtimeStatus.error:
      case RealtimeStatus.disconnected:
        return _BannerContainer(
          backgroundColor: AppColors.errorSoft,
          textColor: AppColors.error,
          icon: Icon(
            Icons.wifi_off_rounded,
            size: 16.sp,
            color: AppColors.error,
          ),
          message: connectionState.errorMessage ?? 'غير متصل بالمحادثة الفورية',
          actionLabel: 'إعادة الاتصال',
          onAction: onRetry,
        );
    }
  }
}

class LiveStatusDot extends StatelessWidget {
  const LiveStatusDot({required this.status, super.key});

  final RealtimeStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color color, String label) = switch (status) {
      RealtimeStatus.connected => (AppColors.primary, 'متصل'),
      RealtimeStatus.connecting => (AppColors.warning, 'يتصل...'),
      RealtimeStatus.reconnecting => (AppColors.warning, 'إعادة اتصال...'),
      RealtimeStatus.offline => (AppColors.error, 'لا يوجد إنترنت'),
      RealtimeStatus.error => (AppColors.error, 'خطأ اتصال'),
      RealtimeStatus.disconnected => (AppColors.textHint, 'غير متصل'),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7.w,
            height: 7.w,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: 5.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerContainer extends StatelessWidget {
  const _BannerContainer({
    required this.backgroundColor,
    required this.textColor,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final Color backgroundColor;
  final Color textColor;
  final Widget icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      color: backgroundColor,
      child: Row(
        children: [
          icon,
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: textColor,
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
