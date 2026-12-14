/// User-facing copy. Arabic (Egyptian) first; English comes with l10n later.
abstract final class AppStrings {
  static const String appTitle = 'المدير';

  /// What the manager is called until the owner gives it a name.
  static const String defaultAssistantName = 'المدير';

  static const String managerTab = 'المدير';
  static const String projectsTab = 'المشاريع';
  static const String chatTab = 'الشات';
  static const String settingsTitle = 'الإعدادات';
  static const String back = 'رجوع';

  static const String retry = 'جرّب تاني';
  static const String genericErrorTitle = 'حصلت مشكلة';
  static const String notConfiguredTitle = 'التطبيق لسه مش متوصل باللاب';
  static const String unauthorizedTitle = 'مفتاح الدخول غلط';
  static const String connectionSettingsHint =
      'حط عنوان اللاب ومفتاح الدخول من الإعدادات.';
  static const String openConnectionSettings = 'افتح الإعدادات';
  static const String hubUnreachableTitle = 'مش قادر أوصل للاب';
  static const String hubUnreachableMessage =
      'اتأكد إن اللاب صاحي وإن الـ Hub شغال.';

  static const String homeOrbPrompt = 'المس الكرة وكلّمني';
  static const String homeOrbHint = 'المكالمة بتفضل مفتوحة لحد ما تقفلها';
  static const String connectingToLaptop = 'بيتصل باللاب…';
  static const String laptopConnected = 'اللاب متصل';
  static String laptopConnectedWithSessions(int openSessions) =>
      openSessions == 0
      ? laptopConnected
      : '$laptopConnected · ${openSessionsCount(openSessions)}';

  /// Arabic counting: 1 جلسة, 2 جلستين, 3–10 جلسات, 11+ جلسة.
  static String openSessionsCount(int count) => switch (count) {
    1 => 'جلسة مفتوحة',
    2 => 'جلستين مفتوحين',
    >= 3 && <= 10 => '$count جلسات مفتوحة',
    _ => '$count جلسة مفتوحة',
  };
  static String waitingOnYouTitle(int count) =>
      count == 1 ? 'حاجة مستنياك' : '$count حاجات مستنياك';
  static const String openSettings = 'الإعدادات';

  static const String noProjectsTitle = 'مفيش مشاريع';
  static const String noProjectsMessage =
      'مفيش sessions لـ Claude Code على اللاب لسه.';
  static const String openSessionsStat = 'جلسات مفتوحة';
  static const String waitingOnYouStat = 'مستنياك';
  static const String movedTodayStat = 'اتحركت النهارده';
  static const String waitingOnYouLabel = 'مستنياك';
  static const String askManager = 'اسأل المدير';
  static const String statusWorking = 'شغالة';
  static const String statusOpen = 'مفتوحة';
  static const String statusWaiting = 'مستنياك';
  static const String statusStopped = 'واقفة';
  static String askAboutProjectPrompt(String projectName) =>
      'إيه آخر الأخبار في مشروع $projectName؟ باختصار';
  static String askAboutWaitingSessionPrompt(String projectName) =>
      'جلسة في $projectName مستنياني. هي عايزة إيه بالظبط؟';

  static const String chatTitle = 'الشات';
  static String chatWith(String name) => 'مع $name';
  static const String chatHint = 'اكتب للمدير…';
  static const String chatFieldLabel = 'رسالة للمدير';
  static const String send = 'ابعت';
  static const String talkByVoice = 'كلّمه بصوتك';
  static const String newConversation = 'محادثة جديدة';
  static String updateFrom(String name) => 'تحديث من $name';

  static const String claudeAccountSection = 'حساب Claude على الماك';
  static const String claudeAccountSignedOut = 'مش متسجّل دخول';
  static String claudeAccountPlan(String organization, String plan) =>
      '$organization · $plan';
  static const String switchClaudeAccount = 'سجّل دخول بحساب تاني';
  static const String signInToClaude = 'سجّل دخول';
  static const String claudeUsageLimitReached =
      'حساب Claude اللي على الماك خلّص الحد بتاعه.';
  static const String claudeSignedOutProblem =
      'حساب Claude على الماك محتاج تسجيل دخول.';
  static const String claudeSignInTitle = 'تسجيل الدخول في Claude';
  static const String claudeSignInExplanation =
      'هتفتح صفحة Claude. سجّل بالحساب اللي عايز المدير يشتغل بيه، وبعدين انسخ الكود اللي هيظهرلك والصقه هنا.';
  static const String claudeSignInAffectsMac =
      'ده بيغيّر حساب claude لكل الشغل اللي بيتعمل من التيرمينال على الماك.';
  static String claudeSignInCurrentAccount(String email) =>
      'الحساب دلوقتي: $email';
  static const String claudeSignInOpenPage = 'افتح صفحة تسجيل الدخول';
  static const String claudeSignInReopenPage = 'افتح الصفحة تاني';
  static const String claudeSignInCodeLabel = 'الكود اللي ظهر في صفحة Claude';
  static const String claudeSignInConfirm = 'تأكيد';
  static const String claudeSignInCodeRejected =
      'الكود مش صح أو ناقص. انسخه كله وجرّب تاني.';
  static String claudeSignInDone(String email) =>
      'اتسجّل دخول بـ $email. المدير هيشتغل بالحساب ده من أول رسالة جاية.';
  static const String done = 'تمام';
  static const String voiceNoteBeingMade = 'بيتسجّل بصوتك…';
  static const String playVoiceNote = 'اسمعه بصوتك';
  static const String pauseVoiceNote = 'إيقاف';
  static const String voiceNoteFailed = 'مقدرتش أشغّل الصوت. جرّب تاني.';
  static const String chatEmptyTitle = 'اسأل المدير';
  static const String chatEmptyMessage =
      'مثلاً: «إيه اللي اتعمل النهارده في storefront؟» أو «خلي session الـ booking تكمّل الـ PR».';

  static String callWith(String name) => 'مكالمة مع $name';
  static const String callListening = 'بسمعك…';
  static const String callListeningHint =
      'اتكلم براحتك، ولما تسكت ثانية هرد عليك';
  static const String callThinking = 'ثواني، بشوف…';
  static const String callYouSaid = 'انت قلت';
  static const String callManagerSteps = 'المدير بيعمل إيه';
  static const String callSpeakingHint = 'المس الكرة عشان تقاطعه';
  static const String callMuted = 'المايك مقفول';
  static const String callMutedHint = 'افتح المايك عشان تكمّل';
  static const String callStart = 'ابدأ المكالمة مع المدير';
  static const String callInterrupt = 'قاطع المدير وارجع اتكلم';
  static const String callMute = 'كتم المايك';
  static const String callUnmute = 'افتح المايك';
  static const String callContinueByTyping = 'كمّل بالكتابة';
  static const String callEnd = 'إنهاء المكالمة';
  static const String voiceFiller = 'ثواني، بشوف.';
  static const String voiceAcknowledgement = 'أيوه، معاك. ثانية واحدة.';
  static const String voiceDidNotCatch = 'معلش مسمعتش كويس، قولها تاني.';
  static const String voicePermissionDenied =
      'محتاج إذن الميكروفون والتعرف على الكلام من الإعدادات.';
  static const String voiceUnavailable =
      'التعرف على الكلام مش متاح على الجهاز ده.';
  static const String voiceNotHearing =
      'الميكروفون مش بيوصل صوت. اتأكد من المايك وجرّب تاني.';

  static const String connectionSection = 'الاتصال باللاب';
  static const String hubAddressLabel = 'عنوان اللاب';
  static const String hubAddressHint = 'https://agent.example.com';
  static const String hubTokenLabel = 'مفتاح الدخول (محفوظ بأمان على الجهاز)';
  static const String save = 'حفظ';
  static const String saved = 'اتحفظ';
  static const String invalidAddress =
      'العنوان لازم يبدأ بـ http:// أو https://';
  static const String tokenRequired = 'مفتاح الدخول مطلوب';
  static const String cloudflareAccessClientIdLabel =
      'Cloudflare Access — Client ID (لو الاتصال من بره البيت)';
  static const String cloudflareAccessClientSecretLabel =
      'Cloudflare Access — Client Secret';
  static const String cloudflareAccessNeedsBoth =
      'اكتب الـ Client ID والـ Client Secret مع بعض';
  static const String savedSecretPlaceholder = '••••••••';
  static const String checkingConnection = 'بيجرّب الاتصال…';
  static String connectedWithResponseTime(String seconds) =>
      'متصل · رد في $seconds ثانية';

  static const String voiceSection = 'الصوت';
  static const String managerVoice = 'صوت المدير';
  static const String deviceVoice = 'صوت الجهاز';
  static const String wakeWord = 'كلمة النداء';
  static const String wakeWordHint =
      'قول «يا مدير» تفتح المكالمة · لسه ماتعملتش';
  static const String readChatAloud = 'اقرا ردود الشات بصوت';
  static const String notBuiltYet = 'لسه ماتعملتش';

  static const String safetySection = 'الأمان';
  static const String safetyNotice =
      'المدير بيقرا ويبعت رسايل للجلسات بس، ومايقدرش يشغّل أوامر بنفسه. '
      'أي أمر بتشغّله الجلسة بيمشي على إعدادات الأذونات بتاعتها على اللاب.';

  static const String today = 'النهارده';
  static String waitingOnYouCount(int count) => 'مستنياك · $count';
  static const String runningNow = 'شغالة دلوقتي';
  static const String todayEmpty =
      'مفيش حاجة مستنياك ومفيش جلسات شغالة دلوقتي.';
  static const String allProjects = 'كل المشاريع';
  static const String callStartShortcut = 'تبدأ المكالمة';
  static const String shortcutInterrupt = 'تقاطعه';
  static const String shortcutMute = 'تكتم';
  static const String shortcutEnd = 'تقفل';
  static const String callTranscript = 'نص المكالمة';
  static const String callTranscriptEmpty =
      'اللي هتقوله واللي المدير هيرد بيه هيظهر هنا.';
  static const String you = 'انت';
  static const String searchProjects = 'دوّر على مشروع';
  static const String sessionsTitle = 'الجلسات';
  static const String latestNews = 'إيه آخر الأخبار فيه؟';
  static String projectSummary(int sessionCount, String lastActivity) =>
      '${sessionsCount(sessionCount)} · آخر حركة $lastActivity';
  static String sessionsCount(int count) => switch (count) {
    1 => 'جلسة واحدة',
    2 => 'جلستين',
    >= 3 && <= 10 => '$count جلسات',
    _ => '$count جلسة',
  };
  static const String noMatchingProjects = 'مفيش مشروع بالاسم ده';
  static const String chatHintWithEnter = 'اكتب للمدير… (Enter تبعت)';
}
