import '../../../../core/constants/app_strings.dart';

/// Turns the hub's voice id into a short name for the settings row:
/// "elevenlabs:eleven_flash_v2_5" → "ElevenLabs",
/// "azure:ar-EG-ShakirNeural" → "Azure · Shakir".
abstract final class SpeechVoiceLabel {
  static String describe(String? speechVoice) {
    if (speechVoice == null || speechVoice.isEmpty) {
      return AppStrings.deviceVoice;
    }
    final separator = speechVoice.indexOf(':');
    final provider = separator < 0
        ? speechVoice
        : speechVoice.substring(0, separator);
    final voice = separator < 0 ? '' : speechVoice.substring(separator + 1);
    return switch (provider) {
      'elevenlabs' => 'ElevenLabs',
      'azure' => 'Azure · ${_azureVoiceName(voice)}',
      _ => speechVoice,
    };
  }

  /// "ar-EG-ShakirNeural" → "Shakir"; "ar-EG-Hoda:DragonLatestNeural" → "Hoda".
  static String _azureVoiceName(String voice) {
    final name = voice.split(':').first.split('-').last;
    return name.endsWith('Neural')
        ? name.substring(0, name.length - 'Neural'.length)
        : name;
  }
}
