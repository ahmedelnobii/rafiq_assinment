import 'package:go_router/go_router.dart';

import '../../features/ai_chat/presentation/views/ai_chat_view.dart';
import '../../features/ai_chat/presentation/views/knowledge_base_view.dart';
import '../../features/auth/presentation/viewmodels/auth_session_cubit.dart';
import '../../features/auth/presentation/views/forgot_password_view.dart';
import '../../features/auth/presentation/views/login_view.dart';
import '../../features/auth/presentation/views/otp_verification_view.dart';
import '../../features/auth/presentation/views/register_view.dart';
import '../../features/auth/presentation/views/reset_password_view.dart';
import '../../features/auth/presentation/views/splash_view.dart';
import '../../features/home/presentation/views/home_shell_view.dart';
import '../../features/home/presentation/views/profile_view.dart';
import '../../features/provider_chat/data/models/chat_thread_model.dart';
import '../../features/provider_chat/presentation/views/chat_room_view.dart';
import '../../features/provider_chat/presentation/views/inbox_view.dart';
import 'app_routes.dart';
import 'go_router_refresh_stream.dart';

class AppRouter {
  AppRouter(this._authSessionCubit)
      : _refreshListenable = GoRouterRefreshStream(_authSessionCubit.stream) {
    router = GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: _refreshListenable,
      redirect: (context, state) {
        final sessionStatus = _authSessionCubit.state.status;
        final location = state.matchedLocation;

        const authRoutes = {
          AppRoutes.login,
          AppRoutes.register,
          AppRoutes.otp,
          AppRoutes.forgotPassword,
          AppRoutes.resetPassword,
        };

        if (sessionStatus == AuthSessionStatus.unknown) {
          return location == AppRoutes.splash ? null : AppRoutes.splash;
        }

        if (sessionStatus == AuthSessionStatus.unauthenticated) {
          return authRoutes.contains(location) ? null : AppRoutes.login;
        }

        // Authenticated
        if (location == AppRoutes.splash || authRoutes.contains(location)) {
          return AppRoutes.inbox;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (_, _) => const SplashView(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const LoginView(),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (_, _) => const RegisterView(),
        ),
        GoRoute(
          path: AppRoutes.otp,
          builder: (_, state) {
            final args = state.extra! as OtpVerificationArgs;
            return OtpVerificationView(args: args);
          },
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, _) => const ForgotPasswordView(),
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (_, state) {
            final args = state.extra! as ResetPasswordArgs;
            return ResetPasswordView(args: args);
          },
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, _, navigationShell) =>
              HomeShellView(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.inbox,
                  builder: (_, _) => const InboxView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.aiChat,
                  builder: (_, _) => const AiChatView(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (_, _) => const ProfileView(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.chatRoom,
          builder: (_, state) {
            final thread = state.extra! as ChatThreadModel;
            return ChatRoomView(thread: thread);
          },
        ),
        GoRoute(
          path: AppRoutes.knowledgeBase,
          builder: (_, _) => const KnowledgeBaseView(),
        ),
      ],
    );
  }

  final AuthSessionCubit _authSessionCubit;
  final GoRouterRefreshStream _refreshListenable;
  late final GoRouter router;

  void dispose() {
    _refreshListenable.dispose();
    router.dispose();
  }
}
