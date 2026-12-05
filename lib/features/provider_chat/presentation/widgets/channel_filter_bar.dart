import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/chat_channel_model.dart';

class ChannelFilterBar extends StatelessWidget {
  const ChannelFilterBar({
    required this.channels,
    required this.selectedChannel,
    required this.unreadOnly,
    required this.onSelectChannel,
    required this.onToggleUnread,
    super.key,
  });

  final List<ChatChannelModel> channels;
  final String? selectedChannel;
  final bool unreadOnly;
  final ValueChanged<String?> onSelectChannel;
  final VoidCallback onToggleUnread;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: SizedBox(
        height: 38.h,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          children: [
            _FilterChipItem(
              label: 'الكل',
              selected: selectedChannel == null && !unreadOnly,
              onTap: () => onSelectChannel(null),
            ),
            SizedBox(width: 8.w),
            _FilterChipItem(
              label: 'غير مقروء',
              selected: unreadOnly && selectedChannel == null,
              icon: Icons.mark_chat_unread_outlined,
              onTap: onToggleUnread,
            ),
            SizedBox(width: 8.w),
            ...channels.map(
              (ch) => Padding(
                padding: EdgeInsetsDirectional.only(end: 8.w),
                child: _FilterChipItem(
                  label: ch.label,
                  badgeCount: ch.unreadCount,
                  selected: !unreadOnly && selectedChannel == ch.key,
                  onTap: () => onSelectChannel(ch.key),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15.sp,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
              SizedBox(width: 5.w),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            if (badgeCount > 0) ...[
              SizedBox(width: 6.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : AppColors.primary,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  badgeCount.toString(),
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.primary : Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
