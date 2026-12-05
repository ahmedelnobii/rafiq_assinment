// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:connectivity_plus/connectivity_plus.dart' as _i895;
import 'package:dio/dio.dart' as _i361;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:image_picker/image_picker.dart' as _i183;
import 'package:injectable/injectable.dart' as _i526;
import 'package:rafiq_assiment/core/di/register_module.dart' as _i560;
import 'package:rafiq_assiment/core/network/interceptors/auth_interceptor.dart'
    as _i985;
import 'package:rafiq_assiment/core/realtime/pusher_realtime_service.dart'
    as _i1003;
import 'package:rafiq_assiment/core/storage/secure_storage_service.dart'
    as _i35;
import 'package:rafiq_assiment/core/utils/image_picker_helper.dart' as _i798;
import 'package:rafiq_assiment/features/ai_chat/data/datasources/ai_chat_remote_datasource.dart'
    as _i139;
import 'package:rafiq_assiment/features/ai_chat/data/repositories/ai_chat_repository.dart'
    as _i435;
import 'package:rafiq_assiment/features/ai_chat/data/repositories/ai_chat_repository_impl.dart'
    as _i175;
import 'package:rafiq_assiment/features/ai_chat/presentation/viewmodels/ai_chat_cubit.dart'
    as _i90;
import 'package:rafiq_assiment/features/ai_chat/presentation/viewmodels/knowledge_base_cubit.dart'
    as _i804;
import 'package:rafiq_assiment/features/auth/data/datasources/auth_remote_datasource.dart'
    as _i570;
import 'package:rafiq_assiment/features/auth/data/repositories/auth_repository.dart'
    as _i82;
import 'package:rafiq_assiment/features/auth/data/repositories/auth_repository_impl.dart'
    as _i287;
import 'package:rafiq_assiment/features/auth/presentation/viewmodels/auth_session_cubit.dart'
    as _i176;
import 'package:rafiq_assiment/features/auth/presentation/viewmodels/forgot_password_cubit.dart'
    as _i177;
import 'package:rafiq_assiment/features/auth/presentation/viewmodels/login_cubit.dart'
    as _i1041;
import 'package:rafiq_assiment/features/auth/presentation/viewmodels/otp_cubit.dart'
    as _i86;
import 'package:rafiq_assiment/features/auth/presentation/viewmodels/register_cubit.dart'
    as _i826;
import 'package:rafiq_assiment/features/provider_chat/data/datasources/provider_chat_remote_datasource.dart'
    as _i784;
import 'package:rafiq_assiment/features/provider_chat/data/repositories/provider_chat_repository.dart'
    as _i159;
import 'package:rafiq_assiment/features/provider_chat/data/repositories/provider_chat_repository_impl.dart'
    as _i966;
import 'package:rafiq_assiment/features/provider_chat/presentation/viewmodels/chat_room_cubit.dart'
    as _i1021;
import 'package:rafiq_assiment/features/provider_chat/presentation/viewmodels/inbox_cubit.dart'
    as _i701;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i895.Connectivity>(() => registerModule.connectivity);
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i183.ImagePicker>(() => registerModule.imagePicker);
    gh.lazySingleton<_i35.SecureStorageService>(
      () => _i35.SecureStorageService(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i985.AuthInterceptor>(
      () => _i985.AuthInterceptor(gh<_i35.SecureStorageService>()),
    );
    gh.lazySingleton<_i798.ImagePickerHelper>(
      () => _i798.ImagePickerHelper(gh<_i183.ImagePicker>()),
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.dio(gh<_i985.AuthInterceptor>()),
    );
    gh.lazySingleton<_i1003.PusherRealtimeService>(
      () => _i1003.PusherRealtimeService(
        gh<_i35.SecureStorageService>(),
        gh<_i985.AuthInterceptor>(),
        gh<_i895.Connectivity>(),
      ),
    );
    gh.lazySingleton<_i139.AiChatRemoteDataSource>(
      () => _i139.AiChatRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i570.AuthRemoteDataSource>(
      () => _i570.AuthRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i784.ProviderChatRemoteDataSource>(
      () => _i784.ProviderChatRemoteDataSource(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i435.AiChatRepository>(
      () => _i175.AiChatRepositoryImpl(
        gh<_i139.AiChatRemoteDataSource>(),
        gh<_i35.SecureStorageService>(),
      ),
    );
    gh.lazySingleton<_i82.AuthRepository>(
      () => _i287.AuthRepositoryImpl(
        gh<_i570.AuthRemoteDataSource>(),
        gh<_i35.SecureStorageService>(),
        gh<_i1003.PusherRealtimeService>(),
      ),
    );
    gh.factory<_i90.AiChatCubit>(
      () => _i90.AiChatCubit(gh<_i435.AiChatRepository>()),
    );
    gh.factory<_i804.KnowledgeBaseCubit>(
      () => _i804.KnowledgeBaseCubit(gh<_i435.AiChatRepository>()),
    );
    gh.lazySingleton<_i176.AuthSessionCubit>(
      () => _i176.AuthSessionCubit(
        gh<_i82.AuthRepository>(),
        gh<_i985.AuthInterceptor>(),
        gh<_i1003.PusherRealtimeService>(),
      ),
    );
    gh.lazySingleton<_i159.ProviderChatRepository>(
      () => _i966.ProviderChatRepositoryImpl(
        gh<_i784.ProviderChatRemoteDataSource>(),
      ),
    );
    gh.factory<_i177.ForgotPasswordCubit>(
      () => _i177.ForgotPasswordCubit(gh<_i82.AuthRepository>()),
    );
    gh.factory<_i1041.LoginCubit>(
      () => _i1041.LoginCubit(gh<_i82.AuthRepository>()),
    );
    gh.factory<_i86.OtpCubit>(() => _i86.OtpCubit(gh<_i82.AuthRepository>()));
    gh.factory<_i826.RegisterCubit>(
      () => _i826.RegisterCubit(gh<_i82.AuthRepository>()),
    );
    gh.factory<_i1021.ChatRoomCubit>(
      () => _i1021.ChatRoomCubit(
        gh<_i159.ProviderChatRepository>(),
        gh<_i1003.PusherRealtimeService>(),
        gh<_i798.ImagePickerHelper>(),
      ),
    );
    gh.factory<_i701.InboxCubit>(
      () => _i701.InboxCubit(
        gh<_i159.ProviderChatRepository>(),
        gh<_i1003.PusherRealtimeService>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i560.RegisterModule {}
