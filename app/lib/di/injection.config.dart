// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:command_center/app/navigation/home_navigation_cubit.dart'
    as _i625;
import 'package:command_center/core/network/hub_api_client.dart' as _i882;
import 'package:command_center/core/network/hub_credentials_provider.dart'
    as _i126;
import 'package:command_center/core/network/network_module.dart' as _i298;
import 'package:command_center/features/assistant/data/datasources/assistant_identity_remote_data_source.dart'
    as _i557;
import 'package:command_center/features/assistant/data/repositories/assistant_identity_repository_impl.dart'
    as _i1030;
import 'package:command_center/features/assistant/domain/repositories/assistant_identity_repository.dart'
    as _i907;
import 'package:command_center/features/assistant/domain/usecases/get_assistant_name.dart'
    as _i499;
import 'package:command_center/features/assistant/presentation/cubit/assistant_name_cubit.dart'
    as _i545;
import 'package:command_center/features/call/data/datasources/device_speech_input_data_source.dart'
    as _i580;
import 'package:command_center/features/call/data/datasources/device_speech_output_data_source.dart'
    as _i623;
import 'package:command_center/features/call/data/datasources/fallback_speech_input_data_source.dart'
    as _i153;
import 'package:command_center/features/call/data/datasources/fallback_speech_output_data_source.dart'
    as _i667;
import 'package:command_center/features/call/data/datasources/hub_speech_input_data_source.dart'
    as _i13;
import 'package:command_center/features/call/data/datasources/hub_speech_output_data_source.dart'
    as _i844;
import 'package:command_center/features/call/data/datasources/speech_engines_module.dart'
    as _i91;
import 'package:command_center/features/call/data/repositories/speech_input_repository_impl.dart'
    as _i394;
import 'package:command_center/features/call/data/repositories/speech_output_repository_impl.dart'
    as _i686;
import 'package:command_center/features/call/domain/repositories/speech_input_repository.dart'
    as _i671;
import 'package:command_center/features/call/domain/repositories/speech_output_repository.dart'
    as _i988;
import 'package:command_center/features/call/domain/usecases/listen_for_one_sentence.dart'
    as _i9;
import 'package:command_center/features/call/domain/usecases/prepare_speech.dart'
    as _i169;
import 'package:command_center/features/call/domain/usecases/speak_text.dart'
    as _i118;
import 'package:command_center/features/call/domain/usecases/stop_listening.dart'
    as _i114;
import 'package:command_center/features/call/domain/usecases/stop_speaking.dart'
    as _i130;
import 'package:command_center/features/call/presentation/cubit/call_cubit.dart'
    as _i648;
import 'package:command_center/features/chat/data/datasources/just_audio_voice_note_player.dart'
    as _i567;
import 'package:command_center/features/chat/data/datasources/manager_remote_data_source.dart'
    as _i869;
import 'package:command_center/features/chat/data/datasources/manager_updates_remote_data_source.dart'
    as _i284;
import 'package:command_center/features/chat/data/repositories/chat_repository_impl.dart'
    as _i344;
import 'package:command_center/features/chat/data/repositories/manager_updates_repository_impl.dart'
    as _i440;
import 'package:command_center/features/chat/domain/repositories/chat_repository.dart'
    as _i468;
import 'package:command_center/features/chat/domain/repositories/manager_updates_repository.dart'
    as _i829;
import 'package:command_center/features/chat/domain/repositories/voice_note_player.dart'
    as _i90;
import 'package:command_center/features/chat/domain/usecases/get_manager_updates.dart'
    as _i313;
import 'package:command_center/features/chat/domain/usecases/get_voice_note_file.dart'
    as _i212;
import 'package:command_center/features/chat/domain/usecases/reset_manager_conversation.dart'
    as _i962;
import 'package:command_center/features/chat/domain/usecases/send_message_to_manager.dart'
    as _i461;
import 'package:command_center/features/chat/presentation/cubit/chat_cubit.dart'
    as _i474;
import 'package:command_center/features/chat/presentation/cubit/voice_note_player_cubit.dart'
    as _i757;
import 'package:command_center/features/claude_account/data/datasources/claude_account_remote_data_source.dart'
    as _i926;
import 'package:command_center/features/claude_account/data/repositories/claude_account_repository_impl.dart'
    as _i530;
import 'package:command_center/features/claude_account/domain/repositories/claude_account_repository.dart'
    as _i271;
import 'package:command_center/features/claude_account/domain/usecases/cancel_claude_sign_in.dart'
    as _i687;
import 'package:command_center/features/claude_account/domain/usecases/complete_claude_sign_in.dart'
    as _i273;
import 'package:command_center/features/claude_account/domain/usecases/get_claude_account.dart'
    as _i933;
import 'package:command_center/features/claude_account/domain/usecases/start_claude_sign_in.dart'
    as _i1060;
import 'package:command_center/features/claude_account/presentation/cubit/claude_sign_in_cubit.dart'
    as _i447;
import 'package:command_center/features/connection/data/datasources/hub_connection_local_data_source.dart'
    as _i312;
import 'package:command_center/features/connection/data/datasources/hub_status_remote_data_source.dart'
    as _i75;
import 'package:command_center/features/connection/data/datasources/secure_storage_module.dart'
    as _i380;
import 'package:command_center/features/connection/data/providers/stored_hub_credentials_provider.dart'
    as _i1014;
import 'package:command_center/features/connection/data/repositories/hub_connection_repository_impl.dart'
    as _i23;
import 'package:command_center/features/connection/data/repositories/hub_status_repository_impl.dart'
    as _i670;
import 'package:command_center/features/connection/domain/repositories/hub_connection_repository.dart'
    as _i691;
import 'package:command_center/features/connection/domain/repositories/hub_status_repository.dart'
    as _i614;
import 'package:command_center/features/connection/domain/usecases/check_hub_status.dart'
    as _i868;
import 'package:command_center/features/connection/domain/usecases/get_saved_hub_connection.dart'
    as _i323;
import 'package:command_center/features/connection/domain/usecases/save_hub_connection.dart'
    as _i881;
import 'package:command_center/features/connection/presentation/cubit/connection_settings_cubit.dart'
    as _i1052;
import 'package:command_center/features/connection/presentation/cubit/hub_status_cubit.dart'
    as _i682;
import 'package:command_center/features/projects/data/datasources/projects_remote_data_source.dart'
    as _i104;
import 'package:command_center/features/projects/data/repositories/projects_repository_impl.dart'
    as _i615;
import 'package:command_center/features/projects/domain/repositories/projects_repository.dart'
    as _i1040;
import 'package:command_center/features/projects/domain/usecases/get_projects.dart'
    as _i100;
import 'package:command_center/features/projects/presentation/cubit/projects_browser_cubit.dart'
    as _i343;
import 'package:command_center/features/projects/presentation/cubit/projects_cubit.dart'
    as _i690;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:flutter_tts/flutter_tts.dart' as _i50;
import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:just_audio/just_audio.dart' as _i501;
import 'package:record/record.dart' as _i1039;
import 'package:speech_to_text/speech_to_text.dart' as _i941;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final networkModule = _$NetworkModule();
    final speechEnginesModule = _$SpeechEnginesModule();
    final secureStorageModule = _$SecureStorageModule();
    gh.factory<_i625.HomeNavigationCubit>(() => _i625.HomeNavigationCubit());
    gh.factory<_i343.ProjectsBrowserCubit>(() => _i343.ProjectsBrowserCubit());
    gh.lazySingleton<_i519.Client>(() => networkModule.httpClient);
    gh.lazySingleton<_i941.SpeechToText>(
      () => speechEnginesModule.speechToText,
    );
    gh.lazySingleton<_i50.FlutterTts>(() => speechEnginesModule.flutterTts);
    gh.lazySingleton<_i501.AudioPlayer>(() => speechEnginesModule.audioPlayer);
    gh.lazySingleton<_i1039.AudioRecorder>(
      () => speechEnginesModule.audioRecorder,
    );
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => secureStorageModule.secureStorage,
    );
    gh.lazySingleton<_i90.VoiceNotePlayer>(
      () => _i567.JustAudioVoiceNotePlayer(),
    );
    gh.lazySingleton<_i623.DeviceSpeechOutputDataSource>(
      () => _i623.DeviceSpeechOutputDataSource(gh<_i50.FlutterTts>()),
    );
    gh.lazySingleton<_i312.HubConnectionLocalDataSource>(
      () => _i312.SecureStorageHubConnectionLocalDataSource(
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i580.DeviceSpeechInputDataSource>(
      () => _i580.DeviceSpeechInputDataSource(gh<_i941.SpeechToText>()),
    );
    gh.lazySingleton<_i691.HubConnectionRepository>(
      () => _i23.HubConnectionRepositoryImpl(
        gh<_i312.HubConnectionLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i126.HubCredentialsProvider>(
      () => _i1014.StoredHubCredentialsProvider(
        gh<_i312.HubConnectionLocalDataSource>(),
      ),
    );
    gh.factory<_i323.GetSavedHubConnection>(
      () => _i323.GetSavedHubConnection(gh<_i691.HubConnectionRepository>()),
    );
    gh.factory<_i881.SaveHubConnection>(
      () => _i881.SaveHubConnection(gh<_i691.HubConnectionRepository>()),
    );
    gh.lazySingleton<_i882.HubApiClient>(
      () => _i882.HubApiClient(
        gh<_i519.Client>(),
        gh<_i126.HubCredentialsProvider>(),
      ),
    );
    gh.lazySingleton<_i557.AssistantIdentityRemoteDataSource>(
      () =>
          _i557.HubAssistantIdentityRemoteDataSource(gh<_i882.HubApiClient>()),
    );
    gh.lazySingleton<_i869.ManagerRemoteDataSource>(
      () => _i869.HubManagerRemoteDataSource(gh<_i882.HubApiClient>()),
    );
    gh.lazySingleton<_i468.ChatRepository>(
      () => _i344.ChatRepositoryImpl(gh<_i869.ManagerRemoteDataSource>()),
    );
    gh.lazySingleton<_i13.HubSpeechInputDataSource>(
      () => _i13.HubSpeechInputDataSource(
        gh<_i1039.AudioRecorder>(),
        gh<_i882.HubApiClient>(),
      ),
    );
    gh.lazySingleton<_i907.AssistantIdentityRepository>(
      () => _i1030.AssistantIdentityRepositoryImpl(
        gh<_i557.AssistantIdentityRemoteDataSource>(),
      ),
    );
    gh.factory<_i1052.ConnectionSettingsCubit>(
      () => _i1052.ConnectionSettingsCubit(
        gh<_i323.GetSavedHubConnection>(),
        gh<_i881.SaveHubConnection>(),
      ),
    );
    gh.lazySingleton<_i844.HubSpeechOutputDataSource>(
      () => _i844.HubSpeechOutputDataSource(
        gh<_i882.HubApiClient>(),
        gh<_i501.AudioPlayer>(),
      ),
    );
    gh.factory<_i499.GetAssistantName>(
      () => _i499.GetAssistantName(gh<_i907.AssistantIdentityRepository>()),
    );
    gh.lazySingleton<_i926.ClaudeAccountRemoteDataSource>(
      () => _i926.HubClaudeAccountRemoteDataSource(gh<_i882.HubApiClient>()),
    );
    gh.lazySingleton<_i104.ProjectsRemoteDataSource>(
      () => _i104.HubProjectsRemoteDataSource(gh<_i882.HubApiClient>()),
    );
    gh.lazySingleton<_i75.HubStatusRemoteDataSource>(
      () => _i75.HubHealthRemoteDataSource(gh<_i882.HubApiClient>()),
    );
    gh.lazySingleton<_i614.HubStatusRepository>(
      () => _i670.HubStatusRepositoryImpl(gh<_i75.HubStatusRemoteDataSource>()),
    );
    gh.factory<_i962.ResetManagerConversation>(
      () => _i962.ResetManagerConversation(gh<_i468.ChatRepository>()),
    );
    gh.factory<_i461.SendMessageToManager>(
      () => _i461.SendMessageToManager(gh<_i468.ChatRepository>()),
    );
    gh.lazySingleton<_i284.ManagerUpdatesRemoteDataSource>(
      () => _i284.HubManagerUpdatesRemoteDataSource(gh<_i882.HubApiClient>()),
    );
    gh.lazySingleton<_i271.ClaudeAccountRepository>(
      () => _i530.ClaudeAccountRepositoryImpl(
        gh<_i926.ClaudeAccountRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i623.SpeechOutputDataSource>(
      () => _i667.FallbackSpeechOutputDataSource(
        gh<_i844.HubSpeechOutputDataSource>(),
        gh<_i623.DeviceSpeechOutputDataSource>(),
      ),
    );
    gh.lazySingleton<_i545.AssistantNameCubit>(
      () => _i545.AssistantNameCubit(gh<_i499.GetAssistantName>()),
    );
    gh.lazySingleton<_i580.SpeechInputDataSource>(
      () => _i153.FallbackSpeechInputDataSource(
        gh<_i13.HubSpeechInputDataSource>(),
        gh<_i580.DeviceSpeechInputDataSource>(),
      ),
    );
    gh.lazySingleton<_i671.SpeechInputRepository>(
      () => _i394.SpeechInputRepositoryImpl(gh<_i580.SpeechInputDataSource>()),
    );
    gh.factory<_i868.CheckHubStatus>(
      () => _i868.CheckHubStatus(gh<_i614.HubStatusRepository>()),
    );
    gh.factory<_i682.HubStatusCubit>(
      () => _i682.HubStatusCubit(gh<_i868.CheckHubStatus>()),
    );
    gh.lazySingleton<_i829.ManagerUpdatesRepository>(
      () => _i440.ManagerUpdatesRepositoryImpl(
        gh<_i284.ManagerUpdatesRemoteDataSource>(),
      ),
    );
    gh.factory<_i9.ListenForOneSentence>(
      () => _i9.ListenForOneSentence(gh<_i671.SpeechInputRepository>()),
    );
    gh.factory<_i114.StopListening>(
      () => _i114.StopListening(gh<_i671.SpeechInputRepository>()),
    );
    gh.lazySingleton<_i988.SpeechOutputRepository>(
      () =>
          _i686.SpeechOutputRepositoryImpl(gh<_i623.SpeechOutputDataSource>()),
    );
    gh.lazySingleton<_i1040.ProjectsRepository>(
      () => _i615.ProjectsRepositoryImpl(gh<_i104.ProjectsRemoteDataSource>()),
    );
    gh.factory<_i687.CancelClaudeSignIn>(
      () => _i687.CancelClaudeSignIn(gh<_i271.ClaudeAccountRepository>()),
    );
    gh.factory<_i273.CompleteClaudeSignIn>(
      () => _i273.CompleteClaudeSignIn(gh<_i271.ClaudeAccountRepository>()),
    );
    gh.factory<_i933.GetClaudeAccount>(
      () => _i933.GetClaudeAccount(gh<_i271.ClaudeAccountRepository>()),
    );
    gh.factory<_i1060.StartClaudeSignIn>(
      () => _i1060.StartClaudeSignIn(gh<_i271.ClaudeAccountRepository>()),
    );
    gh.factory<_i169.PrepareSpeech>(
      () => _i169.PrepareSpeech(gh<_i988.SpeechOutputRepository>()),
    );
    gh.factory<_i118.SpeakText>(
      () => _i118.SpeakText(gh<_i988.SpeechOutputRepository>()),
    );
    gh.factory<_i130.StopSpeaking>(
      () => _i130.StopSpeaking(gh<_i988.SpeechOutputRepository>()),
    );
    gh.factory<_i100.GetProjects>(
      () => _i100.GetProjects(gh<_i1040.ProjectsRepository>()),
    );
    gh.factory<_i690.ProjectsCubit>(
      () => _i690.ProjectsCubit(gh<_i100.GetProjects>()),
    );
    gh.factory<_i313.GetManagerUpdates>(
      () => _i313.GetManagerUpdates(gh<_i829.ManagerUpdatesRepository>()),
    );
    gh.factory<_i212.GetVoiceNoteFile>(
      () => _i212.GetVoiceNoteFile(gh<_i829.ManagerUpdatesRepository>()),
    );
    gh.lazySingleton<_i474.ChatCubit>(
      () => _i474.ChatCubit(
        gh<_i461.SendMessageToManager>(),
        gh<_i962.ResetManagerConversation>(),
        gh<_i313.GetManagerUpdates>(),
      ),
    );
    gh.factory<_i447.ClaudeSignInCubit>(
      () => _i447.ClaudeSignInCubit(
        gh<_i933.GetClaudeAccount>(),
        gh<_i1060.StartClaudeSignIn>(),
        gh<_i273.CompleteClaudeSignIn>(),
        gh<_i687.CancelClaudeSignIn>(),
      ),
    );
    gh.factory<_i648.CallCubit>(
      () => _i648.CallCubit(
        gh<_i9.ListenForOneSentence>(),
        gh<_i114.StopListening>(),
        gh<_i118.SpeakText>(),
        gh<_i169.PrepareSpeech>(),
        gh<_i130.StopSpeaking>(),
        gh<_i461.SendMessageToManager>(),
      ),
    );
    gh.lazySingleton<_i757.VoiceNotePlayerCubit>(
      () => _i757.VoiceNotePlayerCubit(
        gh<_i212.GetVoiceNoteFile>(),
        gh<_i90.VoiceNotePlayer>(),
      ),
    );
    return this;
  }
}

class _$NetworkModule extends _i298.NetworkModule {}

class _$SpeechEnginesModule extends _i91.SpeechEnginesModule {}

class _$SecureStorageModule extends _i380.SecureStorageModule {}
