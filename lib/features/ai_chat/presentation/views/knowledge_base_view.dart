import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../viewmodels/knowledge_base_cubit.dart';

class KnowledgeBaseView extends StatelessWidget {
  const KnowledgeBaseView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<KnowledgeBaseCubit>()..search(query: ''),
      child: const _KnowledgeBaseBody(),
    );
  }
}

class _KnowledgeBaseBody extends StatefulWidget {
  const _KnowledgeBaseBody();

  @override
  State<_KnowledgeBaseBody> createState() => _KnowledgeBaseBodyState();
}

class _KnowledgeBaseBodyState extends State<_KnowledgeBaseBody> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قاعدة المعرفة (FAQ)')),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
            child: TextField(
              controller: _searchController,
              onChanged: (q) =>
                  context.read<KnowledgeBaseCubit>().onQueryChanged(q),
              decoration: InputDecoration(
                hintText: 'ابحث عن سؤال (مثال: حجز، دفع، طبيب)...',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.primary,
                  size: 22.sp,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          context.read<KnowledgeBaseCubit>().search(query: '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: BlocBuilder<KnowledgeBaseCubit, KnowledgeBaseState>(
              builder: (context, state) {
                if (state.status == KnowledgeBaseStatus.loading &&
                    state.items.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (state.status == KnowledgeBaseStatus.failure) {
                  return AppErrorRetryView(
                    message: state.errorMessage ?? 'تعذر تحميل قاعدة المعرفة',
                    onRetry: () => context
                        .read<KnowledgeBaseCubit>()
                        .search(query: _searchController.text),
                  );
                }

                if (state.items.isEmpty) {
                  return const AppEmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'لا توجد نتائج مطابقة',
                    subtitle: 'جرّب كلمات بحث أخرى مثل: حجز، طبيب، فندق',
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.all(14.r),
                  itemCount: state.items.length,
                  separatorBuilder: (_, _) => SizedBox(height: 10.h),
                  itemBuilder: (context, index) {
                    final item = state.items[index];
                    return Card(
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 4.h,
                        ),
                        childrenPadding: EdgeInsets.fromLTRB(
                          14.w,
                          0,
                          14.w,
                          14.h,
                        ),
                        iconColor: AppColors.primary,
                        title: Text(
                          item.questionAr.isNotEmpty
                              ? item.questionAr
                              : item.questionEn,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Padding(
                          padding: EdgeInsets.only(top: 4.h),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                item.category,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                            ),
                          ),
                        ),
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              item.answerAr.isNotEmpty
                                  ? item.answerAr
                                  : item.answerEn,
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: AppColors.textSecondary,
                                height: 1.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
