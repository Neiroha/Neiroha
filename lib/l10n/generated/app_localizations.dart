import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @webStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Neiroha could not open browser storage. Allow site storage or try a current browser.'**
  String get webStorageUnavailable;

  /// No description provided for @webStorageDescription.
  ///
  /// In en, this message translates to:
  /// **'Providers, voices, projects and generated audio are stored in this browser, separately for each browser profile and site. Clearing site data removes them. The ZIP holds the files (audio, imports, avatars); projects and settings stay in the browser database.'**
  String get webStorageDescription;

  /// No description provided for @webSpeechAdapterUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This provider adapter is unavailable for web previews. Choose a browser-compatible provider in the character settings.'**
  String get webSpeechAdapterUnavailable;

  /// No description provided for @webSpeechProviderDisabled.
  ///
  /// In en, this message translates to:
  /// **'The provider for this character is disabled. Enable it or choose another provider in the character settings.'**
  String get webSpeechProviderDisabled;

  /// No description provided for @webSpeechEndpointInvalid.
  ///
  /// In en, this message translates to:
  /// **'The provider URL is invalid. Enter a full HTTP(S) address in the provider settings.'**
  String get webSpeechEndpointInvalid;

  /// No description provided for @webGeminiLiveUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This model requires Gemini Live. Choose a Gemini TTS model such as gemini-3.8-flash-tts.'**
  String get webGeminiLiveUnavailable;

  /// No description provided for @webOpenAiRealtimeWrongAdapter.
  ///
  /// In en, this message translates to:
  /// **'For Web playback with the official OpenAI endpoint, choose a Speech model. On desktop, choose the official OpenAI adapter for Realtime.'**
  String get webOpenAiRealtimeWrongAdapter;

  /// No description provided for @webMiMoModelRetired.
  ///
  /// In en, this message translates to:
  /// **'MiMo V2 TTS has retired. Choose mimo-v2.5-tts.'**
  String get webMiMoModelRetired;

  /// No description provided for @webSpeechPresetRequired.
  ///
  /// In en, this message translates to:
  /// **'Select an OpenAI preset voice in the character settings.'**
  String get webSpeechPresetRequired;

  /// No description provided for @webSpeechIncompatibleVoice.
  ///
  /// In en, this message translates to:
  /// **'This voice is incompatible with the selected model. Choose another voice in the character settings.'**
  String get webSpeechIncompatibleVoice;

  /// No description provided for @quickTtsPlaybackMode.
  ///
  /// In en, this message translates to:
  /// **'Preview playback'**
  String get quickTtsPlaybackMode;

  /// No description provided for @quickTtsStreamPlayback.
  ///
  /// In en, this message translates to:
  /// **'Prefer streaming'**
  String get quickTtsStreamPlayback;

  /// No description provided for @quickTtsFullPlayback.
  ///
  /// In en, this message translates to:
  /// **'Generate full clip'**
  String get quickTtsFullPlayback;

  /// No description provided for @webProviderNetworkError.
  ///
  /// In en, this message translates to:
  /// **'The browser could not reach the provider. Check the URL and allow the Neiroha site origin on the provider (CORS).'**
  String get webProviderNetworkError;

  /// Application title.
  ///
  /// In en, this message translates to:
  /// **'Neiroha'**
  String get appTitle;

  /// No description provided for @navNovelReader.
  ///
  /// In en, this message translates to:
  /// **'Novel Reader'**
  String get navNovelReader;

  /// No description provided for @navDialogTts.
  ///
  /// In en, this message translates to:
  /// **'Dialog TTS'**
  String get navDialogTts;

  /// No description provided for @navPhaseTts.
  ///
  /// In en, this message translates to:
  /// **'Phase TTS'**
  String get navPhaseTts;

  /// No description provided for @navVideoDub.
  ///
  /// In en, this message translates to:
  /// **'Video Dub'**
  String get navVideoDub;

  /// No description provided for @navVoiceAssets.
  ///
  /// In en, this message translates to:
  /// **'Voice Assets'**
  String get navVoiceAssets;

  /// No description provided for @navVoiceBank.
  ///
  /// In en, this message translates to:
  /// **'Voice Bank'**
  String get navVoiceBank;

  /// No description provided for @navProviders.
  ///
  /// In en, this message translates to:
  /// **'AI Services'**
  String get navProviders;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsGeneralDescription.
  ///
  /// In en, this message translates to:
  /// **'Startup and workspace behavior'**
  String get settingsGeneralDescription;

  /// No description provided for @settingsTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get settingsTasks;

  /// No description provided for @settingsTasksDescription.
  ///
  /// In en, this message translates to:
  /// **'Current TTS work, queue depth and recent results'**
  String get settingsTasksDescription;

  /// No description provided for @settingsApi.
  ///
  /// In en, this message translates to:
  /// **'API Server'**
  String get settingsApi;

  /// No description provided for @settingsApiDescription.
  ///
  /// In en, this message translates to:
  /// **'Local middleware endpoint and access controls'**
  String get settingsApiDescription;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// No description provided for @settingsStorageDescription.
  ///
  /// In en, this message translates to:
  /// **'Data roots, disk sync and archive cleanup'**
  String get settingsStorageDescription;

  /// No description provided for @settingsMedia.
  ///
  /// In en, this message translates to:
  /// **'Media Tools'**
  String get settingsMedia;

  /// No description provided for @settingsMediaDescription.
  ///
  /// In en, this message translates to:
  /// **'FFmpeg detection and export defaults'**
  String get settingsMediaDescription;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsAboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Version and app information'**
  String get settingsAboutDescription;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the app display language.'**
  String get languageSubtitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageChinese.
  ///
  /// In en, this message translates to:
  /// **'中文'**
  String get languageChinese;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// No description provided for @languageSaved.
  ///
  /// In en, this message translates to:
  /// **'Language set to {language}.'**
  String languageSaved(String language);

  /// No description provided for @startupScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Startup Screen'**
  String get startupScreenTitle;

  /// No description provided for @startupScreenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the workspace Neiroha opens on launch, or restore the page used before closing.'**
  String get startupScreenSubtitle;

  /// No description provided for @startupScreenSaved.
  ///
  /// In en, this message translates to:
  /// **'Startup screen set to {tab}.'**
  String startupScreenSaved(String tab);

  /// No description provided for @keepTtsRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep TTS Running Across Screens'**
  String get keepTtsRunningTitle;

  /// No description provided for @keepTtsRunningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Useful for reading with Novel Reader while checking task progress or settings.'**
  String get keepTtsRunningSubtitle;

  /// No description provided for @keepTtsRunningEnabled.
  ///
  /// In en, this message translates to:
  /// **'TTS will continue when switching screens.'**
  String get keepTtsRunningEnabled;

  /// No description provided for @keepTtsRunningDisabled.
  ///
  /// In en, this message translates to:
  /// **'Novel playback will stop when leaving the reader.'**
  String get keepTtsRunningDisabled;

  /// No description provided for @aboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'v{version} - AI Audio Middleware & Dubbing Workstation'**
  String aboutSubtitle(String version);

  /// No description provided for @uiUnassigned.
  ///
  /// In en, this message translates to:
  /// **'-- Unassigned --'**
  String get uiUnassigned;

  /// No description provided for @uiOrUploadANewFile.
  ///
  /// In en, this message translates to:
  /// **'— or upload a new file —'**
  String get uiOrUploadANewFile;

  /// No description provided for @uiWillBeRemoved.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed.'**
  String uiWillBeRemoved(Object name);

  /// No description provided for @uiCopyReusesTheSourceStreamFastLosslessH264H265Av1ForceA.
  ///
  /// In en, this message translates to:
  /// **'\"copy\" reuses the source stream (fast, lossless). h264 / h265 / av1 force a transcode (slower, ffmpeg build must support the chosen encoder).'**
  String get uiCopyReusesTheSourceStreamFastLosslessH264H265Av1ForceA;

  /// No description provided for @uiArchivedFileSAreMissingOnDiskRowsFlaggedNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count} archived file(s) are missing on disk — rows flagged, not deleted.'**
  String uiArchivedFileSAreMissingOnDiskRowsFlaggedNotDeleted(Object count);

  /// No description provided for @uiRequestS.
  ///
  /// In en, this message translates to:
  /// **'{count} request(s)'**
  String uiRequestS(Object count);

  /// No description provided for @uiRunningWaiting.
  ///
  /// In en, this message translates to:
  /// **'{running} running, {queued} waiting'**
  String uiRunningWaiting(Object running, Object queued);

  /// No description provided for @uiABankWithThisNameAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A bank with this name already exists'**
  String get uiABankWithThisNameAlreadyExists;

  /// No description provided for @uiALabelForThisClonedVoiceTheActualVoiceIsDerivedFrom.
  ///
  /// In en, this message translates to:
  /// **'A label for this cloned voice. The actual voice is derived from the reference audio.'**
  String get uiALabelForThisClonedVoiceTheActualVoiceIsDerivedFrom;

  /// No description provided for @uiAProfileRegisteredOnTheCosyVoiceServerLeaveAsNoneToSynthesise.
  ///
  /// In en, this message translates to:
  /// **'A profile registered on the CosyVoice server. Leave as \"None\" to synthesise purely from your uploaded reference audio — typing a name that the server doesn\'\'t know causes 400 \"未找到角色\".'**
  String get uiAProfileRegisteredOnTheCosyVoiceServerLeaveAsNoneToSynthesise;

  /// No description provided for @uiAVoiceBankGroupsCharactersForAProject.
  ///
  /// In en, this message translates to:
  /// **'A Voice Bank groups characters for a project.\n'**
  String get uiAVoiceBankGroupsCharactersForAProject;

  /// No description provided for @uiAVoiceBankGroupsCharactersForAProjectOnlyOneBankCan.
  ///
  /// In en, this message translates to:
  /// **'A Voice Bank groups characters for a project.\nOnly one bank can be active at a time.'**
  String get uiAVoiceBankGroupsCharactersForAProjectOnlyOneBankCan;

  /// No description provided for @uiAVoiceProfileRegisteredOnTheServerLeaveAsNoneToSynthesise.
  ///
  /// In en, this message translates to:
  /// **'A voice profile registered on the server. Leave as \"None\" to synthesise purely from your uploaded reference audio — sending an unregistered id is rejected.'**
  String get uiAVoiceProfileRegisteredOnTheServerLeaveAsNoneToSynthesise;

  /// No description provided for @uiAYoungWomanGentleAndSweetVoice.
  ///
  /// In en, this message translates to:
  /// **'A young woman, gentle and sweet voice'**
  String get uiAYoungWomanGentleAndSweetVoice;

  /// No description provided for @uiActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get uiActive;

  /// No description provided for @uiAdapterUnavailableOnThisPlatform.
  ///
  /// In en, this message translates to:
  /// **'This adapter is not available on the current platform. It cannot be enabled or used for health checks here.'**
  String get uiAdapterUnavailableOnThisPlatform;

  /// No description provided for @uiAdapterType.
  ///
  /// In en, this message translates to:
  /// **'Adapter Type'**
  String get uiAdapterType;

  /// No description provided for @uiAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get uiAdd;

  /// No description provided for @uiAddChapter.
  ///
  /// In en, this message translates to:
  /// **'Add chapter'**
  String get uiAddChapter;

  /// No description provided for @uiAddCue.
  ///
  /// In en, this message translates to:
  /// **'Add cue'**
  String get uiAddCue;

  /// No description provided for @uiAddDialogLinesBelow.
  ///
  /// In en, this message translates to:
  /// **'Add dialog lines below'**
  String get uiAddDialogLinesBelow;

  /// No description provided for @uiAddModel.
  ///
  /// In en, this message translates to:
  /// **'Add Model'**
  String get uiAddModel;

  /// No description provided for @uiAddProvider.
  ///
  /// In en, this message translates to:
  /// **'Add Provider'**
  String get uiAddProvider;

  /// No description provided for @uiAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get uiAddRule;

  /// No description provided for @uiAddSubtitlesImportSRTLRC.
  ///
  /// In en, this message translates to:
  /// **'Import SRT, VTT, LRC or TXT'**
  String get uiAddSubtitlesImportSRTLRC;

  /// No description provided for @uiAddToTimelineDragToPlace.
  ///
  /// In en, this message translates to:
  /// **'Add to timeline (drag to place)'**
  String get uiAddToTimelineDragToPlace;

  /// No description provided for @uiAddVoice.
  ///
  /// In en, this message translates to:
  /// **'Add Voice'**
  String get uiAddVoice;

  /// No description provided for @uiAfterGeneratingSnapEachCueEndToItsTTSLength.
  ///
  /// In en, this message translates to:
  /// **'After generating, snap each cue end to its TTS length.'**
  String get uiAfterGeneratingSnapEachCueEndToItsTTSLength;

  /// No description provided for @uiAfterGeneratingSnapTheEndTimeToTheActualTTSLength.
  ///
  /// In en, this message translates to:
  /// **'After generating, snap the End time to the actual TTS length.'**
  String get uiAfterGeneratingSnapTheEndTimeToTheActualTTSLength;

  /// No description provided for @uiAhead.
  ///
  /// In en, this message translates to:
  /// **'Ahead'**
  String get uiAhead;

  /// No description provided for @uiAllArchivedFileSArePresent.
  ///
  /// In en, this message translates to:
  /// **'All {count} archived file(s) are present.'**
  String uiAllArchivedFileSArePresent(Object count);

  /// No description provided for @uiAllCharactersFromThisBankAreAlreadyMembers.
  ///
  /// In en, this message translates to:
  /// **'All characters from this bank are already members'**
  String get uiAllCharactersFromThisBankAreAlreadyMembers;

  /// No description provided for @uiAlpha.
  ///
  /// In en, this message translates to:
  /// **'Alpha'**
  String get uiAlpha;

  /// No description provided for @uiAPIConfigSaved.
  ///
  /// In en, this message translates to:
  /// **'API config saved.'**
  String get uiAPIConfigSaved;

  /// No description provided for @uiAPIKey.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get uiAPIKey;

  /// No description provided for @uiAPIKeyOptional.
  ///
  /// In en, this message translates to:
  /// **'API key (optional)'**
  String get uiAPIKeyOptional;

  /// No description provided for @uiAPILogOutput.
  ///
  /// In en, this message translates to:
  /// **'API Log Output'**
  String get uiAPILogOutput;

  /// No description provided for @uiAPILogOutputDisabled.
  ///
  /// In en, this message translates to:
  /// **'API log output disabled.'**
  String get uiAPILogOutputDisabled;

  /// No description provided for @uiAPILogOutputEnabled.
  ///
  /// In en, this message translates to:
  /// **'API log output enabled.'**
  String get uiAPILogOutputEnabled;

  /// No description provided for @uiAPIOff.
  ///
  /// In en, this message translates to:
  /// **'API Off'**
  String get uiAPIOff;

  /// No description provided for @uiAppSupportFallbackInstallDirIsReadOnly.
  ///
  /// In en, this message translates to:
  /// **'App-support fallback (install dir is read-only)'**
  String get uiAppSupportFallbackInstallDirIsReadOnly;

  /// No description provided for @uiAppSupportMacOs.
  ///
  /// In en, this message translates to:
  /// **'Application Support (standard macOS location)'**
  String get uiAppSupportMacOs;

  /// No description provided for @uiAppend.
  ///
  /// In en, this message translates to:
  /// **'Append'**
  String get uiAppend;

  /// No description provided for @uiApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get uiApply;

  /// No description provided for @uiApplyAll.
  ///
  /// In en, this message translates to:
  /// **'Apply All'**
  String get uiApplyAll;

  /// No description provided for @uiApproxTokensDay.
  ///
  /// In en, this message translates to:
  /// **'Approx tokens / day'**
  String get uiApproxTokensDay;

  /// No description provided for @uiApproxTokensMin.
  ///
  /// In en, this message translates to:
  /// **'Approx tokens / min'**
  String get uiApproxTokensMin;

  /// No description provided for @uiArchivedAudioCleared.
  ///
  /// In en, this message translates to:
  /// **'Archived audio cleared.'**
  String get uiArchivedAudioCleared;

  /// No description provided for @uiAssignAVoiceToThisCueFirst.
  ///
  /// In en, this message translates to:
  /// **'Assign a voice to this cue first'**
  String get uiAssignAVoiceToThisCueFirst;

  /// No description provided for @uiAudioCodecForTheMuxedMP4AACIsTheBroadestCompatibleDefault.
  ///
  /// In en, this message translates to:
  /// **'Audio codec for the muxed MP4. AAC is the broadest-compatible default.'**
  String get uiAudioCodecForTheMuxedMP4AACIsTheBroadestCompatibleDefault;

  /// No description provided for @uiAudioDurationUnknownCannotTrim.
  ///
  /// In en, this message translates to:
  /// **'Audio duration unknown — cannot trim.'**
  String get uiAudioDurationUnknownCannotTrim;

  /// No description provided for @uiAudioFileIsMissingCannotSave.
  ///
  /// In en, this message translates to:
  /// **'Audio file is missing — cannot save'**
  String get uiAudioFileIsMissingCannotSave;

  /// No description provided for @uiAudioFileMissingOnDisk.
  ///
  /// In en, this message translates to:
  /// **'Audio file missing on disk'**
  String get uiAudioFileMissingOnDisk;

  /// No description provided for @uiAudioFormat.
  ///
  /// In en, this message translates to:
  /// **'Audio format'**
  String get uiAudioFormat;

  /// No description provided for @uiAudioLibraryIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Audio library is empty'**
  String get uiAudioLibraryIsEmpty;

  /// No description provided for @uiAudioTagPrefix.
  ///
  /// In en, this message translates to:
  /// **'Audio tag prefix'**
  String get uiAudioTagPrefix;

  /// No description provided for @uiAutoSliceLongSegments.
  ///
  /// In en, this message translates to:
  /// **'Auto slice long segments'**
  String get uiAutoSliceLongSegments;

  /// No description provided for @uiAutoSplit.
  ///
  /// In en, this message translates to:
  /// **'Auto Split'**
  String get uiAutoSplit;

  /// No description provided for @uiAutoSwitchChaptersWhilePlaying.
  ///
  /// In en, this message translates to:
  /// **'Auto switch chapters while playing'**
  String get uiAutoSwitchChaptersWhilePlaying;

  /// No description provided for @uiAutoTurnPageWhilePlaying.
  ///
  /// In en, this message translates to:
  /// **'Auto turn page while playing'**
  String get uiAutoTurnPageWhilePlaying;

  /// No description provided for @uiAutoDetectFromPATH.
  ///
  /// In en, this message translates to:
  /// **'Auto-detect from PATH'**
  String get uiAutoDetectFromPATH;

  /// No description provided for @uiAutoGenerateFailed.
  ///
  /// In en, this message translates to:
  /// **'Auto-generate failed: {error}'**
  String uiAutoGenerateFailed(Object error);

  /// No description provided for @uiAutoGenerateOnSend.
  ///
  /// In en, this message translates to:
  /// **'Auto-generate on send'**
  String get uiAutoGenerateOnSend;

  /// No description provided for @uiAutoGenerateTTS.
  ///
  /// In en, this message translates to:
  /// **'Auto-generate TTS'**
  String get uiAutoGenerateTTS;

  /// No description provided for @uiAutoGenerateTTSAfterImport.
  ///
  /// In en, this message translates to:
  /// **'Auto-generate TTS after import'**
  String get uiAutoGenerateTTSAfterImport;

  /// No description provided for @uiAutoPlayAfterGenerate.
  ///
  /// In en, this message translates to:
  /// **'Auto-play after generate'**
  String get uiAutoPlayAfterGenerate;

  /// No description provided for @uiAutoSyncCueLengthsToAudio.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync cue lengths to audio'**
  String get uiAutoSyncCueLengthsToAudio;

  /// No description provided for @uiAutoSyncLengthToAudio.
  ///
  /// In en, this message translates to:
  /// **'Auto-sync length to audio'**
  String get uiAutoSyncLengthToAudio;

  /// No description provided for @uiBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get uiBack;

  /// No description provided for @uiBackToNovels.
  ///
  /// In en, this message translates to:
  /// **'Back to novels'**
  String get uiBackToNovels;

  /// No description provided for @uiBackToProjects.
  ///
  /// In en, this message translates to:
  /// **'Back to projects'**
  String get uiBackToProjects;

  /// No description provided for @uiBankHasNoCharacters.
  ///
  /// In en, this message translates to:
  /// **'Bank has no characters'**
  String get uiBankHasNoCharacters;

  /// No description provided for @uiBankName.
  ///
  /// In en, this message translates to:
  /// **'Bank name'**
  String get uiBankName;

  /// No description provided for @uiBANKS.
  ///
  /// In en, this message translates to:
  /// **'BANKS'**
  String get uiBANKS;

  /// No description provided for @uiBanksCharactersAndInspector.
  ///
  /// In en, this message translates to:
  /// **'Banks, characters and inspector'**
  String get uiBanksCharactersAndInspector;

  /// No description provided for @uiBaseURL.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get uiBaseURL;

  /// No description provided for @uiBearerTokenXAPIKey.
  ///
  /// In en, this message translates to:
  /// **'Bearer token / X-API-Key'**
  String get uiBearerTokenXAPIKey;

  /// No description provided for @uiBindHost.
  ///
  /// In en, this message translates to:
  /// **'Bind host'**
  String get uiBindHost;

  /// No description provided for @uiBoundTo0000WithNoAPIKeyAnyoneOn.
  ///
  /// In en, this message translates to:
  /// **'Bound to 0.0.0.0 with no API key — anyone on the LAN can call your providers. Set an API key or rebind to 127.0.0.1.'**
  String get uiBoundTo0000WithNoAPIKeyAnyoneOn;

  /// No description provided for @uiBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse…'**
  String get uiBrowse;

  /// No description provided for @uiBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'built-in'**
  String get uiBuiltIn;

  /// No description provided for @uiCACHE.
  ///
  /// In en, this message translates to:
  /// **'CACHE'**
  String get uiCACHE;

  /// No description provided for @uiCacheHighlightColor.
  ///
  /// In en, this message translates to:
  /// **'Cache Highlight Color'**
  String get uiCacheHighlightColor;

  /// No description provided for @uiCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get uiCancel;

  /// No description provided for @uiChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get uiChange;

  /// No description provided for @uiChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get uiChanged;

  /// No description provided for @uiChapterText.
  ///
  /// In en, this message translates to:
  /// **'Chapter text'**
  String get uiChapterText;

  /// No description provided for @uiChapterTitle.
  ///
  /// In en, this message translates to:
  /// **'Chapter title'**
  String get uiChapterTitle;

  /// No description provided for @uiChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get uiChapters;

  /// No description provided for @uiCharacterName.
  ///
  /// In en, this message translates to:
  /// **'Character Name *'**
  String get uiCharacterName;

  /// No description provided for @uiCharacterNotFound.
  ///
  /// In en, this message translates to:
  /// **'Character not found'**
  String get uiCharacterNotFound;

  /// No description provided for @uiCHARACTERS.
  ///
  /// In en, this message translates to:
  /// **'CHARACTERS'**
  String get uiCHARACTERS;

  /// No description provided for @uiCharacters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get uiCharacters;

  /// No description provided for @uiCharactersAreSharedImportingJustAddsThemAsMembersOfThisBank.
  ///
  /// In en, this message translates to:
  /// **'Characters are shared — importing just adds them as members of this bank.'**
  String get uiCharactersAreSharedImportingJustAddsThemAsMembersOfThisBank;

  /// No description provided for @uiChooseExportFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose export folder'**
  String get uiChooseExportFolder;

  /// No description provided for @uiChooseExportFolderForSubtitlesTTSFiles.
  ///
  /// In en, this message translates to:
  /// **'Choose export folder for subtitles + TTS files'**
  String get uiChooseExportFolderForSubtitlesTTSFiles;

  /// No description provided for @uiClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get uiClear;

  /// No description provided for @uiClearAllArchivedAudio.
  ///
  /// In en, this message translates to:
  /// **'Clear All Archived Audio'**
  String get uiClearAllArchivedAudio;

  /// No description provided for @uiClearAllArchivedAudio2.
  ///
  /// In en, this message translates to:
  /// **'Clear all archived audio?'**
  String get uiClearAllArchivedAudio2;

  /// No description provided for @uiClearAllCues.
  ///
  /// In en, this message translates to:
  /// **'Clear all cues'**
  String get uiClearAllCues;

  /// No description provided for @uiClearAllCues2.
  ///
  /// In en, this message translates to:
  /// **'Clear all cues?'**
  String get uiClearAllCues2;

  /// No description provided for @uiClearAudio.
  ///
  /// In en, this message translates to:
  /// **'Clear Audio'**
  String get uiClearAudio;

  /// No description provided for @uiClearFailed.
  ///
  /// In en, this message translates to:
  /// **'Clear failed: {error}'**
  String uiClearFailed(Object error);

  /// No description provided for @uiClearHistoryForThisCharacter.
  ///
  /// In en, this message translates to:
  /// **'Clear history for this character'**
  String get uiClearHistoryForThisCharacter;

  /// No description provided for @uiClear2.
  ///
  /// In en, this message translates to:
  /// **'Clear…'**
  String get uiClear2;

  /// No description provided for @uiClickToSelectAudioFile.
  ///
  /// In en, this message translates to:
  /// **'Click to select audio file'**
  String get uiClickToSelectAudioFile;

  /// No description provided for @uiClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get uiClose;

  /// No description provided for @uiClosePlayer.
  ///
  /// In en, this message translates to:
  /// **'Close player'**
  String get uiClosePlayer;

  /// No description provided for @uiComfort.
  ///
  /// In en, this message translates to:
  /// **'Comfort'**
  String get uiComfort;

  /// No description provided for @uiConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Concurrency'**
  String get uiConcurrency;

  /// No description provided for @uiConcurrency1IsSafestForLocalGPUTTSLeaveRateFieldsBlank.
  ///
  /// In en, this message translates to:
  /// **'Concurrency 1 is safest for local GPU TTS. Leave rate fields blank for unlimited.'**
  String get uiConcurrency1IsSafestForLocalGPUTTSLeaveRateFieldsBlank;

  /// No description provided for @uiConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get uiConfirm;

  /// No description provided for @uiContainerCodecForExportAudioWAVFLACKeepFullQualityMP3Is.
  ///
  /// In en, this message translates to:
  /// **'Container + codec for \"Export Audio\". WAV/FLAC keep full quality; MP3 is smaller.'**
  String get uiContainerCodecForExportAudioWAVFLACKeepFullQualityMP3Is;

  /// No description provided for @uiCopyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get uiCopyPath;

  /// No description provided for @uiCORSOriginAllowlistCSVEmptyDenyAll.
  ///
  /// In en, this message translates to:
  /// **'CORS origin allowlist (CSV, empty = deny all)'**
  String get uiCORSOriginAllowlistCSVEmptyDenyAll;

  /// No description provided for @uiCouldNotUseThatFolder.
  ///
  /// In en, this message translates to:
  /// **'Could not use that folder: {error}'**
  String uiCouldNotUseThatFolder(Object error);

  /// No description provided for @uiCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get uiCreate;

  /// No description provided for @uiCreateAVoiceBankFirst.
  ///
  /// In en, this message translates to:
  /// **'Create a Voice Bank first'**
  String get uiCreateAVoiceBankFirst;

  /// No description provided for @uiCreateCharacter.
  ///
  /// In en, this message translates to:
  /// **'Create Character'**
  String get uiCreateCharacter;

  /// No description provided for @uiCuesWillBeAddedToThisProject.
  ///
  /// In en, this message translates to:
  /// **'Cues will be added to this project.'**
  String get uiCuesWillBeAddedToThisProject;

  /// No description provided for @uiCuesWillBeRemovedGeneratedAudioFilesOnDiskAreKeptBut.
  ///
  /// In en, this message translates to:
  /// **'Cues will be removed. Generated audio files on disk are kept but the references will be gone.'**
  String get uiCuesWillBeRemovedGeneratedAudioFilesOnDiskAreKeptBut;

  /// No description provided for @uiCuesWillBeRemovedGeneratedAudioFilesOnDiskAreKeptFor.
  ///
  /// In en, this message translates to:
  /// **'Cues will be removed. Generated audio files on disk are kept for now.'**
  String get uiCuesWillBeRemovedGeneratedAudioFilesOnDiskAreKeptFor;

  /// No description provided for @uiCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get uiCurrent;

  /// No description provided for @uiCurrentTTSTasks.
  ///
  /// In en, this message translates to:
  /// **'Current TTS Tasks'**
  String get uiCurrentTTSTasks;

  /// No description provided for @uiCustomLocation.
  ///
  /// In en, this message translates to:
  /// **'Custom location'**
  String get uiCustomLocation;

  /// No description provided for @uiCustomVoices.
  ///
  /// In en, this message translates to:
  /// **'Custom Voices'**
  String get uiCustomVoices;

  /// No description provided for @uiDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get uiDark;

  /// No description provided for @uiDataDirectory.
  ///
  /// In en, this message translates to:
  /// **'Data Directory'**
  String get uiDataDirectory;

  /// No description provided for @uiDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get uiDefault;

  /// No description provided for @uiDefaultLocation.
  ///
  /// In en, this message translates to:
  /// **'Default location'**
  String get uiDefaultLocation;

  /// No description provided for @uiDefaultMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Default microphone'**
  String get uiDefaultMicrophone;

  /// No description provided for @uiDefaultModelName.
  ///
  /// In en, this message translates to:
  /// **'Default Model Name'**
  String get uiDefaultModelName;

  /// No description provided for @uiDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get uiDelete;

  /// No description provided for @uiDeleteAudioTrack.
  ///
  /// In en, this message translates to:
  /// **'Delete audio track?'**
  String get uiDeleteAudioTrack;

  /// No description provided for @uiDeleteChapter.
  ///
  /// In en, this message translates to:
  /// **'Delete chapter'**
  String get uiDeleteChapter;

  /// No description provided for @uiDeleteChapter2.
  ///
  /// In en, this message translates to:
  /// **'Delete chapter?'**
  String get uiDeleteChapter2;

  /// No description provided for @uiDeleteClip.
  ///
  /// In en, this message translates to:
  /// **'Delete clip'**
  String get uiDeleteClip;

  /// No description provided for @uiDeleteProvider.
  ///
  /// In en, this message translates to:
  /// **'Delete provider?'**
  String get uiDeleteProvider;

  /// No description provided for @uiDeleteSegment.
  ///
  /// In en, this message translates to:
  /// **'Delete segment'**
  String get uiDeleteSegment;

  /// No description provided for @uiText.
  ///
  /// In en, this message translates to:
  /// **'Deletes every generated take + imported reference audio. Projects, characters, banks are preserved.'**
  String get uiText;

  /// No description provided for @uiDescribeTheVoiceYouWantToCreateThisWillBeUsedTo.
  ///
  /// In en, this message translates to:
  /// **'Describe the voice you want to create. This will be used to generate a new voice.'**
  String get uiDescribeTheVoiceYouWantToCreateThisWillBeUsedTo;

  /// No description provided for @uiDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get uiDescription;

  /// No description provided for @uiDescriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get uiDescriptionOptional;

  /// No description provided for @uiDesignModeRequiresAVoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Design mode requires a Voice Description'**
  String get uiDesignModeRequiresAVoiceDescription;

  /// No description provided for @uiDetectedUsedForWaveformExtractionAndImportedMediaAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Detected. Used for waveform extraction and imported-media analysis.'**
  String get uiDetectedUsedForWaveformExtractionAndImportedMediaAnalysis;

  /// No description provided for @uiDialogue.
  ///
  /// In en, this message translates to:
  /// **'Dialogue'**
  String get uiDialogue;

  /// No description provided for @uiDialogueRules.
  ///
  /// In en, this message translates to:
  /// **'Dialogue Rules'**
  String get uiDialogueRules;

  /// No description provided for @uiDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get uiDone;

  /// No description provided for @uiDropAVoiceHereOrClickAddToTimelineOnASegment.
  ///
  /// In en, this message translates to:
  /// **'Drop a voice here or click \"Add to timeline\" on a segment'**
  String get uiDropAVoiceHereOrClickAddToTimelineOnASegment;

  /// No description provided for @uiDubTimeline.
  ///
  /// In en, this message translates to:
  /// **'Dub Timeline'**
  String get uiDubTimeline;

  /// No description provided for @uiDubVideoWithTTSFromSubtitleCues.
  ///
  /// In en, this message translates to:
  /// **'Dub video with TTS from subtitle cues'**
  String get uiDubVideoWithTTSFromSubtitleCues;

  /// No description provided for @uiDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get uiDuplicate;

  /// No description provided for @uiDuplicateAsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate as Template'**
  String get uiDuplicateAsTemplate;

  /// No description provided for @uiDuplicateProvider.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Provider'**
  String get uiDuplicateProvider;

  /// No description provided for @uiEGHeavyRussianAccentGruffMiddleAgedMale.
  ///
  /// In en, this message translates to:
  /// **'e.g. \"Heavy Russian accent, gruff middle-aged male\"'**
  String get uiEGHeavyRussianAccentGruffMiddleAgedMale;

  /// No description provided for @uiEGSpeakSoftlyAndSlowlyPrependedToTheText.
  ///
  /// In en, this message translates to:
  /// **'e.g. \"Speak softly and slowly\" — prepended to the text'**
  String get uiEGSpeakSoftlyAndSlowlyPrependedToTheText;

  /// No description provided for @uiEGOrSpeakWithExcitement.
  ///
  /// In en, this message translates to:
  /// **'e.g. \"用轻柔的声音说话\" or \"speak with excitement\"'**
  String get uiEGOrSpeakWithExcitement;

  /// No description provided for @uiEGAlloyOrGenshinPaimon.
  ///
  /// In en, this message translates to:
  /// **'e.g. alloy or genshin-paimon'**
  String get uiEGAlloyOrGenshinPaimon;

  /// No description provided for @uiEGClone.
  ///
  /// In en, this message translates to:
  /// **'e.g. clone'**
  String get uiEGClone;

  /// No description provided for @uiEGGenshinPaimon.
  ///
  /// In en, this message translates to:
  /// **'e.g. genshin-paimon'**
  String get uiEGGenshinPaimon;

  /// No description provided for @uiEGMyClonedVoice.
  ///
  /// In en, this message translates to:
  /// **'e.g. My Cloned Voice'**
  String get uiEGMyClonedVoice;

  /// No description provided for @uiEGZhEnJa.
  ///
  /// In en, this message translates to:
  /// **'e.g. zh, en, ja'**
  String get uiEGZhEnJa;

  /// No description provided for @uiEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get uiEdit;

  /// No description provided for @uiEDIT.
  ///
  /// In en, this message translates to:
  /// **'EDIT'**
  String get uiEDIT;

  /// No description provided for @uiEditChapter.
  ///
  /// In en, this message translates to:
  /// **'Edit chapter'**
  String get uiEditChapter;

  /// No description provided for @uiEditCue.
  ///
  /// In en, this message translates to:
  /// **'Edit cue'**
  String get uiEditCue;

  /// No description provided for @uiEditNovelText.
  ///
  /// In en, this message translates to:
  /// **'Edit novel text'**
  String get uiEditNovelText;

  /// No description provided for @uiEditSplitRule.
  ///
  /// In en, this message translates to:
  /// **'Edit Split Rule'**
  String get uiEditSplitRule;

  /// No description provided for @uiEnableAtLeastOneProviderFirstProvidersTab.
  ///
  /// In en, this message translates to:
  /// **'Enable at least one Provider first (Providers tab)'**
  String get uiEnableAtLeastOneProviderFirstProvidersTab;

  /// No description provided for @uiEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get uiEnabled;

  /// No description provided for @uiEncoding.
  ///
  /// In en, this message translates to:
  /// **'Encoding…'**
  String get uiEncoding;

  /// No description provided for @uiEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get uiEnd;

  /// No description provided for @uiEndMmSsMs.
  ///
  /// In en, this message translates to:
  /// **'End (mm:ss.ms)'**
  String get uiEndMmSsMs;

  /// No description provided for @uiEndMustBeGreaterThanStart.
  ///
  /// In en, this message translates to:
  /// **'End must be greater than start'**
  String get uiEndMustBeGreaterThanStart;

  /// No description provided for @uiError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get uiError;

  /// No description provided for @uiError2.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String uiError2(Object error);

  /// No description provided for @uiExecutablePath.
  ///
  /// In en, this message translates to:
  /// **'Executable Path'**
  String get uiExecutablePath;

  /// No description provided for @uiExportAudio.
  ///
  /// In en, this message translates to:
  /// **'Export Audio'**
  String get uiExportAudio;

  /// No description provided for @uiExportVideo.
  ///
  /// In en, this message translates to:
  /// **'Export Video'**
  String get uiExportVideo;

  /// No description provided for @uiExportBook.
  ///
  /// In en, this message translates to:
  /// **'Export Book'**
  String get uiExportBook;

  /// No description provided for @uiExportNovelAudio.
  ///
  /// In en, this message translates to:
  /// **'Export novel audio'**
  String get uiExportNovelAudio;

  /// No description provided for @uiExportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled'**
  String get uiExportCancelled;

  /// No description provided for @uiExportDefaults.
  ///
  /// In en, this message translates to:
  /// **'Export Defaults'**
  String get uiExportDefaults;

  /// No description provided for @uiExportDubbedAudio.
  ///
  /// In en, this message translates to:
  /// **'Export dubbed audio'**
  String get uiExportDubbedAudio;

  /// No description provided for @uiExportDubbedVideo.
  ///
  /// In en, this message translates to:
  /// **'Export dubbed video'**
  String get uiExportDubbedVideo;

  /// No description provided for @uiExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String uiExportFailed(Object error);

  /// No description provided for @uiExportMerged.
  ///
  /// In en, this message translates to:
  /// **'Export Merged'**
  String get uiExportMerged;

  /// No description provided for @uiExportMergedAudio.
  ///
  /// In en, this message translates to:
  /// **'Export merged audio'**
  String get uiExportMergedAudio;

  /// No description provided for @uiExportSubtitlesSingleTTSAudio.
  ///
  /// In en, this message translates to:
  /// **'Export subtitles and individual audio files'**
  String get uiExportSubtitlesSingleTTSAudio;

  /// No description provided for @uiExportSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Export successful'**
  String get uiExportSuccessful;

  /// No description provided for @uiExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get uiExporting;

  /// No description provided for @uiExportingAudio.
  ///
  /// In en, this message translates to:
  /// **'Exporting audio…'**
  String get uiExportingAudio;

  /// No description provided for @uiExportingNovelAudio.
  ///
  /// In en, this message translates to:
  /// **'Exporting novel audio…'**
  String get uiExportingNovelAudio;

  /// No description provided for @uiExportingVideo.
  ///
  /// In en, this message translates to:
  /// **'Exporting video…'**
  String get uiExportingVideo;

  /// No description provided for @uiFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get uiFailed;

  /// No description provided for @uiFailedToDeleteCharacter.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete character: {error}'**
  String uiFailedToDeleteCharacter(Object error);

  /// No description provided for @uiFailedToFetch.
  ///
  /// In en, this message translates to:
  /// **'Failed to fetch: {error}'**
  String uiFailedToFetch(Object error);

  /// No description provided for @uiFailedToSave.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String uiFailedToSave(Object error);

  /// No description provided for @uiFFmpegIsRequiredForExportConfigureItInSettings.
  ///
  /// In en, this message translates to:
  /// **'FFmpeg is required for export - configure it in Settings'**
  String get uiFFmpegIsRequiredForExportConfigureItInSettings;

  /// No description provided for @uiFFmpegIsRequiredForExportConfigureItInSettings2.
  ///
  /// In en, this message translates to:
  /// **'FFmpeg is required for export — configure it in Settings'**
  String get uiFFmpegIsRequiredForExportConfigureItInSettings2;

  /// No description provided for @uiFFmpegNotDetectedWaveformsAndMediaProbingAreSkipped.
  ///
  /// In en, this message translates to:
  /// **'Set up FFmpeg for waveforms and media export.'**
  String get uiFFmpegNotDetectedWaveformsAndMediaProbingAreSkipped;

  /// No description provided for @uiFFmpegUnavailableOnPlatform.
  ///
  /// In en, this message translates to:
  /// **'FFmpeg CLI features are not available on {platform}. Local muxing, trimming, waveform extraction, and video export are disabled.'**
  String uiFFmpegUnavailableOnPlatform(String platform);

  /// No description provided for @uiFFmpegUnavailableWaveformsAndLocalExportsAreDisabled.
  ///
  /// In en, this message translates to:
  /// **'FFmpeg CLI is not available on this platform — waveforms and local audio/video exports are disabled.'**
  String get uiFFmpegUnavailableWaveformsAndLocalExportsAreDisabled;

  /// No description provided for @uiFFmpegRequiredForTrimming.
  ///
  /// In en, this message translates to:
  /// **'FFmpeg required for trimming.'**
  String get uiFFmpegRequiredForTrimming;

  /// No description provided for @uiFFmpegTrimFailed.
  ///
  /// In en, this message translates to:
  /// **'FFmpeg trim failed.'**
  String get uiFFmpegTrimFailed;

  /// No description provided for @uiFilledAutomaticallyWhenYouPickAboveOrTypeManually.
  ///
  /// In en, this message translates to:
  /// **'Filled automatically when you pick above, or type manually'**
  String get uiFilledAutomaticallyWhenYouPickAboveOrTypeManually;

  /// No description provided for @uiFont.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get uiFont;

  /// No description provided for @uiGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get uiGenerate;

  /// No description provided for @uiGenerateAll.
  ///
  /// In en, this message translates to:
  /// **'Generate All'**
  String get uiGenerateAll;

  /// No description provided for @uiGenerateAll2.
  ///
  /// In en, this message translates to:
  /// **'Generate All ({count})'**
  String uiGenerateAll2(Object count);

  /// No description provided for @uiGenerateAllCues.
  ///
  /// In en, this message translates to:
  /// **'Generate all cues'**
  String get uiGenerateAllCues;

  /// No description provided for @uiGenerateBook.
  ///
  /// In en, this message translates to:
  /// **'Generate Book'**
  String get uiGenerateBook;

  /// No description provided for @uiGenerateFullBookCacheBeforeExporting.
  ///
  /// In en, this message translates to:
  /// **'Generate the full book cache before exporting.'**
  String get uiGenerateFullBookCacheBeforeExporting;

  /// No description provided for @uiGenerateAllStopped.
  ///
  /// In en, this message translates to:
  /// **'Generate all stopped: {error}'**
  String uiGenerateAllStopped(Object error);

  /// No description provided for @uiGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get uiGenerated;

  /// No description provided for @uiGeneratedCues.
  ///
  /// In en, this message translates to:
  /// **'Generated {done} cue(s)'**
  String uiGeneratedCues(Object done);

  /// No description provided for @uiGeneratedCuesWithFailures.
  ///
  /// In en, this message translates to:
  /// **'Generated {done} cue(s), {failed} failed'**
  String uiGeneratedCuesWithFailures(Object done, Object failed);

  /// No description provided for @uiGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating…'**
  String get uiGenerating;

  /// No description provided for @uiGENERATION.
  ///
  /// In en, this message translates to:
  /// **'GENERATION'**
  String get uiGENERATION;

  /// No description provided for @uiGPTSoVITSCloneModeNeedsPromptText.
  ///
  /// In en, this message translates to:
  /// **'GPT-SoVITS clone mode needs Prompt Text'**
  String get uiGPTSoVITSCloneModeNeedsPromptText;

  /// No description provided for @uiHealthCheck.
  ///
  /// In en, this message translates to:
  /// **'Health Check'**
  String get uiHealthCheck;

  /// No description provided for @uiHealthCheckResults.
  ///
  /// In en, this message translates to:
  /// **'Health Check Results'**
  String get uiHealthCheckResults;

  /// No description provided for @uiHexColor.
  ///
  /// In en, this message translates to:
  /// **'Hex color'**
  String get uiHexColor;

  /// No description provided for @uiHttpsExampleComHttpLocalhost3000.
  ///
  /// In en, this message translates to:
  /// **'https://example.com, http://localhost:3000'**
  String get uiHttpsExampleComHttpLocalhost3000;

  /// No description provided for @uiIUnderstandThisCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'I understand this cannot be undone.'**
  String get uiIUnderstandThisCannotBeUndone;

  /// No description provided for @uiImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get uiImport;

  /// No description provided for @uiImportCues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Import 1 cue?} other{Import {count} cues?}}'**
  String uiImportCues(num count);

  /// No description provided for @uiImportAVideoOntoTheV1TrackFromTheTimeline.
  ///
  /// In en, this message translates to:
  /// **'Import a video onto the V1 track from the timeline.'**
  String get uiImportAVideoOntoTheV1TrackFromTheTimeline;

  /// No description provided for @uiImportAll.
  ///
  /// In en, this message translates to:
  /// **'Import All'**
  String get uiImportAll;

  /// No description provided for @uiImportAudio.
  ///
  /// In en, this message translates to:
  /// **'Import Audio'**
  String get uiImportAudio;

  /// No description provided for @uiImportFolder.
  ///
  /// In en, this message translates to:
  /// **'Import folder'**
  String get uiImportFolder;

  /// No description provided for @uiImportFromAnotherBank.
  ///
  /// In en, this message translates to:
  /// **'Import from another bank'**
  String get uiImportFromAnotherBank;

  /// No description provided for @uiImportFromAudioLibrary.
  ///
  /// In en, this message translates to:
  /// **'Import from Audio Library'**
  String get uiImportFromAudioLibrary;

  /// No description provided for @uiImportOrAddAChapterToEditNovelText.
  ///
  /// In en, this message translates to:
  /// **'Import or add a chapter to edit novel text.'**
  String get uiImportOrAddAChapterToEditNovelText;

  /// No description provided for @uiImportSFXFromFile.
  ///
  /// In en, this message translates to:
  /// **'Import SFX from file'**
  String get uiImportSFXFromFile;

  /// No description provided for @uiImportThisCharacter.
  ///
  /// In en, this message translates to:
  /// **'Import this character'**
  String get uiImportThisCharacter;

  /// No description provided for @uiImportTXTFiles.
  ///
  /// In en, this message translates to:
  /// **'Import TXT files'**
  String get uiImportTXTFiles;

  /// No description provided for @uiImportTXTFilesImportAFolderOrAddAChapter.
  ///
  /// In en, this message translates to:
  /// **'Import TXT files, import a folder, or add a chapter.'**
  String get uiImportTXTFilesImportAFolderOrAddAChapter;

  /// No description provided for @uiImportVideo.
  ///
  /// In en, this message translates to:
  /// **'Import Video'**
  String get uiImportVideo;

  /// No description provided for @uiImported.
  ///
  /// In en, this message translates to:
  /// **'Imported \"{name}\"'**
  String uiImported(Object name);

  /// No description provided for @uiImportedCharacterS.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} character(s)'**
  String uiImportedCharacterS(Object count);

  /// No description provided for @uiImportedCues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 cue} other{Imported {count} cues}}'**
  String uiImportedCues(num count);

  /// No description provided for @uiInputDevice.
  ///
  /// In en, this message translates to:
  /// **'Input device'**
  String get uiInputDevice;

  /// No description provided for @uiInstructText.
  ///
  /// In en, this message translates to:
  /// **'Instruct Text *'**
  String get uiInstructText;

  /// No description provided for @uiInvalidRegex.
  ///
  /// In en, this message translates to:
  /// **'Invalid regex: {error}'**
  String uiInvalidRegex(Object error);

  /// No description provided for @uiLanguageCode.
  ///
  /// In en, this message translates to:
  /// **'Language Code'**
  String get uiLanguageCode;

  /// No description provided for @uiLeaveBlankToAutoDetectEGCFfmpegBinFfmpegExe.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to auto-detect (e.g. C:\\ffmpeg\\bin\\ffmpeg.exe)'**
  String get uiLeaveBlankToAutoDetectEGCFfmpegBinFfmpegExe;

  /// No description provided for @uiLeaveBlankToAutoDetectMacOsFfmpeg.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to auto-detect (e.g. /opt/homebrew/bin/ffmpeg)'**
  String get uiLeaveBlankToAutoDetectMacOsFfmpeg;

  /// No description provided for @uiLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get uiLine;

  /// No description provided for @uiLines.
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get uiLines;

  /// No description provided for @uiLoadingModels.
  ///
  /// In en, this message translates to:
  /// **'Loading models...'**
  String get uiLoadingModels;

  /// No description provided for @uiLoadingRegisteredVoices.
  ///
  /// In en, this message translates to:
  /// **'Loading registered voices...'**
  String get uiLoadingRegisteredVoices;

  /// No description provided for @uiLoadingServerProfiles.
  ///
  /// In en, this message translates to:
  /// **'Loading server profiles...'**
  String get uiLoadingServerProfiles;

  /// No description provided for @uiLoadingVoices.
  ///
  /// In en, this message translates to:
  /// **'Loading voices...'**
  String get uiLoadingVoices;

  /// No description provided for @uiManageRules.
  ///
  /// In en, this message translates to:
  /// **'Manage rules'**
  String get uiManageRules;

  /// No description provided for @uiMergingAudio.
  ///
  /// In en, this message translates to:
  /// **'Merging audio...'**
  String get uiMergingAudio;

  /// No description provided for @uiMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get uiMode;

  /// No description provided for @uiModelName.
  ///
  /// In en, this message translates to:
  /// **'Model Name'**
  String get uiModelName;

  /// No description provided for @uiMultiCharacterConversations.
  ///
  /// In en, this message translates to:
  /// **'Multi-character conversations'**
  String get uiMultiCharacterConversations;

  /// No description provided for @uiName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get uiName;

  /// No description provided for @uiNameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get uiNameIsRequired;

  /// No description provided for @uiNarrator.
  ///
  /// In en, this message translates to:
  /// **'Narrator'**
  String get uiNarrator;

  /// No description provided for @uiNaturalLanguageVoiceDescriptionAtSynthesisTimeThisIsSentToThe.
  ///
  /// In en, this message translates to:
  /// **'Natural-language voice description. At synthesis time this is sent to the provider.'**
  String get uiNaturalLanguageVoiceDescriptionAtSynthesisTimeThisIsSentToThe;

  /// No description provided for @uiNaturalLanguageVoiceDescriptionAtSynthesisTimePrependItToTheText.
  ///
  /// In en, this message translates to:
  /// **'Natural-language voice description. At synthesis time, prepend it to the text in parentheses — e.g.\n(A young woman, gentle and sweet voice)'**
  String get uiNaturalLanguageVoiceDescriptionAtSynthesisTimePrependItToTheText;

  /// No description provided for @uiNewBank.
  ///
  /// In en, this message translates to:
  /// **'New Bank'**
  String get uiNewBank;

  /// No description provided for @uiNewCharacter.
  ///
  /// In en, this message translates to:
  /// **'New Character'**
  String get uiNewCharacter;

  /// No description provided for @uiNewCharacterAddedToThisBank.
  ///
  /// In en, this message translates to:
  /// **'New Character (added to this bank)'**
  String get uiNewCharacterAddedToThisBank;

  /// No description provided for @uiNewDialogTTSProject.
  ///
  /// In en, this message translates to:
  /// **'New Dialog TTS Project'**
  String get uiNewDialogTTSProject;

  /// No description provided for @uiNewName.
  ///
  /// In en, this message translates to:
  /// **'New name'**
  String get uiNewName;

  /// No description provided for @uiNewNovel.
  ///
  /// In en, this message translates to:
  /// **'New Novel'**
  String get uiNewNovel;

  /// No description provided for @uiNewPhaseTTSProject.
  ///
  /// In en, this message translates to:
  /// **'New Phase TTS Project'**
  String get uiNewPhaseTTSProject;

  /// No description provided for @uiNewProject.
  ///
  /// In en, this message translates to:
  /// **'New Project'**
  String get uiNewProject;

  /// No description provided for @uiNewSplitRule.
  ///
  /// In en, this message translates to:
  /// **'New Split Rule'**
  String get uiNewSplitRule;

  /// No description provided for @uiNewVideoDubProject.
  ///
  /// In en, this message translates to:
  /// **'New Video Dub Project'**
  String get uiNewVideoDubProject;

  /// No description provided for @uiNewVoiceBank.
  ///
  /// In en, this message translates to:
  /// **'New Voice Bank'**
  String get uiNewVoiceBank;

  /// No description provided for @uiNewVoiceCharacter.
  ///
  /// In en, this message translates to:
  /// **'New Voice Character'**
  String get uiNewVoiceCharacter;

  /// No description provided for @uiNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get uiNextChapter;

  /// No description provided for @uiNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get uiNextPage;

  /// No description provided for @uiNextVoice.
  ///
  /// In en, this message translates to:
  /// **'Next voice'**
  String get uiNextVoice;

  /// No description provided for @uiNoAPIRequestsLoggedYet.
  ///
  /// In en, this message translates to:
  /// **'No API requests logged yet.'**
  String get uiNoAPIRequestsLoggedYet;

  /// No description provided for @uiNoAudioTracksYet.
  ///
  /// In en, this message translates to:
  /// **'No audio tracks yet'**
  String get uiNoAudioTracksYet;

  /// No description provided for @uiNoBanksYet.
  ///
  /// In en, this message translates to:
  /// **'No banks yet'**
  String get uiNoBanksYet;

  /// No description provided for @uiNoCharactersInThisBankYet.
  ///
  /// In en, this message translates to:
  /// **'No characters in this bank yet'**
  String get uiNoCharactersInThisBankYet;

  /// No description provided for @uiNoCuesFoundInFile.
  ///
  /// In en, this message translates to:
  /// **'No cues found in file'**
  String get uiNoCuesFoundInFile;

  /// No description provided for @uiNoCuesToGenerateAssignVoiceFirst.
  ///
  /// In en, this message translates to:
  /// **'No cues to generate — assign a voice first'**
  String get uiNoCuesToGenerateAssignVoiceFirst;

  /// No description provided for @uiNoCuesYetImportAnSRTLRCFileOrAddOneManually.
  ///
  /// In en, this message translates to:
  /// **'No cues yet.\nImport SRT, VTT, LRC or TXT, or add a cue manually.'**
  String get uiNoCuesYetImportAnSRTLRCFileOrAddOneManually;

  /// No description provided for @uiNoDialogProjectsYet.
  ///
  /// In en, this message translates to:
  /// **'No dialog projects yet'**
  String get uiNoDialogProjectsYet;

  /// No description provided for @uiNoGeneratedSegmentsToMerge.
  ///
  /// In en, this message translates to:
  /// **'No generated segments to merge.'**
  String get uiNoGeneratedSegmentsToMerge;

  /// No description provided for @uiNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get uiNoMatches;

  /// No description provided for @uiNoModelsOrVoicesYetUseFetchAllOrAddManually.
  ///
  /// In en, this message translates to:
  /// **'No models or voices yet. Use \"Fetch All\" or add manually.'**
  String get uiNoModelsOrVoicesYetUseFetchAllOrAddManually;

  /// No description provided for @uiNoReadableSegmentsToExport.
  ///
  /// In en, this message translates to:
  /// **'No readable segments to export.'**
  String get uiNoReadableSegmentsToExport;

  /// No description provided for @uiNoPerSentenceStyleControls.
  ///
  /// In en, this message translates to:
  /// **'No per-sentence style controls'**
  String get uiNoPerSentenceStyleControls;

  /// No description provided for @uiNoProjectsYet.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get uiNoProjectsYet;

  /// No description provided for @uiNoProvidersAvailable.
  ///
  /// In en, this message translates to:
  /// **'No providers available'**
  String get uiNoProvidersAvailable;

  /// No description provided for @uiNoProvidersYet.
  ///
  /// In en, this message translates to:
  /// **'No providers yet'**
  String get uiNoProvidersYet;

  /// No description provided for @uiNoRule.
  ///
  /// In en, this message translates to:
  /// **'No rule'**
  String get uiNoRule;

  /// No description provided for @uiNoRules.
  ///
  /// In en, this message translates to:
  /// **'No rules'**
  String get uiNoRules;

  /// No description provided for @uiNoTTSModelsFoundGoToProvidersFetchAllToCacheAvailable.
  ///
  /// In en, this message translates to:
  /// **'No TTS models found. Go to Providers → Fetch All to cache available models.'**
  String get uiNoTTSModelsFoundGoToProvidersFetchAllToCacheAvailable;

  /// No description provided for @uiNoUnfinishedTTSTasksRightNow.
  ///
  /// In en, this message translates to:
  /// **'No unfinished TTS tasks right now.'**
  String get uiNoUnfinishedTTSTasksRightNow;

  /// No description provided for @uiNoVideoDubProjectsYet.
  ///
  /// In en, this message translates to:
  /// **'No video dub projects yet'**
  String get uiNoVideoDubProjectsYet;

  /// No description provided for @uiNoVideoLoaded.
  ///
  /// In en, this message translates to:
  /// **'No video loaded'**
  String get uiNoVideoLoaded;

  /// No description provided for @uiNoVoicesInThisBankAddVoicesInVoiceBank.
  ///
  /// In en, this message translates to:
  /// **'No voices in this bank. Add voices in Voice Bank.'**
  String get uiNoVoicesInThisBankAddVoicesInVoiceBank;

  /// No description provided for @uiNoVoicesYetUseFetchToGetAvailableVoices.
  ///
  /// In en, this message translates to:
  /// **'No voices yet. Use \"Fetch\" to get available voices.'**
  String get uiNoVoicesYetUseFetchToGetAvailableVoices;

  /// No description provided for @uiNoneUploadManually.
  ///
  /// In en, this message translates to:
  /// **'None (upload manually)'**
  String get uiNoneUploadManually;

  /// No description provided for @uiNoneUseUploadedAudioOnly.
  ///
  /// In en, this message translates to:
  /// **'None (use uploaded audio only)'**
  String get uiNoneUseUploadedAudioOnly;

  /// No description provided for @uiNotFoundInstallFfmpegOrSetAPathBelowTheAppWorks.
  ///
  /// In en, this message translates to:
  /// **'Not found. Install ffmpeg (or set a path below) — the app works without it, but waveforms and media probing will be skipped.'**
  String get uiNotFoundInstallFfmpegOrSetAPathBelowTheAppWorks;

  /// No description provided for @uiNothingToExportNoGeneratedTTSA3AudioOrUnmutedV1.
  ///
  /// In en, this message translates to:
  /// **'Nothing to export — no generated TTS, A3 audio, or unmuted V1'**
  String get uiNothingToExportNoGeneratedTTSA3AudioOrUnmutedV1;

  /// No description provided for @uiNovelLongFormNarration.
  ///
  /// In en, this message translates to:
  /// **'Novel & long-form narration'**
  String get uiNovelLongFormNarration;

  /// No description provided for @uiNovelCacheCompleted.
  ///
  /// In en, this message translates to:
  /// **'Novel cache completed.'**
  String get uiNovelCacheCompleted;

  /// No description provided for @uiNovelCacheCompletedWithFailures.
  ///
  /// In en, this message translates to:
  /// **'Novel cache completed with {failed} failed segment(s).'**
  String uiNovelCacheCompletedWithFailures(Object failed);

  /// No description provided for @uiNovelCacheOverwritten.
  ///
  /// In en, this message translates to:
  /// **'Novel cache overwritten.'**
  String get uiNovelCacheOverwritten;

  /// No description provided for @uiOK.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get uiOK;

  /// No description provided for @uiOnlyPending.
  ///
  /// In en, this message translates to:
  /// **'Only pending'**
  String get uiOnlyPending;

  /// No description provided for @uiOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get uiOpenFolder;

  /// No description provided for @uiOutputSpeakerNameOptional.
  ///
  /// In en, this message translates to:
  /// **'Output Speaker Name (optional)'**
  String get uiOutputSpeakerNameOptional;

  /// No description provided for @uiOverwriteWhileReading.
  ///
  /// In en, this message translates to:
  /// **'Overwrite while reading'**
  String get uiOverwriteWhileReading;

  /// No description provided for @uiPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get uiPaper;

  /// No description provided for @uiParseFailed.
  ///
  /// In en, this message translates to:
  /// **'Parse failed: {error}'**
  String uiParseFailed(Object error);

  /// No description provided for @uiPasteYourNovelTextHereEachParagraphBecomesATTSSegment.
  ///
  /// In en, this message translates to:
  /// **'Paste your novel text here...\n\nEach paragraph becomes a TTS segment.'**
  String get uiPasteYourNovelTextHereEachParagraphBecomesATTSSegment;

  /// No description provided for @uiPasteYourNovelTextHereUseAutoSplitToBreakItInto.
  ///
  /// In en, this message translates to:
  /// **'Paste your novel text here...\n\nUse Auto Split to break it into TTS segments.'**
  String get uiPasteYourNovelTextHereUseAutoSplitToBreakItInto;

  /// No description provided for @uiPatternIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Pattern is required'**
  String get uiPatternIsRequired;

  /// No description provided for @uiPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get uiPending;

  /// No description provided for @uiPickAClipCollectedInTheApp.
  ///
  /// In en, this message translates to:
  /// **'Pick a clip collected in the app'**
  String get uiPickAClipCollectedInTheApp;

  /// No description provided for @uiPickAnAudioFileFromDisk.
  ///
  /// In en, this message translates to:
  /// **'Pick an audio file from disk'**
  String get uiPickAnAudioFileFromDisk;

  /// No description provided for @uiPickAudio.
  ///
  /// In en, this message translates to:
  /// **'Pick audio'**
  String get uiPickAudio;

  /// No description provided for @uiPlayAllGeneratedAudio.
  ///
  /// In en, this message translates to:
  /// **'Play all generated audio'**
  String get uiPlayAllGeneratedAudio;

  /// No description provided for @uiPlayFromHere.
  ///
  /// In en, this message translates to:
  /// **'Play from here'**
  String get uiPlayFromHere;

  /// No description provided for @uiPLAYBACK.
  ///
  /// In en, this message translates to:
  /// **'PLAYBACK'**
  String get uiPLAYBACK;

  /// No description provided for @uiPlaysTheNewLineOnceItFinishes.
  ///
  /// In en, this message translates to:
  /// **'Plays the new line once it finishes'**
  String get uiPlaysTheNewLineOnceItFinishes;

  /// No description provided for @uiPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get uiPort;

  /// No description provided for @uiPortableNextToExecutable.
  ///
  /// In en, this message translates to:
  /// **'Portable (next to executable)'**
  String get uiPortableNextToExecutable;

  /// No description provided for @uiPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get uiPreview;

  /// No description provided for @uiPreviousChapter.
  ///
  /// In en, this message translates to:
  /// **'Previous chapter'**
  String get uiPreviousChapter;

  /// No description provided for @uiPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get uiPreviousPage;

  /// No description provided for @uiPreviousVoice.
  ///
  /// In en, this message translates to:
  /// **'Previous voice'**
  String get uiPreviousVoice;

  /// No description provided for @uiProbing.
  ///
  /// In en, this message translates to:
  /// **'Probing…'**
  String get uiProbing;

  /// No description provided for @uiProjectName.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get uiProjectName;

  /// No description provided for @uiProjectSettings.
  ///
  /// In en, this message translates to:
  /// **'Project Settings'**
  String get uiProjectSettings;

  /// No description provided for @uiPromptLanguage.
  ///
  /// In en, this message translates to:
  /// **'Prompt Language'**
  String get uiPromptLanguage;

  /// No description provided for @uiPromptTextSpokenInRefAudio.
  ///
  /// In en, this message translates to:
  /// **'Prompt Text (spoken in ref audio)'**
  String get uiPromptTextSpokenInRefAudio;

  /// No description provided for @uiPromptTextSpokenInRefAudio2.
  ///
  /// In en, this message translates to:
  /// **'Prompt Text (spoken in ref audio) *'**
  String get uiPromptTextSpokenInRefAudio2;

  /// No description provided for @uiProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get uiProvider;

  /// No description provided for @uiProviderNotFoundForThisCharacter.
  ///
  /// In en, this message translates to:
  /// **'Provider not found for this character'**
  String get uiProviderNotFoundForThisCharacter;

  /// No description provided for @uiQueueRateLimits.
  ///
  /// In en, this message translates to:
  /// **'Queue & Rate Limits'**
  String get uiQueueRateLimits;

  /// No description provided for @uiQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get uiQueued;

  /// No description provided for @uiQUICKTEST.
  ///
  /// In en, this message translates to:
  /// **'QUICK TEST'**
  String get uiQUICKTEST;

  /// No description provided for @uiRateLimitReqMinIP0Off.
  ///
  /// In en, this message translates to:
  /// **'Rate limit (req/min/IP, 0 = off)'**
  String get uiRateLimitReqMinIP0Off;

  /// No description provided for @uiReCheck.
  ///
  /// In en, this message translates to:
  /// **'Re-check'**
  String get uiReCheck;

  /// No description provided for @uiReRecord.
  ///
  /// In en, this message translates to:
  /// **'Re-record'**
  String get uiReRecord;

  /// No description provided for @uiReaderAppearance.
  ///
  /// In en, this message translates to:
  /// **'Reader appearance'**
  String get uiReaderAppearance;

  /// No description provided for @uiReaderAppearance2.
  ///
  /// In en, this message translates to:
  /// **'Reader Appearance'**
  String get uiReaderAppearance2;

  /// No description provided for @uiRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get uiRecent;

  /// No description provided for @uiRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get uiRecord;

  /// No description provided for @uiRecordAudio.
  ///
  /// In en, this message translates to:
  /// **'Record Audio'**
  String get uiRecordAudio;

  /// No description provided for @uiRecordExternalAPIRequestMetadataInThisPanelRequestBodiesAndAuth.
  ///
  /// In en, this message translates to:
  /// **'Record external API request metadata in this panel. Request bodies and auth headers are not stored.'**
  String get uiRecordExternalAPIRequestMetadataInThisPanelRequestBodiesAndAuth;

  /// No description provided for @uiRecordingFailed.
  ///
  /// In en, this message translates to:
  /// **'Recording failed: {error}'**
  String uiRecordingFailed(Object error);

  /// No description provided for @uiREFERENCEAUDIO.
  ///
  /// In en, this message translates to:
  /// **'REFERENCE AUDIO'**
  String get uiREFERENCEAUDIO;

  /// No description provided for @uiReferenceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Reference Language'**
  String get uiReferenceLanguage;

  /// No description provided for @uiReferenceText.
  ///
  /// In en, this message translates to:
  /// **'Reference Text'**
  String get uiReferenceText;

  /// No description provided for @uiReferenceTranscript.
  ///
  /// In en, this message translates to:
  /// **'Reference Transcript'**
  String get uiReferenceTranscript;

  /// No description provided for @uiRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get uiRegenerate;

  /// No description provided for @uiRegenerateAll.
  ///
  /// In en, this message translates to:
  /// **'Regenerate all'**
  String get uiRegenerateAll;

  /// No description provided for @uiRegexPattern.
  ///
  /// In en, this message translates to:
  /// **'Regex pattern'**
  String get uiRegexPattern;

  /// No description provided for @uiRegisteredVoice.
  ///
  /// In en, this message translates to:
  /// **'Registered Voice'**
  String get uiRegisteredVoice;

  /// No description provided for @uiRemoveFromBank.
  ///
  /// In en, this message translates to:
  /// **'Remove from bank'**
  String get uiRemoveFromBank;

  /// No description provided for @uiRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get uiRename;

  /// No description provided for @uiRenameVoiceBank.
  ///
  /// In en, this message translates to:
  /// **'Rename Voice Bank'**
  String get uiRenameVoiceBank;

  /// No description provided for @uiReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get uiReplace;

  /// No description provided for @uiReplaceOriginal.
  ///
  /// In en, this message translates to:
  /// **'Replace original'**
  String get uiReplaceOriginal;

  /// No description provided for @uiRequestsDay.
  ///
  /// In en, this message translates to:
  /// **'Requests / day'**
  String get uiRequestsDay;

  /// No description provided for @uiRequestsMin.
  ///
  /// In en, this message translates to:
  /// **'Requests / min'**
  String get uiRequestsMin;

  /// No description provided for @uiReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get uiReset;

  /// No description provided for @uiRunAutoSplitToCreateSegments.
  ///
  /// In en, this message translates to:
  /// **'Run Auto Split to create segments'**
  String get uiRunAutoSplitToCreateSegments;

  /// No description provided for @uiRunGenerateAllImmediatelyCuesWithoutAVoiceAreSkipped.
  ///
  /// In en, this message translates to:
  /// **'Only generate the imported cues, using the selected voice.'**
  String get uiRunGenerateAllImmediatelyCuesWithoutAVoiceAreSkipped;

  /// No description provided for @uiRunTTSForThisCueImmediatelyAfterSavingNeedsAVoiceIn.
  ///
  /// In en, this message translates to:
  /// **'Run TTS for this cue immediately after saving. Needs a voice in the bank.'**
  String get uiRunTTSForThisCueImmediatelyAfterSavingNeedsAVoiceIn;

  /// No description provided for @uiRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get uiRunning;

  /// No description provided for @uiRunningOn.
  ///
  /// In en, this message translates to:
  /// **'Running on {address}'**
  String uiRunningOn(Object address);

  /// No description provided for @uiSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get uiSave;

  /// No description provided for @uiSaveExit.
  ///
  /// In en, this message translates to:
  /// **'Save & Exit'**
  String get uiSaveExit;

  /// No description provided for @uiSaveLeave.
  ///
  /// In en, this message translates to:
  /// **'Save & Leave'**
  String get uiSaveLeave;

  /// No description provided for @uiSaveRestart.
  ///
  /// In en, this message translates to:
  /// **'Save & restart'**
  String get uiSaveRestart;

  /// No description provided for @uiSaveAsNew.
  ///
  /// In en, this message translates to:
  /// **'Save as new'**
  String get uiSaveAsNew;

  /// No description provided for @uiSaveAsVoiceAsset.
  ///
  /// In en, this message translates to:
  /// **'Save as Voice Asset'**
  String get uiSaveAsVoiceAsset;

  /// No description provided for @uiSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get uiSaveChanges;

  /// No description provided for @uiSaveSegment.
  ///
  /// In en, this message translates to:
  /// **'Save segment'**
  String get uiSaveSegment;

  /// No description provided for @uiSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get uiSaved;

  /// No description provided for @uiSavedToVoiceAssets.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\" to Voice Assets'**
  String uiSavedToVoiceAssets(Object name);

  /// No description provided for @uiScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Scan failed: {error}'**
  String uiScanFailed(Object error);

  /// No description provided for @uiScanNow.
  ///
  /// In en, this message translates to:
  /// **'Scan Now'**
  String get uiScanNow;

  /// No description provided for @uiScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get uiScanning;

  /// No description provided for @uiSCRIPT.
  ///
  /// In en, this message translates to:
  /// **'SCRIPT'**
  String get uiSCRIPT;

  /// No description provided for @uiSearchCharacters.
  ///
  /// In en, this message translates to:
  /// **'Search characters...'**
  String get uiSearchCharacters;

  /// No description provided for @uiSearchProjects.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get uiSearchProjects;

  /// No description provided for @projectOrder.
  ///
  /// In en, this message translates to:
  /// **'Sort projects'**
  String get projectOrder;

  /// No description provided for @projectRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get projectRecent;

  /// No description provided for @projectOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest update first'**
  String get projectOldest;

  /// No description provided for @projectAscending.
  ///
  /// In en, this message translates to:
  /// **'Name, A to Z'**
  String get projectAscending;

  /// No description provided for @projectDescending.
  ///
  /// In en, this message translates to:
  /// **'Name, Z to A'**
  String get projectDescending;

  /// No description provided for @projectCards.
  ///
  /// In en, this message translates to:
  /// **'Show cards'**
  String get projectCards;

  /// No description provided for @projectList.
  ///
  /// In en, this message translates to:
  /// **'Show compact list'**
  String get projectList;

  /// No description provided for @projectSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search names and previews. Press Enter to open the first result.'**
  String get projectSearchHint;

  /// No description provided for @projectMatches.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total}'**
  String projectMatches(int shown, int total);

  /// No description provided for @uiSearchVoices.
  ///
  /// In en, this message translates to:
  /// **'Search voices'**
  String get uiSearchVoices;

  /// No description provided for @uiSearch.
  ///
  /// In en, this message translates to:
  /// **'Search…'**
  String get uiSearch;

  /// No description provided for @uiSEGMENTS.
  ///
  /// In en, this message translates to:
  /// **'SEGMENTS'**
  String get uiSEGMENTS;

  /// No description provided for @uiSelectABankAndCharacterToEdit.
  ///
  /// In en, this message translates to:
  /// **'Select a bank and character to edit'**
  String get uiSelectABankAndCharacterToEdit;

  /// No description provided for @uiSelectACharacterToEdit.
  ///
  /// In en, this message translates to:
  /// **'Select a character to edit'**
  String get uiSelectACharacterToEdit;

  /// No description provided for @uiSelectACharacterToQuickTest.
  ///
  /// In en, this message translates to:
  /// **'Select a character to quick-test'**
  String get uiSelectACharacterToQuickTest;

  /// No description provided for @uiSelectATrack.
  ///
  /// In en, this message translates to:
  /// **'Select a track'**
  String get uiSelectATrack;

  /// No description provided for @uiSelectAVoxCPM2Mode.
  ///
  /// In en, this message translates to:
  /// **'Select a VoxCPM2 mode'**
  String get uiSelectAVoxCPM2Mode;

  /// No description provided for @uiSelectFromVoiceAssets.
  ///
  /// In en, this message translates to:
  /// **'Select from Voice Assets'**
  String get uiSelectFromVoiceAssets;

  /// No description provided for @uiSelectModel.
  ///
  /// In en, this message translates to:
  /// **'Select Model'**
  String get uiSelectModel;

  /// No description provided for @uiSelectOrAddAProvider.
  ///
  /// In en, this message translates to:
  /// **'Select or add a provider'**
  String get uiSelectOrAddAProvider;

  /// No description provided for @uiSelectOrCreateAVoiceBank.
  ///
  /// In en, this message translates to:
  /// **'Select or create a Voice Bank'**
  String get uiSelectOrCreateAVoiceBank;

  /// No description provided for @uiSelectOrEnterAGPTSoVITSSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Select or enter a GPT-SoVITS speaker'**
  String get uiSelectOrEnterAGPTSoVITSSpeaker;

  /// No description provided for @uiSelectSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Select Speaker'**
  String get uiSelectSpeaker;

  /// No description provided for @uiSelectVoice.
  ///
  /// In en, this message translates to:
  /// **'Select Voice'**
  String get uiSelectVoice;

  /// No description provided for @uiDontSave.
  ///
  /// In en, this message translates to:
  /// **'Don\'\'t save'**
  String get uiDontSave;

  /// No description provided for @uiSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Send failed: {error}'**
  String uiSendFailed(Object error);

  /// No description provided for @uiSentenceVoice.
  ///
  /// In en, this message translates to:
  /// **'Sentence Voice'**
  String get uiSentenceVoice;

  /// No description provided for @uiServerProfile.
  ///
  /// In en, this message translates to:
  /// **'Server Profile'**
  String get uiServerProfile;

  /// No description provided for @uiSETTINGS.
  ///
  /// In en, this message translates to:
  /// **'SETTINGS'**
  String get uiSETTINGS;

  /// No description provided for @uiSingleAudioTracksForVoiceCloning.
  ///
  /// In en, this message translates to:
  /// **'Single audio tracks for voice cloning'**
  String get uiSingleAudioTracksForVoiceCloning;

  /// No description provided for @uiSkipPunctuationOnlyText.
  ///
  /// In en, this message translates to:
  /// **'Skip punctuation-only text'**
  String get uiSkipPunctuationOnlyText;

  /// No description provided for @uiSlice.
  ///
  /// In en, this message translates to:
  /// **'Slice'**
  String get uiSlice;

  /// No description provided for @uiSliceAfterPunctuation.
  ///
  /// In en, this message translates to:
  /// **'Slice after punctuation'**
  String get uiSliceAfterPunctuation;

  /// No description provided for @uiSourceBank.
  ///
  /// In en, this message translates to:
  /// **'Source Bank'**
  String get uiSourceBank;

  /// No description provided for @uiSourceVideoMissingOnDisk.
  ///
  /// In en, this message translates to:
  /// **'Source video missing on disk'**
  String get uiSourceVideoMissingOnDisk;

  /// No description provided for @uiSpaceEnterPToPlayOrStop.
  ///
  /// In en, this message translates to:
  /// **'Space / Enter / P to play or stop'**
  String get uiSpaceEnterPToPlayOrStop;

  /// No description provided for @uiSpeakerVoiceID.
  ///
  /// In en, this message translates to:
  /// **'Speaker / Voice ID *'**
  String get uiSpeakerVoiceID;

  /// No description provided for @uiSpeed10Normal.
  ///
  /// In en, this message translates to:
  /// **'Speed (1.0 = normal)'**
  String get uiSpeed10Normal;

  /// No description provided for @uiSplitAtBlankLines.
  ///
  /// In en, this message translates to:
  /// **'Split at blank lines'**
  String get uiSplitAtBlankLines;

  /// No description provided for @uiSplitAtRegexMatch.
  ///
  /// In en, this message translates to:
  /// **'Split at regex match'**
  String get uiSplitAtRegexMatch;

  /// No description provided for @uiSplitRules.
  ///
  /// In en, this message translates to:
  /// **'Split Rules'**
  String get uiSplitRules;

  /// No description provided for @splitRuleNewlineName.
  ///
  /// In en, this message translates to:
  /// **'By paragraph (blank line)'**
  String get splitRuleNewlineName;

  /// No description provided for @splitRuleSentenceName.
  ///
  /// In en, this message translates to:
  /// **'By sentence punctuation (Chinese / English)'**
  String get splitRuleSentenceName;

  /// No description provided for @splitRuleQuotesName.
  ///
  /// In en, this message translates to:
  /// **'By closing quote (Chinese / English)'**
  String get splitRuleQuotesName;

  /// No description provided for @uiStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get uiStart;

  /// No description provided for @uiStartMmSsMs.
  ///
  /// In en, this message translates to:
  /// **'Start (mm:ss.ms)'**
  String get uiStartMmSsMs;

  /// No description provided for @uiSTATS.
  ///
  /// In en, this message translates to:
  /// **'STATS'**
  String get uiSTATS;

  /// No description provided for @uiStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get uiStopped;

  /// No description provided for @uiStyleDirection.
  ///
  /// In en, this message translates to:
  /// **'Style / direction'**
  String get uiStyleDirection;

  /// No description provided for @uiStyleInstruction.
  ///
  /// In en, this message translates to:
  /// **'Style Instruction'**
  String get uiStyleInstruction;

  /// No description provided for @uiStyleInstructionOptional.
  ///
  /// In en, this message translates to:
  /// **'Style Instruction (optional)'**
  String get uiStyleInstructionOptional;

  /// No description provided for @uiSubtitleText.
  ///
  /// In en, this message translates to:
  /// **'Subtitle text'**
  String get uiSubtitleText;

  /// No description provided for @uiSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get uiSubtitles;

  /// No description provided for @uiSyncCueLengthsToTTS.
  ///
  /// In en, this message translates to:
  /// **'Sync cue lengths to TTS'**
  String get uiSyncCueLengthsToTTS;

  /// No description provided for @uiSyncWithDisk.
  ///
  /// In en, this message translates to:
  /// **'Sync with Disk'**
  String get uiSyncWithDisk;

  /// No description provided for @uiSynthesizeTTSRightAfterSending.
  ///
  /// In en, this message translates to:
  /// **'Synthesize TTS right after sending'**
  String get uiSynthesizeTTSRightAfterSending;

  /// No description provided for @uiTapToChange.
  ///
  /// In en, this message translates to:
  /// **'Tap to change'**
  String get uiTapToChange;

  /// No description provided for @uiTextIsRequired.
  ///
  /// In en, this message translates to:
  /// **'Text is required'**
  String get uiTextIsRequired;

  /// No description provided for @uiTextLanguageOptional.
  ///
  /// In en, this message translates to:
  /// **'Text Language (optional)'**
  String get uiTextLanguageOptional;

  /// No description provided for @uiTextLanguageSynthesisOutput.
  ///
  /// In en, this message translates to:
  /// **'Text Language (synthesis output)'**
  String get uiTextLanguageSynthesisOutput;

  /// No description provided for @uiThisProjectAlreadyHasCuesReplaceThemOrAppendTheNewCues.
  ///
  /// In en, this message translates to:
  /// **'This project already has {count} cues. Replace them, or append the new cues after?'**
  String uiThisProjectAlreadyHasCuesReplaceThemOrAppendTheNewCues(Object count);

  /// No description provided for @uiTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get uiTimeline;

  /// No description provided for @uiTotalLength.
  ///
  /// In en, this message translates to:
  /// **'Total length'**
  String get uiTotalLength;

  /// No description provided for @uiTranscriptOfTheAudioUsedByVoiceCloningModelsThatNeedIt.
  ///
  /// In en, this message translates to:
  /// **'Transcript of the audio (used by voice cloning models that need it)'**
  String get uiTranscriptOfTheAudioUsedByVoiceCloningModelsThatNeedIt;

  /// No description provided for @uiTranscriptOfTheReferenceAudio.
  ///
  /// In en, this message translates to:
  /// **'Transcript of the reference audio'**
  String get uiTranscriptOfTheReferenceAudio;

  /// No description provided for @uiTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim'**
  String get uiTrim;

  /// No description provided for @uiTrimApplied.
  ///
  /// In en, this message translates to:
  /// **'Trim applied'**
  String get uiTrimApplied;

  /// No description provided for @uiTTSQueueIsIdle.
  ///
  /// In en, this message translates to:
  /// **'TTS queue is idle'**
  String get uiTTSQueueIsIdle;

  /// No description provided for @uiTypeBelowToTestThisVoice.
  ///
  /// In en, this message translates to:
  /// **'Type below to test this voice'**
  String get uiTypeBelowToTestThisVoice;

  /// No description provided for @uiTypeDialogLineEnterToSendCtrlEnterForNewline.
  ///
  /// In en, this message translates to:
  /// **'Type dialog line… (Enter to send, Ctrl+Enter for newline)'**
  String get uiTypeDialogLineEnterToSendCtrlEnterForNewline;

  /// No description provided for @uiTypeSomethingToTest.
  ///
  /// In en, this message translates to:
  /// **'Type something to test...'**
  String get uiTypeSomethingToTest;

  /// No description provided for @uiUltraCloneModeRequiresAPromptText.
  ///
  /// In en, this message translates to:
  /// **'Ultra Clone mode requires a Prompt Text'**
  String get uiUltraCloneModeRequiresAPromptText;

  /// No description provided for @uiUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get uiUnknown;

  /// No description provided for @uiUnsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get uiUnsavedChanges;

  /// No description provided for @uiUnavailableOnThisPlatform.
  ///
  /// In en, this message translates to:
  /// **'Unavailable on this platform'**
  String get uiUnavailableOnThisPlatform;

  /// No description provided for @uiUploadAVoiceSampleTheModelWillCloneItsToneAndSpeak.
  ///
  /// In en, this message translates to:
  /// **'Upload a voice sample — the model will clone its tone and speak the synthesis text in any language.'**
  String get uiUploadAVoiceSampleTheModelWillCloneItsToneAndSpeak;

  /// No description provided for @uiUploadAVoiceSampleToUseAsTheBaseVoiceInsteadOf.
  ///
  /// In en, this message translates to:
  /// **'Upload a voice sample to use as the base voice instead of a preset profile.'**
  String get uiUploadAVoiceSampleToUseAsTheBaseVoiceInsteadOf;

  /// No description provided for @uiUploadAnAudioFileOrRecordANewSampleToGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Upload an audio file or record a new sample to get started.'**
  String get uiUploadAnAudioFileOrRecordANewSampleToGetStarted;

  /// No description provided for @uiUploadAudio.
  ///
  /// In en, this message translates to:
  /// **'Upload Audio'**
  String get uiUploadAudio;

  /// No description provided for @uiUseChaptersBelowToImportTXTImportAFolderOrAddA.
  ///
  /// In en, this message translates to:
  /// **'Use Chapters below to import TXT, import a folder, or add a chapter.'**
  String get uiUseChaptersBelowToImportTXTImportAFolderOrAddA;

  /// No description provided for @uiUseFormatMmSsMsOrHHMmSsMs.
  ///
  /// In en, this message translates to:
  /// **'Use format mm:ss.ms or HH:mm:ss.ms'**
  String get uiUseFormatMmSsMsOrHHMmSsMs;

  /// No description provided for @uiUsedByTheVideoDubEditorSExportAudioExportVideoButtons.
  ///
  /// In en, this message translates to:
  /// **'Used by the Video Dub editor\'\'s Export Audio / Export Video buttons.'**
  String get uiUsedByTheVideoDubEditorSExportAudioExportVideoButtons;

  /// No description provided for @uiUsingOverride.
  ///
  /// In en, this message translates to:
  /// **'Using override'**
  String get uiUsingOverride;

  /// No description provided for @uiVideoAudioCodec.
  ///
  /// In en, this message translates to:
  /// **'Video audio codec'**
  String get uiVideoAudioCodec;

  /// No description provided for @uiVideoCodec.
  ///
  /// In en, this message translates to:
  /// **'Video codec'**
  String get uiVideoCodec;

  /// No description provided for @uiVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get uiVoice;

  /// No description provided for @uiVoiceSpeakerID.
  ///
  /// In en, this message translates to:
  /// **'Voice / Speaker ID'**
  String get uiVoiceSpeakerID;

  /// No description provided for @uiVoiceSpeakerName.
  ///
  /// In en, this message translates to:
  /// **'Voice / Speaker Name'**
  String get uiVoiceSpeakerName;

  /// No description provided for @uiVoiceAssetDirectory.
  ///
  /// In en, this message translates to:
  /// **'Voice Asset Directory'**
  String get uiVoiceAssetDirectory;

  /// No description provided for @uiVoiceAssetDirectoryResetToDefault.
  ///
  /// In en, this message translates to:
  /// **'Voice asset directory reset to default'**
  String get uiVoiceAssetDirectoryResetToDefault;

  /// No description provided for @uiVoiceAssetDirectorySetTo.
  ///
  /// In en, this message translates to:
  /// **'Voice asset directory set to {path}'**
  String uiVoiceAssetDirectorySetTo(Object path);

  /// No description provided for @uiVoiceBank.
  ///
  /// In en, this message translates to:
  /// **'Voice bank'**
  String get uiVoiceBank;

  /// No description provided for @uiVoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Voice Description *'**
  String get uiVoiceDescription;

  /// No description provided for @uiVoiceDesignRequiresAVoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Voice Design requires a Voice Description'**
  String get uiVoiceDesignRequiresAVoiceDescription;

  /// No description provided for @uiVoiceForAll.
  ///
  /// In en, this message translates to:
  /// **'Voice for all'**
  String get uiVoiceForAll;

  /// No description provided for @uiVoiceInstruction.
  ///
  /// In en, this message translates to:
  /// **'Voice Instruction'**
  String get uiVoiceInstruction;

  /// No description provided for @uiVoiceName.
  ///
  /// In en, this message translates to:
  /// **'Voice Name'**
  String get uiVoiceName;

  /// No description provided for @uiVoiceSettings.
  ///
  /// In en, this message translates to:
  /// **'Voice settings'**
  String get uiVoiceSettings;

  /// No description provided for @uiVoiceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 voice} other{{count} voices}}'**
  String uiVoiceCount(int count);

  /// No description provided for @uiVOICES.
  ///
  /// In en, this message translates to:
  /// **'VOICES'**
  String get uiVOICES;

  /// No description provided for @uiVOICESINBANK.
  ///
  /// In en, this message translates to:
  /// **'VOICES IN BANK'**
  String get uiVOICESINBANK;

  /// No description provided for @uiWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get uiWaiting;

  /// No description provided for @uiYouCanConfigureTheURLAPIKeyAndModelAfterCreation.
  ///
  /// In en, this message translates to:
  /// **'You can configure the URL, API key, and model after creation.'**
  String get uiYouCanConfigureTheURLAPIKeyAndModelAfterCreation;

  /// No description provided for @uiYouHaveUnsavedChangesInThisProjectSaveBeforeLeaving.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes in this project. Save before leaving?'**
  String get uiYouHaveUnsavedChangesInThisProjectSaveBeforeLeaving;

  /// No description provided for @uiZhEnJaKo.
  ///
  /// In en, this message translates to:
  /// **'zh / en / ja / ko ...'**
  String get uiZhEnJaKo;

  /// No description provided for @uiAudioExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Audio export failed: {error}'**
  String uiAudioExportFailed(Object error);

  /// No description provided for @uiExportedCuesAudioFilesTo.
  ///
  /// In en, this message translates to:
  /// **'Exported {cueCount} cues + {audioCount} audio files to {path}'**
  String uiExportedCuesAudioFilesTo(
    Object cueCount,
    Object audioCount,
    Object path,
  );

  /// No description provided for @uiExportedCuesAudioFilesToMissing.
  ///
  /// In en, this message translates to:
  /// **'Exported {cueCount} cues + {audioCount} audio files to {path} ({missingCount} missing)'**
  String uiExportedCuesAudioFilesToMissing(
    Object cueCount,
    Object audioCount,
    Object path,
    Object missingCount,
  );

  /// No description provided for @uiNoNovelProjectsYet.
  ///
  /// In en, this message translates to:
  /// **'No novel projects yet'**
  String get uiNoNovelProjectsYet;

  /// No description provided for @uiSidecarSRTFailed.
  ///
  /// In en, this message translates to:
  /// **'Sidecar SRT failed: {error}'**
  String uiSidecarSRTFailed(Object error);

  /// No description provided for @uiSRTSidecarWrittenTo.
  ///
  /// In en, this message translates to:
  /// **'SRT sidecar written to {name}.'**
  String uiSRTSidecarWrittenTo(Object name);

  /// No description provided for @startupLastPage.
  ///
  /// In en, this message translates to:
  /// **'Last page before close'**
  String get startupLastPage;

  /// No description provided for @fontSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Interface Font'**
  String get fontSettingsTitle;

  /// No description provided for @fontSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the app default font or your operating system UI font.'**
  String get fontSettingsSubtitle;

  /// No description provided for @fontModeAppDefault.
  ///
  /// In en, this message translates to:
  /// **'App default'**
  String get fontModeAppDefault;

  /// No description provided for @fontModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System font'**
  String get fontModeSystem;

  /// No description provided for @fontModeSaved.
  ///
  /// In en, this message translates to:
  /// **'Font set to {font}.'**
  String fontModeSaved(String font);

  /// No description provided for @healthCheckTimeoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Check Timeout'**
  String get healthCheckTimeoutTitle;

  /// No description provided for @healthCheckTimeoutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stop provider and voice-bank checks that hang too long.'**
  String get healthCheckTimeoutSubtitle;

  /// No description provided for @healthCheckTimeoutSaved.
  ///
  /// In en, this message translates to:
  /// **'Health check timeout saved: {seconds}s'**
  String healthCheckTimeoutSaved(int seconds);

  /// No description provided for @healthCheckFailedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Health check failed'**
  String get healthCheckFailedTooltip;

  /// No description provided for @uiDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get uiDisabled;

  /// No description provided for @uiProviderMissing.
  ///
  /// In en, this message translates to:
  /// **'Provider missing'**
  String get uiProviderMissing;

  /// No description provided for @uiReachable.
  ///
  /// In en, this message translates to:
  /// **'Reachable'**
  String get uiReachable;

  /// No description provided for @uiUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Unreachable'**
  String get uiUnreachable;

  /// No description provided for @uiNoHealthCheckResults.
  ///
  /// In en, this message translates to:
  /// **'No health check results.'**
  String get uiNoHealthCheckResults;

  /// No description provided for @unhealthyVoiceWarning.
  ///
  /// In en, this message translates to:
  /// **'Health check failed for {voice}. Generation may fail.'**
  String unhealthyVoiceWarning(String voice);

  /// No description provided for @novelPureReadingMode.
  ///
  /// In en, this message translates to:
  /// **'Pure reading mode'**
  String get novelPureReadingMode;

  /// No description provided for @novelPlaybackGap.
  ///
  /// In en, this message translates to:
  /// **'Gap'**
  String get novelPlaybackGap;

  /// No description provided for @novelTextFilters.
  ///
  /// In en, this message translates to:
  /// **'Text Filters'**
  String get novelTextFilters;

  /// No description provided for @novelTextFilterRules.
  ///
  /// In en, this message translates to:
  /// **'Text Filter Rules'**
  String get novelTextFilterRules;

  /// No description provided for @novelNewTextFilterRule.
  ///
  /// In en, this message translates to:
  /// **'New Text Filter Rule'**
  String get novelNewTextFilterRule;

  /// No description provided for @novelEditTextFilterRule.
  ///
  /// In en, this message translates to:
  /// **'Edit Text Filter Rule'**
  String get novelEditTextFilterRule;

  /// No description provided for @novelReplacement.
  ///
  /// In en, this message translates to:
  /// **'Replacement'**
  String get novelReplacement;

  /// No description provided for @novelReplacementHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to remove matched text.'**
  String get novelReplacementHint;

  /// No description provided for @novelPatternRequired.
  ///
  /// In en, this message translates to:
  /// **'Pattern is required'**
  String get novelPatternRequired;

  /// No description provided for @novelSaveApply.
  ///
  /// In en, this message translates to:
  /// **'Save & Apply'**
  String get novelSaveApply;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press Back again to exit.'**
  String get pressBackAgainToExit;

  /// No description provided for @uiVideoDubMissingVoiceSkippedText.
  ///
  /// In en, this message translates to:
  /// **'{missingVoice} without a voice will be skipped. '**
  String uiVideoDubMissingVoiceSkippedText(Object missingVoice);

  /// No description provided for @uiVideoDubRegenerateExistingCuesPrompt.
  ///
  /// In en, this message translates to:
  /// **'{alreadyDone} cue(s) already have audio. {pending} pending. {missingVoiceText}Regenerate the existing ones too, or only fill in the gaps?'**
  String uiVideoDubRegenerateExistingCuesPrompt(
    Object alreadyDone,
    Object pending,
    Object missingVoiceText,
  );

  /// No description provided for @uiAutoTtsSkippedNoVoices.
  ///
  /// In en, this message translates to:
  /// **'Auto-TTS skipped — bank has no voices'**
  String get uiAutoTtsSkippedNoVoices;

  /// No description provided for @uiVideoDubUnavailableOnAndroidPhone.
  ///
  /// In en, this message translates to:
  /// **'Video Dub is disabled on Android phones'**
  String get uiVideoDubUnavailableOnAndroidPhone;

  /// No description provided for @uiVideoDubUnavailableOnAndroidPhoneDescription.
  ///
  /// In en, this message translates to:
  /// **'Video editing needs more horizontal space than tall phone screens can provide. Use a tablet, foldable wide layout, or desktop to edit video dubbing projects.'**
  String get uiVideoDubUnavailableOnAndroidPhoneDescription;

  /// No description provided for @uiDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get uiDetails;

  /// No description provided for @uiVoiceForImportedCues.
  ///
  /// In en, this message translates to:
  /// **'Voice for imported cues'**
  String get uiVoiceForImportedCues;

  /// No description provided for @uiVoiceForImportedCuesHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a character from the voice bank of this project, or leave cues unassigned and cast them one by one.'**
  String get uiVoiceForImportedCuesHint;

  /// No description provided for @uiLeaveUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Leave unassigned'**
  String get uiLeaveUnassigned;

  /// No description provided for @uiCloudVoiceCloneHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a voice above, or add a reference audio to clone a new voice on the provider account when saving.'**
  String get uiCloudVoiceCloneHint;

  /// No description provided for @uiCloudVoiceCloneFailed.
  ///
  /// In en, this message translates to:
  /// **'Voice clone failed: {error}'**
  String uiCloudVoiceCloneFailed(Object error);

  /// No description provided for @uiIndexTtsEmotionHint.
  ///
  /// In en, this message translates to:
  /// **'Optional emotion description (needs the experimental emotion mode of the WebUI)'**
  String get uiIndexTtsEmotionHint;

  /// No description provided for @uiApiAutoStart.
  ///
  /// In en, this message translates to:
  /// **'Start API server on launch'**
  String get uiApiAutoStart;

  /// No description provided for @uiApiAutoStartDescription.
  ///
  /// In en, this message translates to:
  /// **'Start the local API and MCP server automatically when Neiroha opens, so agents can connect without a manual toggle.'**
  String get uiApiAutoStartDescription;

  /// No description provided for @uiMcpEndpoint.
  ///
  /// In en, this message translates to:
  /// **'MCP server for AI agents'**
  String get uiMcpEndpoint;

  /// No description provided for @uiMcpEndpointDescription.
  ///
  /// In en, this message translates to:
  /// **'Lets agents manage providers, voices and dubbing jobs at {url} (streamable HTTP). Uses the API key above when set.'**
  String uiMcpEndpointDescription(Object url);

  /// No description provided for @loudnessAction.
  ///
  /// In en, this message translates to:
  /// **'Unify loudness'**
  String get loudnessAction;

  /// No description provided for @loudnessActionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Bring every generated clip to the same loudness'**
  String get loudnessActionTooltip;

  /// No description provided for @loudnessTitle.
  ///
  /// In en, this message translates to:
  /// **'Unify Loudness'**
  String get loudnessTitle;

  /// No description provided for @loudnessIntro.
  ///
  /// In en, this message translates to:
  /// **'Measures the perceived loudness (LUFS) of {count} generated clips and brings each one to the same target. Only the gain changes; a limiter keeps peaks from clipping. Files are rewritten in place, so timelines and exports pick up the result automatically.'**
  String loudnessIntro(Object count);

  /// No description provided for @loudnessTarget.
  ///
  /// In en, this message translates to:
  /// **'TARGET LOUDNESS'**
  String get loudnessTarget;

  /// No description provided for @loudnessPresetLoud.
  ///
  /// In en, this message translates to:
  /// **'Loud'**
  String get loudnessPresetLoud;

  /// No description provided for @loudnessPresetLoudHint.
  ///
  /// In en, this message translates to:
  /// **'-14 LUFS · short-video and music platforms'**
  String get loudnessPresetLoudHint;

  /// No description provided for @loudnessPresetStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get loudnessPresetStandard;

  /// No description provided for @loudnessPresetStandardHint.
  ///
  /// In en, this message translates to:
  /// **'-16 LUFS · podcasts, audiobooks, narration'**
  String get loudnessPresetStandardHint;

  /// No description provided for @loudnessPresetSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get loudnessPresetSoft;

  /// No description provided for @loudnessPresetSoftHint.
  ///
  /// In en, this message translates to:
  /// **'-20 LUFS · ASMR, sleep and whisper content'**
  String get loudnessPresetSoftHint;

  /// No description provided for @loudnessPresetBroadcast.
  ///
  /// In en, this message translates to:
  /// **'Broadcast'**
  String get loudnessPresetBroadcast;

  /// No description provided for @loudnessPresetBroadcastHint.
  ///
  /// In en, this message translates to:
  /// **'-23 LUFS · EBU R128 broadcast standard'**
  String get loudnessPresetBroadcastHint;

  /// No description provided for @loudnessPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get loudnessPresetCustom;

  /// No description provided for @loudnessPresetCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Pick any target between -30 and -10 LUFS'**
  String get loudnessPresetCustomHint;

  /// No description provided for @loudnessKeepBackup.
  ///
  /// In en, this message translates to:
  /// **'Keep original backups'**
  String get loudnessKeepBackup;

  /// No description provided for @loudnessKeepBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Originals go to an _original_audio folder next to the clips. Later runs always start from them, so you can change the target without stacking quality loss.'**
  String get loudnessKeepBackupHint;

  /// No description provided for @loudnessAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze'**
  String get loudnessAnalyze;

  /// No description provided for @loudnessAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing {done} / {total}'**
  String loudnessAnalyzing(Object done, Object total);

  /// No description provided for @loudnessApplying.
  ///
  /// In en, this message translates to:
  /// **'Processing {done} / {total}'**
  String loudnessApplying(Object done, Object total);

  /// No description provided for @loudnessApply.
  ///
  /// In en, this message translates to:
  /// **'Unify {count} clips'**
  String loudnessApply(Object count);

  /// No description provided for @loudnessRange.
  ///
  /// In en, this message translates to:
  /// **'Current range'**
  String get loudnessRange;

  /// No description provided for @loudnessSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread'**
  String get loudnessSpread;

  /// No description provided for @loudnessNeedsChange.
  ///
  /// In en, this message translates to:
  /// **'To adjust'**
  String get loudnessNeedsChange;

  /// No description provided for @loudnessSummary.
  ///
  /// In en, this message translates to:
  /// **'Adjusted {adjusted} · already on target {onTarget} · silent, skipped {silent} · failed {failed}'**
  String loudnessSummary(
    Object adjusted,
    Object onTarget,
    Object silent,
    Object failed,
  );

  /// No description provided for @loudnessLastError.
  ///
  /// In en, this message translates to:
  /// **'Last error: {error}'**
  String loudnessLastError(Object error);

  /// No description provided for @loudnessNoAudio.
  ///
  /// In en, this message translates to:
  /// **'No generated audio to unify yet.'**
  String get loudnessNoAudio;

  /// No description provided for @loudnessFfmpegRequired.
  ///
  /// In en, this message translates to:
  /// **'Unifying loudness needs FFmpeg — configure it in Settings.'**
  String get loudnessFfmpegRequired;

  /// No description provided for @loudnessStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get loudnessStop;

  /// No description provided for @phaseStatsGenerated.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} generated'**
  String phaseStatsGenerated(Object done, Object total);

  /// No description provided for @phaseStatsFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} failed'**
  String phaseStatsFailed(Object count);

  /// No description provided for @phaseStatsUnassigned.
  ///
  /// In en, this message translates to:
  /// **'{count} without voice'**
  String phaseStatsUnassigned(Object count);

  /// No description provided for @phaseFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get phaseFilterAll;

  /// No description provided for @phaseFilterPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get phaseFilterPending;

  /// No description provided for @phaseFilterDone.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get phaseFilterDone;

  /// No description provided for @phaseFilterFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get phaseFilterFailed;

  /// No description provided for @phaseNoFilterMatches.
  ///
  /// In en, this message translates to:
  /// **'No segments match this filter.'**
  String get phaseNoFilterMatches;

  /// No description provided for @phaseApplyVoiceToAll.
  ///
  /// In en, this message translates to:
  /// **'Apply to all'**
  String get phaseApplyVoiceToAll;

  /// No description provided for @phaseEditText.
  ///
  /// In en, this message translates to:
  /// **'Edit text'**
  String get phaseEditText;

  /// No description provided for @phaseEditTextHint.
  ///
  /// In en, this message translates to:
  /// **'Saving changed text clears the generated audio of this segment.'**
  String get phaseEditTextHint;

  /// No description provided for @phaseResplitTitle.
  ///
  /// In en, this message translates to:
  /// **'Re-split the script?'**
  String get phaseResplitTitle;

  /// No description provided for @phaseResplitBody.
  ///
  /// In en, this message translates to:
  /// **'This replaces the current {count} segments together with their voice assignments, style settings and generated audio links.'**
  String phaseResplitBody(Object count);

  /// No description provided for @phaseResplitConfirm.
  ///
  /// In en, this message translates to:
  /// **'Re-split'**
  String get phaseResplitConfirm;

  /// No description provided for @phaseCharCount.
  ///
  /// In en, this message translates to:
  /// **'{count} chars'**
  String phaseCharCount(Object count);

  /// No description provided for @phasePlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get phasePlay;

  /// No description provided for @phasePlayAll.
  ///
  /// In en, this message translates to:
  /// **'Play all'**
  String get phasePlayAll;

  /// No description provided for @phaseStopPlayback.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get phaseStopPlayback;

  /// No description provided for @phaseMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get phaseMoreActions;

  /// No description provided for @loudnessAutoTitle.
  ///
  /// In en, this message translates to:
  /// **'Normalize after generation'**
  String get loudnessAutoTitle;

  /// No description provided for @loudnessAutoHint.
  ///
  /// In en, this message translates to:
  /// **'New clips go to the voice bank target ({target} LUFS) plus the loudness offset of each character.'**
  String loudnessAutoHint(Object target);

  /// No description provided for @loudnessCharacterOffset.
  ///
  /// In en, this message translates to:
  /// **'Loudness offset'**
  String get loudnessCharacterOffset;

  /// No description provided for @loudnessCharacterOffsetHint.
  ///
  /// In en, this message translates to:
  /// **'Relative to the voice bank target. For example -3 dB keeps a narrator under the cast, +1 to +2 dB lifts a lead.'**
  String get loudnessCharacterOffsetHint;

  /// No description provided for @loudnessBankTarget.
  ///
  /// In en, this message translates to:
  /// **'Loudness target'**
  String get loudnessBankTarget;

  /// No description provided for @loudnessBankTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Projects that normalize audio bring this cast here, then add the offset of each character. About -16 LUFS suits narration, -20 LUFS suits ASMR.'**
  String get loudnessBankTargetHint;

  /// No description provided for @bankDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get bankDeactivate;

  /// No description provided for @bankSetActive.
  ///
  /// In en, this message translates to:
  /// **'Set Active'**
  String get bankSetActive;

  /// No description provided for @bankSettingsMenu.
  ///
  /// In en, this message translates to:
  /// **'Settings…'**
  String get bankSettingsMenu;

  /// No description provided for @bankSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice bank settings'**
  String get bankSettingsTitle;

  /// No description provided for @loudnessUseOffsets.
  ///
  /// In en, this message translates to:
  /// **'Apply character offsets'**
  String get loudnessUseOffsets;

  /// No description provided for @loudnessUseOffsetsHint.
  ///
  /// In en, this message translates to:
  /// **'Each speaker lands on the target plus their own offset, for example a narrator a few dB lower.'**
  String get loudnessUseOffsetsHint;

  /// No description provided for @loudnessRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore originals ({count})'**
  String loudnessRestore(Object count);

  /// No description provided for @loudnessRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} clips to their original loudness.'**
  String loudnessRestored(Object count);

  /// No description provided for @phaseStopGenerating.
  ///
  /// In en, this message translates to:
  /// **'Stop generating'**
  String get phaseStopGenerating;

  /// No description provided for @phaseRetryFailed.
  ///
  /// In en, this message translates to:
  /// **'Retry failed ({count})'**
  String phaseRetryFailed(Object count);

  /// No description provided for @phaseSelectMode.
  ///
  /// In en, this message translates to:
  /// **'Select multiple'**
  String get phaseSelectMode;

  /// No description provided for @phaseAddSegment.
  ///
  /// In en, this message translates to:
  /// **'Add segment'**
  String get phaseAddSegment;

  /// No description provided for @phaseSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String phaseSelectedCount(Object count);

  /// No description provided for @phaseSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get phaseSelectAll;

  /// No description provided for @phaseAssignVoice.
  ///
  /// In en, this message translates to:
  /// **'Assign voice'**
  String get phaseAssignVoice;

  /// No description provided for @phaseRegenerateSelected.
  ///
  /// In en, this message translates to:
  /// **'Regenerate selected'**
  String get phaseRegenerateSelected;

  /// No description provided for @phaseDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get phaseDeleteSelected;

  /// No description provided for @phaseExitSelect.
  ///
  /// In en, this message translates to:
  /// **'Exit multi-select'**
  String get phaseExitSelect;

  /// No description provided for @phaseInsertBelow.
  ///
  /// In en, this message translates to:
  /// **'Insert below'**
  String get phaseInsertBelow;

  /// No description provided for @phaseMergeNext.
  ///
  /// In en, this message translates to:
  /// **'Merge with next'**
  String get phaseMergeNext;

  /// No description provided for @phaseSplit.
  ///
  /// In en, this message translates to:
  /// **'Split…'**
  String get phaseSplit;

  /// No description provided for @phaseSplitTitle.
  ///
  /// In en, this message translates to:
  /// **'Split segment'**
  String get phaseSplitTitle;

  /// No description provided for @phaseSplitHint.
  ///
  /// In en, this message translates to:
  /// **'Click where the second segment should start.'**
  String get phaseSplitHint;

  /// No description provided for @phaseSplitAction.
  ///
  /// In en, this message translates to:
  /// **'Split here'**
  String get phaseSplitAction;

  /// No description provided for @phaseInsertTitle.
  ///
  /// In en, this message translates to:
  /// **'New segment'**
  String get phaseInsertTitle;

  /// No description provided for @phaseInsertAction.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get phaseInsertAction;

  /// No description provided for @phaseDeletedCount.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} segments'**
  String phaseDeletedCount(Object count);

  /// No description provided for @phaseUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get phaseUndo;

  /// No description provided for @phaseDragToReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get phaseDragToReorder;

  /// No description provided for @phaseShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard: Up/Down move · Space play/stop · Enter generate · F2 edit · Delete remove · Esc clear · Ctrl+A select all (multi-select) · Ctrl+S save'**
  String get phaseShortcuts;

  /// No description provided for @phaseMergeSettings.
  ///
  /// In en, this message translates to:
  /// **'Playback and export'**
  String get phaseMergeSettings;

  /// No description provided for @phaseMergeGap.
  ///
  /// In en, this message translates to:
  /// **'Pause between segments'**
  String get phaseMergeGap;

  /// No description provided for @phaseMergeGapHint.
  ///
  /// In en, this message translates to:
  /// **'Used by Play All and Export Merged.'**
  String get phaseMergeGapHint;

  /// No description provided for @phaseFadeIn.
  ///
  /// In en, this message translates to:
  /// **'Fade in'**
  String get phaseFadeIn;

  /// No description provided for @phaseFadeOut.
  ///
  /// In en, this message translates to:
  /// **'Fade out'**
  String get phaseFadeOut;

  /// No description provided for @phaseFadeHint.
  ///
  /// In en, this message translates to:
  /// **'Applied to every segment in the merged export. 10–50 ms removes clicks at the cuts; longer values soften each line.'**
  String get phaseFadeHint;

  /// No description provided for @sectionReferenceAudio.
  ///
  /// In en, this message translates to:
  /// **'REFERENCE AUDIO'**
  String get sectionReferenceAudio;

  /// No description provided for @sectionCharacterInfo.
  ///
  /// In en, this message translates to:
  /// **'CHARACTER INFO'**
  String get sectionCharacterInfo;

  /// No description provided for @sectionProvider.
  ///
  /// In en, this message translates to:
  /// **'PROVIDER'**
  String get sectionProvider;

  /// No description provided for @sectionModel.
  ///
  /// In en, this message translates to:
  /// **'MODEL'**
  String get sectionModel;

  /// No description provided for @sectionVoice.
  ///
  /// In en, this message translates to:
  /// **'VOICE'**
  String get sectionVoice;

  /// No description provided for @sectionVoiceNameOptional.
  ///
  /// In en, this message translates to:
  /// **'VOICE NAME (optional)'**
  String get sectionVoiceNameOptional;

  /// No description provided for @sectionVoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'VOICE DESCRIPTION'**
  String get sectionVoiceDescription;

  /// No description provided for @sectionCosyvoiceMode.
  ///
  /// In en, this message translates to:
  /// **'COSYVOICE MODE'**
  String get sectionCosyvoiceMode;

  /// No description provided for @sectionServerProfileOptional.
  ///
  /// In en, this message translates to:
  /// **'SERVER PROFILE (optional)'**
  String get sectionServerProfileOptional;

  /// No description provided for @sectionInstruct.
  ///
  /// In en, this message translates to:
  /// **'INSTRUCT'**
  String get sectionInstruct;

  /// No description provided for @sectionVoxcpm2Mode.
  ///
  /// In en, this message translates to:
  /// **'VOXCPM2 MODE'**
  String get sectionVoxcpm2Mode;

  /// No description provided for @sectionGptSovitsMode.
  ///
  /// In en, this message translates to:
  /// **'GPT-SOVITS MODE'**
  String get sectionGptSovitsMode;

  /// No description provided for @sectionTrainedSpeaker.
  ///
  /// In en, this message translates to:
  /// **'TRAINED SPEAKER'**
  String get sectionTrainedSpeaker;

  /// No description provided for @sectionVoiceClone.
  ///
  /// In en, this message translates to:
  /// **'VOICE CLONE'**
  String get sectionVoiceClone;

  /// No description provided for @sectionVoiceDesign.
  ///
  /// In en, this message translates to:
  /// **'VOICE DESIGN'**
  String get sectionVoiceDesign;

  /// No description provided for @sectionOutput.
  ///
  /// In en, this message translates to:
  /// **'OUTPUT'**
  String get sectionOutput;

  /// No description provided for @autoFillProviderSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Auto-fill: Provider + Speaker'**
  String get autoFillProviderSpeaker;

  /// No description provided for @statusIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get statusIdle;

  /// No description provided for @statusPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get statusPreview;

  /// No description provided for @novelGeneratingSegments.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Generating 1 segment} other{Generating {count} segments}}'**
  String novelGeneratingSegments(num count);

  /// No description provided for @novelGeneratingShort.
  ///
  /// In en, this message translates to:
  /// **'Generating {count}'**
  String novelGeneratingShort(Object count);

  /// No description provided for @novelEpubReserved.
  ///
  /// In en, this message translates to:
  /// **'EPUB import is not supported yet; the TXT files were imported.'**
  String get novelEpubReserved;

  /// No description provided for @novelImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String novelImportFailed(Object error);

  /// No description provided for @novelSegmentSaved.
  ///
  /// In en, this message translates to:
  /// **'Segment saved.'**
  String get novelSegmentSaved;

  /// No description provided for @novelFind.
  ///
  /// In en, this message translates to:
  /// **'Find in book'**
  String get novelFind;

  /// No description provided for @novelFindHint.
  ///
  /// In en, this message translates to:
  /// **'Text or chapter title'**
  String get novelFindHint;

  /// No description provided for @novelFindNotes.
  ///
  /// In en, this message translates to:
  /// **'Search bookmarks and notes'**
  String get novelFindNotes;

  /// No description provided for @novelScopeAll.
  ///
  /// In en, this message translates to:
  /// **'Whole book'**
  String get novelScopeAll;

  /// No description provided for @novelScopeCurrent.
  ///
  /// In en, this message translates to:
  /// **'This chapter'**
  String get novelScopeCurrent;

  /// No description provided for @novelBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get novelBookmarks;

  /// No description provided for @novelAddBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get novelAddBookmark;

  /// No description provided for @novelEditBookmark.
  ///
  /// In en, this message translates to:
  /// **'Edit bookmark'**
  String get novelEditBookmark;

  /// No description provided for @novelRemoveBookmark.
  ///
  /// In en, this message translates to:
  /// **'Delete bookmark'**
  String get novelRemoveBookmark;

  /// No description provided for @novelMarkHere.
  ///
  /// In en, this message translates to:
  /// **'Move to current passage'**
  String get novelMarkHere;

  /// No description provided for @novelMarkDetached.
  ///
  /// In en, this message translates to:
  /// **'The original passage was removed or rewritten.'**
  String get novelMarkDetached;

  /// No description provided for @novelMarkNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get novelMarkNote;

  /// No description provided for @novelMarkSaved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark saved'**
  String get novelMarkSaved;

  /// No description provided for @novelMarkDeleted.
  ///
  /// In en, this message translates to:
  /// **'Bookmark deleted'**
  String get novelMarkDeleted;

  /// No description provided for @novelMarkChanged.
  ///
  /// In en, this message translates to:
  /// **'This passage or bookmark has changed. Reopen it and try again.'**
  String get novelMarkChanged;

  /// No description provided for @novelNotesMenu.
  ///
  /// In en, this message translates to:
  /// **'Bookmark files'**
  String get novelNotesMenu;

  /// No description provided for @novelNotesText.
  ///
  /// In en, this message translates to:
  /// **'Export reading notes'**
  String get novelNotesText;

  /// No description provided for @novelNotesBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up bookmarks'**
  String get novelNotesBackup;

  /// No description provided for @novelNotesRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore bookmarks'**
  String get novelNotesRestore;

  /// No description provided for @novelNotesCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy notes'**
  String get novelNotesCopy;

  /// No description provided for @novelNotesSave.
  ///
  /// In en, this message translates to:
  /// **'Save TXT'**
  String get novelNotesSave;

  /// No description provided for @novelNotesSaveBackup.
  ///
  /// In en, this message translates to:
  /// **'Save JSON'**
  String get novelNotesSaveBackup;

  /// No description provided for @novelNotesExcerpts.
  ///
  /// In en, this message translates to:
  /// **'Include short excerpts'**
  String get novelNotesExcerpts;

  /// No description provided for @novelNotesMatches.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Includes the matching bookmark.} other{Includes all {count} matching bookmarks, even those not yet displayed.}}'**
  String novelNotesMatches(int count);

  /// No description provided for @novelNotesBackupHint.
  ///
  /// In en, this message translates to:
  /// **'JSON contains the notes and full text of each bookmarked passage so it can be found again. It excludes audio, file paths and other passages.'**
  String get novelNotesBackupHint;

  /// No description provided for @novelNotesDetached.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bookmark has lost its original passage. Reattach it before backup to make it restorable. The note will still be included.} other{{count} bookmarks have lost their original passage. Reattach them before backup to make them restorable. Their notes remain in the file.}}'**
  String novelNotesDetached(int count);

  /// No description provided for @novelNotesCopied.
  ///
  /// In en, this message translates to:
  /// **'Reading notes copied.'**
  String get novelNotesCopied;

  /// No description provided for @novelNotesInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a valid Neiroha bookmark backup.'**
  String get novelNotesInvalid;

  /// No description provided for @novelNotesSummary.
  ///
  /// In en, this message translates to:
  /// **'{add} new · {existing} already saved · {unmatched} unmatched'**
  String novelNotesSummary(int add, int existing, int unmatched);

  /// No description provided for @novelNotesMerge.
  ///
  /// In en, this message translates to:
  /// **'Only matched bookmarks will be added. Your existing notes and reading position stay unchanged.'**
  String get novelNotesMerge;

  /// No description provided for @novelNotesRestored.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Restored 1 bookmark.} other{Restored {count} bookmarks.}}'**
  String novelNotesRestored(int count);

  /// No description provided for @novelNotesProblem.
  ///
  /// In en, this message translates to:
  /// **'Bookmark data could not be read. Your existing notes have been kept.'**
  String get novelNotesProblem;

  /// No description provided for @novelNoBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmark a passage to come back to it later. You can add a note to find it more easily.'**
  String get novelNoBookmarks;

  /// No description provided for @novelShowMore.
  ///
  /// In en, this message translates to:
  /// **'More results'**
  String get novelShowMore;

  /// No description provided for @novelMatches.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 match} other{{count} matches}}'**
  String novelMatches(int count);

  /// No description provided for @novelBookmarkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bookmark} other{{count} bookmarks}}'**
  String novelBookmarkCount(int count);

  /// No description provided for @novelChapterCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String novelChapterCount(int count);

  /// No description provided for @novelPosition.
  ///
  /// In en, this message translates to:
  /// **'Reading position · segment {number}'**
  String novelPosition(int number);

  /// No description provided for @novelNoNarrator.
  ///
  /// In en, this message translates to:
  /// **'No narrator selected'**
  String get novelNoNarrator;

  /// No description provided for @novelNoChapters.
  ///
  /// In en, this message translates to:
  /// **'No chapters yet'**
  String get novelNoChapters;

  /// No description provided for @novelAddedChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter added'**
  String get novelAddedChapter;

  /// No description provided for @novelUpdatedChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter updated'**
  String get novelUpdatedChapter;

  /// No description provided for @novelPause.
  ///
  /// In en, this message translates to:
  /// **'Pause reading'**
  String get novelPause;

  /// No description provided for @novelResume.
  ///
  /// In en, this message translates to:
  /// **'Resume reading'**
  String get novelResume;

  /// No description provided for @novelStopReading.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get novelStopReading;

  /// No description provided for @novelPlaySelected.
  ///
  /// In en, this message translates to:
  /// **'Read selected passage'**
  String get novelPlaySelected;

  /// No description provided for @novelOverwriteOn.
  ///
  /// In en, this message translates to:
  /// **'Replace cached audio while reading · on'**
  String get novelOverwriteOn;

  /// No description provided for @novelOverwriteOff.
  ///
  /// In en, this message translates to:
  /// **'Replace cached audio while reading · off'**
  String get novelOverwriteOff;

  /// No description provided for @novelJumpBack.
  ///
  /// In en, this message translates to:
  /// **'Return to previous position'**
  String get novelJumpBack;

  /// No description provided for @novelFindNext.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get novelFindNext;

  /// No description provided for @novelFindPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get novelFindPrev;

  /// No description provided for @novelBookmarkRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Remove this bookmark and its note?'**
  String get novelBookmarkRemoveHint;

  /// No description provided for @novelChapterMarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks in this chapter will also be removed.'**
  String get novelChapterMarks;

  /// No description provided for @novelChapterConflict.
  ///
  /// In en, this message translates to:
  /// **'The chapter has changed. Reopen it before saving.'**
  String get novelChapterConflict;

  /// No description provided for @novelSegmentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 segment} other{{count} segments}}'**
  String novelSegmentCount(int count);

  /// No description provided for @novelRevisionHint.
  ///
  /// In en, this message translates to:
  /// **'Changed passages may lose their voice assignments and cached audio. Unmatched bookmarks stay in Bookmarks.'**
  String get novelRevisionHint;

  /// No description provided for @novelDeletePassage.
  ///
  /// In en, this message translates to:
  /// **'Remove this passage and its cached audio? You can move its bookmarks to another passage.'**
  String get novelDeletePassage;

  /// No description provided for @novelClearChapter.
  ///
  /// In en, this message translates to:
  /// **'Remove all passages and cached audio from this chapter? Its bookmarks will remain available to move.'**
  String get novelClearChapter;

  /// No description provided for @novelSegmentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Segment deleted.'**
  String get novelSegmentDeleted;

  /// No description provided for @novelDeleteChapterMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes \"{title}\" and its cached audio.'**
  String novelDeleteChapterMessage(Object title);

  /// No description provided for @novelChapterDeleted.
  ///
  /// In en, this message translates to:
  /// **'Chapter deleted.'**
  String get novelChapterDeleted;

  /// No description provided for @novelDialogueRulesSaved.
  ///
  /// In en, this message translates to:
  /// **'Dialogue rules saved; rebuilt {count} segments.'**
  String novelDialogueRulesSaved(Object count);

  /// No description provided for @novelTextFiltersSaved.
  ///
  /// In en, this message translates to:
  /// **'Text filters saved. Stale novel audio will regenerate on demand.'**
  String get novelTextFiltersSaved;

  /// No description provided for @novelPlaybackStopped.
  ///
  /// In en, this message translates to:
  /// **'Playback stopped: {error}'**
  String novelPlaybackStopped(Object error);

  /// No description provided for @novelNarrator.
  ///
  /// In en, this message translates to:
  /// **'Narrator'**
  String get novelNarrator;

  /// No description provided for @novelDialogue.
  ///
  /// In en, this message translates to:
  /// **'Dialogue'**
  String get novelDialogue;

  /// No description provided for @novelSegmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Segment {index}'**
  String novelSegmentLabel(Object index);

  /// No description provided for @phaseNoAudioToPlay.
  ///
  /// In en, this message translates to:
  /// **'No generated audio to play.'**
  String get phaseNoAudioToPlay;

  /// No description provided for @dialogLineFallback.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get dialogLineFallback;

  /// No description provided for @dialogImportScript.
  ///
  /// In en, this message translates to:
  /// **'Import script'**
  String get dialogImportScript;

  /// No description provided for @dialogSaveScript.
  ///
  /// In en, this message translates to:
  /// **'Save full script'**
  String get dialogSaveScript;

  /// No description provided for @dialogCopyScript.
  ///
  /// In en, this message translates to:
  /// **'Copy full script'**
  String get dialogCopyScript;

  /// No description provided for @dialogScriptCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied all lines, including pending and filtered lines.'**
  String get dialogScriptCopied;

  /// No description provided for @dialogScriptHintFull.
  ///
  /// In en, this message translates to:
  /// **'Save all lines as TXT, including pending and filtered lines.'**
  String get dialogScriptHintFull;

  /// No description provided for @dialogExportName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get dialogExportName;

  /// No description provided for @dialogAudioFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder next. A number is added if a file with this name already exists.'**
  String get dialogAudioFolderHint;

  /// No description provided for @dialogScriptHelp.
  ///
  /// In en, this message translates to:
  /// **'Paste a script or load a UTF-8 text file. Each nonblank line becomes one line of dialogue.'**
  String get dialogScriptHelp;

  /// No description provided for @dialogScriptHint.
  ///
  /// In en, this message translates to:
  /// **'Mia: The train is here!\nAlex: Just in time.\nThe doors open.'**
  String get dialogScriptHint;

  /// No description provided for @dialogDetectNames.
  ///
  /// In en, this message translates to:
  /// **'Recognize speaker labels'**
  String get dialogDetectNames;

  /// No description provided for @dialogLabelFormats.
  ///
  /// In en, this message translates to:
  /// **'Name: text, Name：text or 【Name】text'**
  String get dialogLabelFormats;

  /// No description provided for @dialogPlainLines.
  ///
  /// In en, this message translates to:
  /// **'Keep each line intact and use one voice.'**
  String get dialogPlainLines;

  /// No description provided for @dialogCasting.
  ///
  /// In en, this message translates to:
  /// **'Assign voices'**
  String get dialogCasting;

  /// No description provided for @dialogUnlabeled.
  ///
  /// In en, this message translates to:
  /// **'Unlabeled lines'**
  String get dialogUnlabeled;

  /// No description provided for @dialogCastHint.
  ///
  /// In en, this message translates to:
  /// **'The editor will show the selected voice names in place of the labels. Appending lines does not generate audio.'**
  String get dialogCastHint;

  /// No description provided for @dialogUnmatched.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Choose a voice for the remaining group} other{Choose voices for the {count} remaining groups}}'**
  String dialogUnmatched(int count);

  /// No description provided for @dialogAppend.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Append 1 line} other{Append {count} lines}}'**
  String dialogAppend(int count);

  /// No description provided for @dialogAppended.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 line to the end of the script.} other{Added {count} lines to the end of the script.}}'**
  String dialogAppended(int count);

  /// No description provided for @dialogLineCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line} other{{count} lines}}'**
  String dialogLineCount(int count);

  /// No description provided for @dialogEditLine.
  ///
  /// In en, this message translates to:
  /// **'Edit line'**
  String get dialogEditLine;

  /// No description provided for @dialogRecastOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Also change the other line that uses the original voice} other{Also change the {count} other lines that use the original voice}}'**
  String dialogRecastOthers(int count);

  /// No description provided for @dialogCastOtherUnassigned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Also assign this voice to the other unassigned line} other{Also assign this voice to the {count} other unassigned lines}}'**
  String dialogCastOtherUnassigned(int count);

  /// No description provided for @dialogRecastWarning.
  ///
  /// In en, this message translates to:
  /// **'All {count} lines will need new audio, including any hidden by filters. Existing audio files will be kept.'**
  String dialogRecastWarning(int count);

  /// No description provided for @dialogEditWarning.
  ///
  /// In en, this message translates to:
  /// **'Changing the text or voice will clear this take from the line. The audio file will be kept.'**
  String get dialogEditWarning;

  /// No description provided for @dialogLineDeleted.
  ///
  /// In en, this message translates to:
  /// **'Line deleted'**
  String get dialogLineDeleted;

  /// No description provided for @dialogDataChanged.
  ///
  /// In en, this message translates to:
  /// **'The line or voice bank changed. Check the current selection and try again.'**
  String get dialogDataChanged;

  /// No description provided for @dialogDeleteProject.
  ///
  /// In en, this message translates to:
  /// **'Delete dialogue project?'**
  String get dialogDeleteProject;

  /// No description provided for @dialogDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete “{name}” and all its lines and timeline clips.'**
  String dialogDeleteWarning(String name);

  /// No description provided for @dialogBankWarning.
  ///
  /// In en, this message translates to:
  /// **'Switching banks will clear all voice assignments and detach audio from every line in “{name}”. The script and original files will be kept.'**
  String dialogBankWarning(String name);

  /// No description provided for @dialogLeaveDraft.
  ///
  /// In en, this message translates to:
  /// **'Leaving will discard the unsent text in the input box.'**
  String get dialogLeaveDraft;

  /// No description provided for @dialogLeaveGeneration.
  ///
  /// In en, this message translates to:
  /// **'Leaving will stop generation. Completed audio will be kept.'**
  String get dialogLeaveGeneration;

  /// No description provided for @dialogSend.
  ///
  /// In en, this message translates to:
  /// **'Send line'**
  String get dialogSend;

  /// No description provided for @dialogSearch.
  ///
  /// In en, this message translates to:
  /// **'Search lines or voices'**
  String get dialogSearch;

  /// No description provided for @dialogNoVoice.
  ///
  /// In en, this message translates to:
  /// **'Needs a voice'**
  String get dialogNoVoice;

  /// No description provided for @dialogFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter lines'**
  String get dialogFilter;

  /// No description provided for @dialogLineActions.
  ///
  /// In en, this message translates to:
  /// **'Line actions'**
  String get dialogLineActions;

  /// No description provided for @dialogGeneratePending.
  ///
  /// In en, this message translates to:
  /// **'Generate pending ({count})'**
  String dialogGeneratePending(int count);

  /// No description provided for @dialogExportSummary.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{Export 1 line.} other{Export {ready} of {total} lines in script order.}}'**
  String dialogExportSummary(int ready, int total);

  /// No description provided for @dialogExportIncomplete.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One line has no available audio and will be skipped.} other{{count} lines have no available audio and will be skipped.}}'**
  String dialogExportIncomplete(int count);

  /// No description provided for @dialogExportAvailable.
  ///
  /// In en, this message translates to:
  /// **'Export available audio'**
  String get dialogExportAvailable;

  /// No description provided for @dialogGap.
  ///
  /// In en, this message translates to:
  /// **'Pause between lines'**
  String get dialogGap;

  /// No description provided for @dialogMixSettings.
  ///
  /// In en, this message translates to:
  /// **'Pauses and fades'**
  String get dialogMixSettings;

  /// No description provided for @dialogIncludeSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Include timed subtitles and script'**
  String get dialogIncludeSubtitles;

  /// No description provided for @dialogFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Save the audio, SRT, VTT and a TXT script with voice names in a new folder. Only exported lines are included.'**
  String get dialogFolderHint;

  /// No description provided for @dialogZipHint.
  ///
  /// In en, this message translates to:
  /// **'Download the audio, SRT, VTT and a TXT script with voice names as one ZIP. Only exported lines are included.'**
  String get dialogZipHint;

  /// No description provided for @dialogSidecarsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved the merged audio, SRT and VTT subtitles, and a TXT script with voice names.'**
  String get dialogSidecarsSaved;

  /// No description provided for @dialogNoAudio.
  ///
  /// In en, this message translates to:
  /// **'No audio is available. Generate the missing lines first.'**
  String get dialogNoAudio;

  /// No description provided for @dialogLastTake.
  ///
  /// In en, this message translates to:
  /// **'Regeneration failed. The previous take is still available.'**
  String get dialogLastTake;

  /// No description provided for @dialogEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start with a script or send a line below.'**
  String get dialogEmpty;

  /// No description provided for @dialogResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get dialogResetFilters;

  /// No description provided for @dialogFileError.
  ///
  /// In en, this message translates to:
  /// **'Could not read the script. Choose a UTF-8 text file.'**
  String get dialogFileError;

  /// No description provided for @dialogEmptyScript.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one line.'**
  String get dialogEmptyScript;

  /// No description provided for @dialogProgress.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{Processed {done} of 1 line} other{Processed {done} of {total} lines}}'**
  String dialogProgress(int done, int total);

  /// No description provided for @videoDubDeleteV1First.
  ///
  /// In en, this message translates to:
  /// **'Delete the V1 clip first; only one source video is allowed.'**
  String get videoDubDeleteV1First;

  /// No description provided for @statusWritingWav.
  ///
  /// In en, this message translates to:
  /// **'Recording WAV'**
  String get statusWritingWav;

  /// No description provided for @novelImported.
  ///
  /// In en, this message translates to:
  /// **'Imported {chapters} chapters, {segments} segments.'**
  String novelImported(Object chapters, Object segments);

  /// No description provided for @novelImportFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Import novel folder'**
  String get novelImportFolderTitle;

  /// No description provided for @uiStopSynthesis.
  ///
  /// In en, this message translates to:
  /// **'Stop synthesis'**
  String get uiStopSynthesis;

  /// No description provided for @uiAudioBuffering.
  ///
  /// In en, this message translates to:
  /// **'Buffering…'**
  String get uiAudioBuffering;

  /// No description provided for @roleReadMode.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get roleReadMode;

  /// No description provided for @roleReviewMode.
  ///
  /// In en, this message translates to:
  /// **'Role review'**
  String get roleReviewMode;

  /// No description provided for @roleCharacters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get roleCharacters;

  /// No description provided for @roleAddCharacter.
  ///
  /// In en, this message translates to:
  /// **'Add character'**
  String get roleAddCharacter;

  /// No description provided for @roleName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get roleName;

  /// No description provided for @roleAliases.
  ///
  /// In en, this message translates to:
  /// **'Aliases (comma separated)'**
  String get roleAliases;

  /// No description provided for @roleDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get roleDescription;

  /// No description provided for @roleNoCharacter.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get roleNoCharacter;

  /// No description provided for @roleVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get roleVoice;

  /// No description provided for @roleDefaultVoice.
  ///
  /// In en, this message translates to:
  /// **'Use project default'**
  String get roleDefaultVoice;

  /// No description provided for @roleChapterOverride.
  ///
  /// In en, this message translates to:
  /// **'Override voice in this chapter'**
  String get roleChapterOverride;

  /// No description provided for @roleSelected.
  ///
  /// In en, this message translates to:
  /// **'Review selected sentence'**
  String get roleSelected;

  /// No description provided for @rolePickSentence.
  ///
  /// In en, this message translates to:
  /// **'Select a sentence to review'**
  String get rolePickSentence;

  /// No description provided for @roleCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get roleCategory;

  /// No description provided for @roleNarrator.
  ///
  /// In en, this message translates to:
  /// **'Narration'**
  String get roleNarrator;

  /// No description provided for @roleDialogue.
  ///
  /// In en, this message translates to:
  /// **'Dialogue'**
  String get roleDialogue;

  /// No description provided for @roleThought.
  ///
  /// In en, this message translates to:
  /// **'Thought'**
  String get roleThought;

  /// No description provided for @roleSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get roleSystem;

  /// No description provided for @roleScope.
  ///
  /// In en, this message translates to:
  /// **'Apply to'**
  String get roleScope;

  /// No description provided for @roleOnlySentence.
  ///
  /// In en, this message translates to:
  /// **'This sentence'**
  String get roleOnlySentence;

  /// No description provided for @roleChapterUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Same character in this chapter, unlocked'**
  String get roleChapterUnlocked;

  /// No description provided for @roleLock.
  ///
  /// In en, this message translates to:
  /// **'Lock manual result'**
  String get roleLock;

  /// No description provided for @roleApply.
  ///
  /// In en, this message translates to:
  /// **'Apply changes'**
  String get roleApply;

  /// No description provided for @roleUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo last annotation edit'**
  String get roleUndo;

  /// No description provided for @rolePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get rolePending;

  /// No description provided for @roleInferred.
  ///
  /// In en, this message translates to:
  /// **'Inferred from context'**
  String get roleInferred;

  /// No description provided for @roleConflict.
  ///
  /// In en, this message translates to:
  /// **'Conflicting evidence'**
  String get roleConflict;

  /// No description provided for @roleConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Manually confirmed'**
  String get roleConfirmed;

  /// No description provided for @roleInstruction.
  ///
  /// In en, this message translates to:
  /// **'Sentence style override (optional)'**
  String get roleInstruction;

  /// No description provided for @roleSentenceVoice.
  ///
  /// In en, this message translates to:
  /// **'Sentence voice override'**
  String get roleSentenceVoice;

  /// No description provided for @roleMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge character'**
  String get roleMerge;

  /// No description provided for @roleMergeInto.
  ///
  /// In en, this message translates to:
  /// **'Merge into'**
  String get roleMergeInto;

  /// No description provided for @roleManualReason.
  ///
  /// In en, this message translates to:
  /// **'Manual review'**
  String get roleManualReason;

  /// No description provided for @roleCached.
  ///
  /// In en, this message translates to:
  /// **'Audio cache ready'**
  String get roleCached;

  /// No description provided for @roleStaleCache.
  ///
  /// In en, this message translates to:
  /// **'Audio needs regeneration'**
  String get roleStaleCache;

  /// No description provided for @roleNoCache.
  ///
  /// In en, this message translates to:
  /// **'Audio not generated'**
  String get roleNoCache;

  /// No description provided for @roleRename.
  ///
  /// In en, this message translates to:
  /// **'Edit character'**
  String get roleRename;

  /// No description provided for @rolePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview selected sentence'**
  String get rolePreview;

  /// No description provided for @rolePendingList.
  ///
  /// In en, this message translates to:
  /// **'Sentences to review'**
  String get rolePendingList;

  /// No description provided for @roleNoPending.
  ///
  /// In en, this message translates to:
  /// **'No pending sentences in this chapter'**
  String get roleNoPending;

  /// No description provided for @roleAnalysisModel.
  ///
  /// In en, this message translates to:
  /// **'Role analysis model (text model ID)'**
  String get roleAnalysisModel;

  /// No description provided for @roleAnalysisProvider.
  ///
  /// In en, this message translates to:
  /// **'Analysis connection'**
  String get roleAnalysisProvider;

  /// No description provided for @roleAnalysisStart.
  ///
  /// In en, this message translates to:
  /// **'Analyze current chapter'**
  String get roleAnalysisStart;

  /// No description provided for @roleAnalysisResume.
  ///
  /// In en, this message translates to:
  /// **'Confirm roster and continue / resume'**
  String get roleAnalysisResume;

  /// No description provided for @roleAnalysisPause.
  ///
  /// In en, this message translates to:
  /// **'Pause analysis'**
  String get roleAnalysisPause;

  /// No description provided for @roleAnalysisFeedback.
  ///
  /// In en, this message translates to:
  /// **'Character or review feedback'**
  String get roleAnalysisFeedback;

  /// No description provided for @roleAnalysisReplan.
  ///
  /// In en, this message translates to:
  /// **'Replan cast with new intent'**
  String get roleAnalysisReplan;

  /// No description provided for @roleAnalysisBudget.
  ///
  /// In en, this message translates to:
  /// **'Current chapter only. Up to 12 analysis requests per run, plus one tool check for an unverified model. Charges may apply. Locked and manually confirmed sentences are preserved.'**
  String get roleAnalysisBudget;

  /// No description provided for @roleAnalysisOffline.
  ///
  /// In en, this message translates to:
  /// **'Configure a connection in Providers before choosing an analysis model.'**
  String get roleAnalysisOffline;

  /// No description provided for @modelDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover models / capabilities'**
  String get modelDiscover;

  /// No description provided for @modelRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh from connection'**
  String get modelRefresh;

  /// No description provided for @modelManual.
  ///
  /// In en, this message translates to:
  /// **'Use this model manually'**
  String get modelManual;

  /// No description provided for @modelUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get modelUnknown;

  /// No description provided for @modelSupported.
  ///
  /// In en, this message translates to:
  /// **'Supported'**
  String get modelSupported;

  /// No description provided for @modelUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported'**
  String get modelUnsupported;

  /// No description provided for @roleToolModelHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a text model with function calling. Unknown models get a short tool check before processing your text.'**
  String get roleToolModelHint;

  /// No description provided for @modelCapabilityHint.
  ///
  /// In en, this message translates to:
  /// **'Catalog facts describe capability. Account availability is verified by actual successful use. No paid probes are automatic.'**
  String get modelCapabilityHint;

  /// No description provided for @modelOverride.
  ///
  /// In en, this message translates to:
  /// **'Override task capability for this route'**
  String get modelOverride;

  /// No description provided for @modelNoModels.
  ///
  /// In en, this message translates to:
  /// **'No cached models. Refresh or enter a model ID.'**
  String get modelNoModels;

  /// No description provided for @roleStagePlan.
  ///
  /// In en, this message translates to:
  /// **'Planning characters'**
  String get roleStagePlan;

  /// No description provided for @roleStageRoster.
  ///
  /// In en, this message translates to:
  /// **'Waiting for roster review'**
  String get roleStageRoster;

  /// No description provided for @roleStageLabel.
  ///
  /// In en, this message translates to:
  /// **'Labeling sentences'**
  String get roleStageLabel;

  /// No description provided for @roleStageValidate.
  ///
  /// In en, this message translates to:
  /// **'Validating labels'**
  String get roleStageValidate;

  /// No description provided for @roleStageReview.
  ///
  /// In en, this message translates to:
  /// **'Reviewing uncertain labels'**
  String get roleStageReview;

  /// No description provided for @roleStageReplan.
  ///
  /// In en, this message translates to:
  /// **'Replanning from feedback'**
  String get roleStageReplan;

  /// No description provided for @roleStagePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get roleStagePaused;

  /// No description provided for @roleStageCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get roleStageCompleted;

  /// No description provided for @roleStageFailed.
  ///
  /// In en, this message translates to:
  /// **'Analysis failed'**
  String get roleStageFailed;

  /// No description provided for @roleAnalysisSentences.
  ///
  /// In en, this message translates to:
  /// **'sentences'**
  String get roleAnalysisSentences;

  /// No description provided for @roleAnalysisCalls.
  ///
  /// In en, this message translates to:
  /// **'calls'**
  String get roleAnalysisCalls;

  /// No description provided for @roleSplitText.
  ///
  /// In en, this message translates to:
  /// **'Split text'**
  String get roleSplitText;

  /// No description provided for @roleSplitTextHelp.
  ///
  /// In en, this message translates to:
  /// **'Select a range to isolate it, or place the cursor at a split point. All text and labels are preserved.'**
  String get roleSplitTextHelp;

  /// No description provided for @roleMergeText.
  ///
  /// In en, this message translates to:
  /// **'Merge text'**
  String get roleMergeText;

  /// No description provided for @roleMergeTextHelp.
  ///
  /// In en, this message translates to:
  /// **'Merge from the current segment through the chosen end. Mixed labels become unassigned and pending. Old audio is retained but no longer used.'**
  String get roleMergeTextHelp;

  /// No description provided for @roleMergeUntil.
  ///
  /// In en, this message translates to:
  /// **'Merge through'**
  String get roleMergeUntil;

  /// No description provided for @roleMergeNewline.
  ///
  /// In en, this message translates to:
  /// **'Insert newlines between segments'**
  String get roleMergeNewline;

  /// No description provided for @roleUndoStructure.
  ///
  /// In en, this message translates to:
  /// **'Undo last text split/merge'**
  String get roleUndoStructure;

  /// No description provided for @roleStyleMatrix.
  ///
  /// In en, this message translates to:
  /// **'Character styles by category'**
  String get roleStyleMatrix;

  /// No description provided for @roleStyleHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave fields empty to inherit defaults. Clear both fields to remove this override.'**
  String get roleStyleHelp;

  /// No description provided for @roleSplitCharacter.
  ///
  /// In en, this message translates to:
  /// **'Split character'**
  String get roleSplitCharacter;

  /// No description provided for @roleSplitCharacterHelp.
  ///
  /// In en, this message translates to:
  /// **'Move selected lines in this chapter to a new character and copy voice bindings. Annotation undo restores attribution and retains the new identity.'**
  String get roleSplitCharacterHelp;

  /// No description provided for @roleIdentityKind.
  ///
  /// In en, this message translates to:
  /// **'Identity type'**
  String get roleIdentityKind;

  /// No description provided for @roleIdentityNamed.
  ///
  /// In en, this message translates to:
  /// **'Named character'**
  String get roleIdentityNamed;

  /// No description provided for @roleIdentityAnonymous.
  ///
  /// In en, this message translates to:
  /// **'Anonymous speaker'**
  String get roleIdentityAnonymous;

  /// No description provided for @roleIdentityGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get roleIdentityGroup;

  /// No description provided for @roleDirectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Each director action runs one bounded model task. Review before applying. Casting preserves bindings; tone handles up to 30 unconfirmed, unlocked segments without delivery instructions.'**
  String get roleDirectionHelp;

  /// No description provided for @roleSuggestCast.
  ///
  /// In en, this message translates to:
  /// **'Suggest voice casting'**
  String get roleSuggestCast;

  /// No description provided for @roleSuggestTone.
  ///
  /// In en, this message translates to:
  /// **'Suggest delivery'**
  String get roleSuggestTone;

  /// No description provided for @roleDirectionReview.
  ///
  /// In en, this message translates to:
  /// **'Review suggestions'**
  String get roleDirectionReview;

  /// No description provided for @roleDirectionEmpty.
  ///
  /// In en, this message translates to:
  /// **'The model returned no applicable suggestions.'**
  String get roleDirectionEmpty;

  /// No description provided for @taskProfiles.
  ///
  /// In en, this message translates to:
  /// **'Task model profiles'**
  String get taskProfiles;

  /// No description provided for @taskProfilesHelp.
  ///
  /// In en, this message translates to:
  /// **'Configure separate connections, models and protocols for analysis, casting, delivery and narration. Narration overrides the novel model/protocol while retaining character voices and references. Unconfigured tasks use existing selections.'**
  String get taskProfilesHelp;

  /// No description provided for @taskSynthesis.
  ///
  /// In en, this message translates to:
  /// **'Novel narration'**
  String get taskSynthesis;

  /// No description provided for @taskProtocol.
  ///
  /// In en, this message translates to:
  /// **'Service protocol'**
  String get taskProtocol;

  /// No description provided for @taskEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Relative endpoint path (blank for protocol default)'**
  String get taskEndpoint;

  /// No description provided for @taskKeyHeader.
  ///
  /// In en, this message translates to:
  /// **'API key header name'**
  String get taskKeyHeader;

  /// No description provided for @taskUseDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore task defaults'**
  String get taskUseDefaults;

  /// No description provided for @modelReadDeclaration.
  ///
  /// In en, this message translates to:
  /// **'Read backend capability declaration'**
  String get modelReadDeclaration;

  /// No description provided for @uiLiveSentencePreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview and save complete audio'**
  String get uiLiveSentencePreview;

  /// No description provided for @roleSceneTitle.
  ///
  /// In en, this message translates to:
  /// **'Scene understanding'**
  String get roleSceneTitle;

  /// No description provided for @roleSceneFirstPerson.
  ///
  /// In en, this message translates to:
  /// **'First-person narrator'**
  String get roleSceneFirstPerson;

  /// No description provided for @roleScenePresent.
  ///
  /// In en, this message translates to:
  /// **'Characters in the scene'**
  String get roleScenePresent;

  /// No description provided for @roleSceneNested.
  ///
  /// In en, this message translates to:
  /// **'Quoted storytellers'**
  String get roleSceneNested;

  /// No description provided for @roleSceneHelp.
  ///
  /// In en, this message translates to:
  /// **'Check these identities with the cast. Use feedback and re-plan to correct the scene before continuing.'**
  String get roleSceneHelp;

  /// No description provided for @roleToolReview.
  ///
  /// In en, this message translates to:
  /// **'Local tool review'**
  String get roleToolReview;

  /// No description provided for @roleToolBudget.
  ///
  /// In en, this message translates to:
  /// **'Per session: up to 3 calls, 20,000 budgeted tokens, 6 local reads, 8 proposals, and 1,600 output tokens per call. Unknown usage stays reserved; resuming keeps the budget.'**
  String get roleToolBudget;

  /// No description provided for @roleToolCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current segment only'**
  String get roleToolCurrent;

  /// No description provided for @roleToolDoubts.
  ///
  /// In en, this message translates to:
  /// **'Chapter doubts (up to 8 segments)'**
  String get roleToolDoubts;

  /// No description provided for @roleToolStart.
  ///
  /// In en, this message translates to:
  /// **'Start a new local review'**
  String get roleToolStart;

  /// No description provided for @roleToolReviewProposals.
  ///
  /// In en, this message translates to:
  /// **'Review character and label proposals'**
  String get roleToolReviewProposals;

  /// No description provided for @roleToolApplyHint.
  ///
  /// In en, this message translates to:
  /// **'Select proposals to apply. Accepted labels remain AI inferred. Text, locked and confirmed labels are protected. Merging moves the listed labels and compatible voice bindings, then removes the source identity.'**
  String get roleToolApplyHint;

  /// No description provided for @roleToolDependency.
  ///
  /// In en, this message translates to:
  /// **'Select the new character proposal required by the label change.'**
  String get roleToolDependency;

  /// No description provided for @roleToolAdd.
  ///
  /// In en, this message translates to:
  /// **'Add character'**
  String get roleToolAdd;

  /// No description provided for @roleToolPatch.
  ///
  /// In en, this message translates to:
  /// **'Change label'**
  String get roleToolPatch;

  /// No description provided for @roleToolMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge identities'**
  String get roleToolMerge;

  /// No description provided for @roleToolReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for review'**
  String get roleToolReady;

  /// No description provided for @roleToolBudgetExhausted.
  ///
  /// In en, this message translates to:
  /// **'Budget exhausted'**
  String get roleToolBudgetExhausted;

  /// No description provided for @roleToolApplied.
  ///
  /// In en, this message translates to:
  /// **'Selected proposals applied'**
  String get roleToolApplied;

  /// No description provided for @roleToolEmpty.
  ///
  /// In en, this message translates to:
  /// **'No changes proposed'**
  String get roleToolEmpty;

  /// No description provided for @roleToolEvidence.
  ///
  /// In en, this message translates to:
  /// **'Text evidence'**
  String get roleToolEvidence;

  /// No description provided for @roleToolAffected.
  ///
  /// In en, this message translates to:
  /// **'Affected segments'**
  String get roleToolAffected;

  /// No description provided for @roleToolReserved.
  ///
  /// In en, this message translates to:
  /// **'Budget usage (including unknown reservations)'**
  String get roleToolReserved;

  /// No description provided for @settingsRoleAi.
  ///
  /// In en, this message translates to:
  /// **'Role assignment AI'**
  String get settingsRoleAi;

  /// No description provided for @settingsRoleAiDescription.
  ///
  /// In en, this message translates to:
  /// **'Shared models, profiles and stage prompts for novels and long text'**
  String get settingsRoleAiDescription;

  /// No description provided for @roleSkillSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a profile and edit each stage prompt. Novel review and long-text role assignment share it; project task settings and explicit model choices take priority. Defaults ship with the app. Restoring the current profile saves immediately. Prompt changes require unfinished analyses to restart.'**
  String get roleSkillSettingsHint;

  /// No description provided for @roleSkillProfile.
  ///
  /// In en, this message translates to:
  /// **'Role profile'**
  String get roleSkillProfile;

  /// No description provided for @roleSkillDefault.
  ///
  /// In en, this message translates to:
  /// **'Built-in default profile'**
  String get roleSkillDefault;

  /// No description provided for @roleSkillClone.
  ///
  /// In en, this message translates to:
  /// **'Duplicate as new profile'**
  String get roleSkillClone;

  /// No description provided for @roleSkillRestoreProfile.
  ///
  /// In en, this message translates to:
  /// **'Restore current profile'**
  String get roleSkillRestoreProfile;

  /// No description provided for @roleSkillProfileName.
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get roleSkillProfileName;

  /// No description provided for @roleSkillUseEntryConnection.
  ///
  /// In en, this message translates to:
  /// **'Use the connection selected in the workspace'**
  String get roleSkillUseEntryConnection;

  /// No description provided for @roleSkillNode.
  ///
  /// In en, this message translates to:
  /// **'Analysis stage'**
  String get roleSkillNode;

  /// No description provided for @roleSkillPrompt.
  ///
  /// In en, this message translates to:
  /// **'Stage prompt'**
  String get roleSkillPrompt;

  /// No description provided for @roleSkillRestoreNode.
  ///
  /// In en, this message translates to:
  /// **'Restore this stage prompt'**
  String get roleSkillRestoreNode;

  /// No description provided for @roleSkillSave.
  ///
  /// In en, this message translates to:
  /// **'Save and activate profiles'**
  String get roleSkillSave;

  /// No description provided for @phaseAutoRoles.
  ///
  /// In en, this message translates to:
  /// **'AI role assignment'**
  String get phaseAutoRoles;

  /// No description provided for @phaseRoleIntent.
  ///
  /// In en, this message translates to:
  /// **'Dubbing intent (optional)'**
  String get phaseRoleIntent;

  /// No description provided for @phaseRoleIntentHint.
  ///
  /// In en, this message translates to:
  /// **'For example: keep the exact text, give characters distinct voices, and keep story quotations with the storyteller.'**
  String get phaseRoleIntentHint;

  /// No description provided for @phaseRoleReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Analysis leaves the project untouched. Review characters, exact text and voices before applying. Unassigned voices remain pending. Applying replaces the current segments; existing audio remains on disk.'**
  String get phaseRoleReviewHint;

  /// No description provided for @phaseRoleAnalyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze and preview'**
  String get phaseRoleAnalyze;

  /// No description provided for @phaseRoleApply.
  ///
  /// In en, this message translates to:
  /// **'Apply roles and voices'**
  String get phaseRoleApply;

  /// No description provided for @phaseRoleUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unresolved speaker'**
  String get phaseRoleUnknown;

  /// No description provided for @phaseRoleNarrator.
  ///
  /// In en, this message translates to:
  /// **'Default narration voice'**
  String get phaseRoleNarrator;

  /// No description provided for @phaseRoleNoVoice.
  ///
  /// In en, this message translates to:
  /// **'Choose a voice later'**
  String get phaseRoleNoVoice;

  /// No description provided for @phaseRoleStatus.
  ///
  /// In en, this message translates to:
  /// **'See the task monitor for analysis progress. Up to 40 calls, cancellable during analysis. Audio synthesis starts separately.'**
  String get phaseRoleStatus;

  /// No description provided for @phaseRoleStale.
  ///
  /// In en, this message translates to:
  /// **'Text, segments, voice bank or role configuration changed. Analyze again.'**
  String get phaseRoleStale;

  /// No description provided for @dubbingMode.
  ///
  /// In en, this message translates to:
  /// **'Dubbing mode'**
  String get dubbingMode;

  /// No description provided for @dubbingModeAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get dubbingModeAutomatic;

  /// No description provided for @dubbingModeStoryteller.
  ///
  /// In en, this message translates to:
  /// **'Storyteller'**
  String get dubbingModeStoryteller;

  /// No description provided for @dubbingModeDramatized.
  ///
  /// In en, this message translates to:
  /// **'Dramatized'**
  String get dubbingModeDramatized;

  /// No description provided for @dubbingModeScript.
  ///
  /// In en, this message translates to:
  /// **'Script & chat'**
  String get dubbingModeScript;

  /// No description provided for @dubbingModeAutomaticHelp.
  ///
  /// In en, this message translates to:
  /// **'Infer roles from viewpoint, speech cues, and context.'**
  String get dubbingModeAutomaticHelp;

  /// No description provided for @dubbingModeStorytellerHelp.
  ///
  /// In en, this message translates to:
  /// **'Keep the storyteller’s voice for quotations within their story.'**
  String get dubbingModeStorytellerHelp;

  /// No description provided for @dubbingModeDramatizedHelp.
  ///
  /// In en, this message translates to:
  /// **'Give clearly attributed quotes their own voices and return to the storyteller afterward.'**
  String get dubbingModeDramatizedHelp;

  /// No description provided for @dubbingModeScriptHelp.
  ///
  /// In en, this message translates to:
  /// **'Use speaker headers or message senders for dialogue and narration for stage directions.'**
  String get dubbingModeScriptHelp;

  /// No description provided for @phaseRoleEditSegment.
  ///
  /// In en, this message translates to:
  /// **'Edit assignment'**
  String get phaseRoleEditSegment;

  /// No description provided for @phaseRoleModelEvidence.
  ///
  /// In en, this message translates to:
  /// **'Original AI reasoning'**
  String get phaseRoleModelEvidence;

  /// No description provided for @phaseRoleContext.
  ///
  /// In en, this message translates to:
  /// **'Show context'**
  String get phaseRoleContext;

  /// No description provided for @phaseRolePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous segment'**
  String get phaseRolePrevious;

  /// No description provided for @phaseRoleFollowing.
  ///
  /// In en, this message translates to:
  /// **'Next segment'**
  String get phaseRoleFollowing;

  /// No description provided for @phaseRoleCategory.
  ///
  /// In en, this message translates to:
  /// **'Segment category'**
  String get phaseRoleCategory;

  /// No description provided for @phaseRoleSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get phaseRoleSpeaker;

  /// No description provided for @phaseRoleNoCharacter.
  ///
  /// In en, this message translates to:
  /// **'No character assigned'**
  String get phaseRoleNoCharacter;

  /// No description provided for @phaseRoleAddCharacter.
  ///
  /// In en, this message translates to:
  /// **'Add character'**
  String get phaseRoleAddCharacter;

  /// No description provided for @phaseRoleCharacterName.
  ///
  /// In en, this message translates to:
  /// **'Character name'**
  String get phaseRoleCharacterName;

  /// No description provided for @phaseRoleNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name that is not already in use'**
  String get phaseRoleNameRequired;

  /// No description provided for @phaseRoleSegments.
  ///
  /// In en, this message translates to:
  /// **'Segments'**
  String get phaseRoleSegments;

  /// No description provided for @phaseRoleVoices.
  ///
  /// In en, this message translates to:
  /// **'Character voices'**
  String get phaseRoleVoices;

  /// No description provided for @phaseRoleNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Needs review'**
  String get phaseRoleNeedsReview;

  /// No description provided for @phaseRoleSearch.
  ///
  /// In en, this message translates to:
  /// **'Search text or characters'**
  String get phaseRoleSearch;

  /// No description provided for @phaseRoleVoiceHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a voice for all segments of a character. You can also assign voices later in the generation list.'**
  String get phaseRoleVoiceHelp;

  /// No description provided for @phaseRoleNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching segments.'**
  String get phaseRoleNoMatches;

  /// No description provided for @phaseRoleEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited manually'**
  String get phaseRoleEdited;

  /// No description provided for @phaseRolePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review role assignments'**
  String get phaseRolePreviewTitle;

  /// No description provided for @phaseRoleStop.
  ///
  /// In en, this message translates to:
  /// **'Stop analysis'**
  String get phaseRoleStop;

  /// No description provided for @phaseRoleStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get phaseRoleStopping;

  /// No description provided for @phaseRoleStopped.
  ///
  /// In en, this message translates to:
  /// **'Analysis stopped. You can adjust your settings and try again.'**
  String get phaseRoleStopped;

  /// No description provided for @phaseRolePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing text…'**
  String get phaseRolePreparing;

  /// No description provided for @phaseRoleAdjustIntent.
  ///
  /// In en, this message translates to:
  /// **'Adjust dubbing intent'**
  String get phaseRoleAdjustIntent;

  /// No description provided for @phaseRoleBackToPreview.
  ///
  /// In en, this message translates to:
  /// **'Back to preview'**
  String get phaseRoleBackToPreview;

  /// No description provided for @phaseRoleLengthLimit.
  ///
  /// In en, this message translates to:
  /// **'This text exceeds 360 segments or 64,000 UTF-16 units. Analyze it in shorter sections.'**
  String get phaseRoleLengthLimit;

  /// No description provided for @phaseRoleConnectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Connection and model'**
  String get phaseRoleConnectionSettings;

  /// No description provided for @phaseRoleRestoreSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Restore AI suggestion'**
  String get phaseRoleRestoreSuggestion;

  /// No description provided for @roleAnalysisPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'AI role assignment'**
  String get roleAnalysisPanelTitle;

  /// No description provided for @roleAnalysisApproveRoster.
  ///
  /// In en, this message translates to:
  /// **'Confirm cast and assign lines'**
  String get roleAnalysisApproveRoster;

  /// No description provided for @roleAnalysisResumeShort.
  ///
  /// In en, this message translates to:
  /// **'Resume analysis'**
  String get roleAnalysisResumeShort;

  /// No description provided for @roleAnalysisRestart.
  ///
  /// In en, this message translates to:
  /// **'Analyze again'**
  String get roleAnalysisRestart;

  /// No description provided for @roleAnalysisRosterHint.
  ///
  /// In en, this message translates to:
  /// **'Check the cast and scene below before assigning lines.'**
  String get roleAnalysisRosterHint;

  /// No description provided for @rolePollOnlyUncertain.
  ///
  /// In en, this message translates to:
  /// **'Only uncertain segments'**
  String get rolePollOnlyUncertain;

  /// No description provided for @roleNoUncertain.
  ///
  /// In en, this message translates to:
  /// **'No uncertain segments in this chapter.'**
  String get roleNoUncertain;

  /// No description provided for @phaseRoleReviewSummary.
  ///
  /// In en, this message translates to:
  /// **'{total} segments · {uncertain} to review · {missing} voice groups unassigned'**
  String phaseRoleReviewSummary(int total, int uncertain, int missing);

  /// No description provided for @phaseRoleReplaceExisting.
  ///
  /// In en, this message translates to:
  /// **'Applying replaces {count} existing segments. The script and generated audio files are retained.'**
  String phaseRoleReplaceExisting(int count);

  /// No description provided for @phaseRoleKeepUncertain.
  ///
  /// In en, this message translates to:
  /// **'{count} segments still need review. Go back to edit, or apply their current assignments.'**
  String phaseRoleKeepUncertain(int count);

  /// No description provided for @phaseRoleInputSummary.
  ///
  /// In en, this message translates to:
  /// **'Detected {count} semantic segments. Analysis uses up to 40 model calls, plus one tool check for an unverified model.'**
  String phaseRoleInputSummary(int count);

  /// No description provided for @phaseRoleProgress.
  ///
  /// In en, this message translates to:
  /// **'{processed}/{total} segments processed · {calls} calls started'**
  String phaseRoleProgress(int processed, int total, int calls);

  /// No description provided for @roleShowMorePending.
  ///
  /// In en, this message translates to:
  /// **'Show more segments to review'**
  String get roleShowMorePending;

  /// No description provided for @playbackLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop playback'**
  String get playbackLoop;

  /// No description provided for @playbackLoopOn.
  ///
  /// In en, this message translates to:
  /// **'Loop on'**
  String get playbackLoopOn;

  /// No description provided for @playbackDownload.
  ///
  /// In en, this message translates to:
  /// **'Download audio'**
  String get playbackDownload;

  /// No description provided for @playbackMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More playback actions'**
  String get playbackMoreActions;

  /// No description provided for @navSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Transcribe & Translate'**
  String get navSubtitles;

  /// No description provided for @transcribeFromAudio.
  ///
  /// In en, this message translates to:
  /// **'Transcribe the audio into the reference text'**
  String get transcribeFromAudio;

  /// No description provided for @transcribeNeedsStt.
  ///
  /// In en, this message translates to:
  /// **'Enable a provider with speech-to-text (e.g. OpenAI, ElevenLabs) to transcribe'**
  String get transcribeNeedsStt;

  /// No description provided for @transcribeFilled.
  ///
  /// In en, this message translates to:
  /// **'Reference text filled from the audio. Review it, then save.'**
  String get transcribeFilled;

  /// No description provided for @transcribeFailed.
  ///
  /// In en, this message translates to:
  /// **'Transcription failed: {error}'**
  String transcribeFailed(String error);

  /// No description provided for @liveModeRealtime.
  ///
  /// In en, this message translates to:
  /// **'Live call'**
  String get liveModeRealtime;

  /// No description provided for @liveModeCompanion.
  ///
  /// In en, this message translates to:
  /// **'AI companion'**
  String get liveModeCompanion;

  /// No description provided for @liveModeRealtimeHint.
  ///
  /// In en, this message translates to:
  /// **'Talk in real time with a Realtime model, like a phone call'**
  String get liveModeRealtimeHint;

  /// No description provided for @liveModeCompanionHint.
  ///
  /// In en, this message translates to:
  /// **'An LLM answers with tools; the character\'\'s own voice speaks'**
  String get liveModeCompanionHint;

  /// No description provided for @liveNeedsRealtime.
  ///
  /// In en, this message translates to:
  /// **'Needs a provider with a Realtime model (e.g. OpenAI)'**
  String get liveNeedsRealtime;

  /// No description provided for @liveNeedsCompanion.
  ///
  /// In en, this message translates to:
  /// **'Needs a language model (LLM) service'**
  String get liveNeedsCompanion;

  /// No description provided for @liveStateIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get liveStateIdle;

  /// No description provided for @liveStateConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get liveStateConnecting;

  /// No description provided for @liveStateListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get liveStateListening;

  /// No description provided for @liveStateThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking'**
  String get liveStateThinking;

  /// No description provided for @liveStateSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Speaking'**
  String get liveStateSpeaking;

  /// No description provided for @liveSettings.
  ///
  /// In en, this message translates to:
  /// **'Character live settings'**
  String get liveSettings;

  /// No description provided for @livePersona.
  ///
  /// In en, this message translates to:
  /// **'Persona'**
  String get livePersona;

  /// No description provided for @livePersonaHint.
  ///
  /// In en, this message translates to:
  /// **'How the character thinks and talks. Empty uses the voice name, description and instruction.'**
  String get livePersonaHint;

  /// No description provided for @liveRealtimeVoice.
  ///
  /// In en, this message translates to:
  /// **'Realtime voice'**
  String get liveRealtimeVoice;

  /// No description provided for @liveDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get liveDefault;

  /// No description provided for @liveAllowInterrupt.
  ///
  /// In en, this message translates to:
  /// **'Allow interrupting (headphones)'**
  String get liveAllowInterrupt;

  /// No description provided for @liveAllowInterruptHint.
  ///
  /// In en, this message translates to:
  /// **'Keeps the microphone open while the character speaks. Without headphones it would hear itself.'**
  String get liveAllowInterruptHint;

  /// No description provided for @subtitlePickMedia.
  ///
  /// In en, this message translates to:
  /// **'Choose a video or audio file'**
  String get subtitlePickMedia;

  /// No description provided for @subtitleSourceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Spoken language'**
  String get subtitleSourceLanguage;

  /// No description provided for @subtitleSourceLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'Optional, e.g. ja. Empty = detect'**
  String get subtitleSourceLanguageHint;

  /// No description provided for @subtitleTargetLanguage.
  ///
  /// In en, this message translates to:
  /// **'Translate to'**
  String get subtitleTargetLanguage;

  /// No description provided for @subtitleNoTranslation.
  ///
  /// In en, this message translates to:
  /// **'No translation (transcript only)'**
  String get subtitleNoTranslation;

  /// No description provided for @subtitleContext.
  ///
  /// In en, this message translates to:
  /// **'Context for the translator'**
  String get subtitleContext;

  /// No description provided for @subtitleContextHint.
  ///
  /// In en, this message translates to:
  /// **'Title, names, genre or glossary'**
  String get subtitleContextHint;

  /// No description provided for @subtitleFormat.
  ///
  /// In en, this message translates to:
  /// **'Output format'**
  String get subtitleFormat;

  /// No description provided for @subtitleModeOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get subtitleModeOriginal;

  /// No description provided for @subtitleModeTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get subtitleModeTranslation;

  /// No description provided for @subtitleModeBilingual.
  ///
  /// In en, this message translates to:
  /// **'Bilingual'**
  String get subtitleModeBilingual;

  /// No description provided for @subtitleRun.
  ///
  /// In en, this message translates to:
  /// **'Transcribe'**
  String get subtitleRun;

  /// No description provided for @subtitleExport.
  ///
  /// In en, this message translates to:
  /// **'Export subtitles'**
  String get subtitleExport;

  /// No description provided for @subtitleSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {path}'**
  String subtitleSaved(String path);

  /// No description provided for @subtitlePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get subtitlePreview;

  /// No description provided for @subtitleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick a file and run to see the subtitles here.'**
  String get subtitleEmpty;

  /// No description provided for @subtitleMissingCapability.
  ///
  /// In en, this message translates to:
  /// **'not available'**
  String get subtitleMissingCapability;

  /// No description provided for @subtitleStageDecoding.
  ///
  /// In en, this message translates to:
  /// **'Decoding'**
  String get subtitleStageDecoding;

  /// No description provided for @subtitleStageDetecting.
  ///
  /// In en, this message translates to:
  /// **'Detecting speech'**
  String get subtitleStageDetecting;

  /// No description provided for @subtitleStageTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing'**
  String get subtitleStageTranscribing;

  /// No description provided for @subtitleStageTranslating.
  ///
  /// In en, this message translates to:
  /// **'Translating'**
  String get subtitleStageTranslating;

  /// No description provided for @subtitleStageDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get subtitleStageDone;

  /// No description provided for @subtitleOpen.
  ///
  /// In en, this message translates to:
  /// **'Import subtitles'**
  String get subtitleOpen;

  /// No description provided for @subtitleOpenHint.
  ///
  /// In en, this message translates to:
  /// **'SRT, VTT, LRC, TXT or a Neiroha JSON draft'**
  String get subtitleOpenHint;

  /// No description provided for @subtitleDraft.
  ///
  /// In en, this message translates to:
  /// **'Save bilingual draft'**
  String get subtitleDraft;

  /// No description provided for @subtitleDraftHint.
  ///
  /// In en, this message translates to:
  /// **'Keep original text, translations and timing in a JSON file. Open it with Import subtitles.'**
  String get subtitleDraftHint;

  /// No description provided for @subtitleDraftError.
  ///
  /// In en, this message translates to:
  /// **'This file is not a valid Neiroha subtitle draft.'**
  String get subtitleDraftError;

  /// No description provided for @subtitleEncoding.
  ///
  /// In en, this message translates to:
  /// **'Could not decode the subtitles. Save as UTF-8 or UTF-16 with a BOM and try again.'**
  String get subtitleEncoding;

  /// No description provided for @subtitleSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Skipped 1 unreadable entry. Check the source file before continuing.} other{Skipped {count} unreadable entries. Check the source file before continuing.}}'**
  String subtitleSkipped(int count);

  /// No description provided for @subtitleSplitTranslation.
  ///
  /// In en, this message translates to:
  /// **'Use the first line as the original and the rest as its translation'**
  String get subtitleSplitTranslation;

  /// No description provided for @subtitleReplaceCurrent.
  ///
  /// In en, this message translates to:
  /// **'Replace the current subtitles?'**
  String get subtitleReplaceCurrent;

  /// No description provided for @subtitleReplaceWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This replaces the current cue and its edit history. Save a draft first if needed.} other{This replaces all {count} cues and their edit history. Save a draft first if needed.}}'**
  String subtitleReplaceWarning(int count);

  /// No description provided for @subtitleEditTimeline.
  ///
  /// In en, this message translates to:
  /// **'Edit subtitles'**
  String get subtitleEditTimeline;

  /// No description provided for @subtitleStartBlank.
  ///
  /// In en, this message translates to:
  /// **'Add a subtitle'**
  String get subtitleStartBlank;

  /// No description provided for @subtitleReadyLocal.
  ///
  /// In en, this message translates to:
  /// **'Edit or translate an existing file without transcribing it again. Local edits and export work offline.'**
  String get subtitleReadyLocal;

  /// No description provided for @subtitlePaste.
  ///
  /// In en, this message translates to:
  /// **'Paste subtitles or text'**
  String get subtitlePaste;

  /// No description provided for @subtitlePasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste SRT, VTT, LRC or one line of text per cue.'**
  String get subtitlePasteHint;

  /// No description provided for @subtitlePasted.
  ///
  /// In en, this message translates to:
  /// **'Pasted text'**
  String get subtitlePasted;

  /// No description provided for @subtitlePlain.
  ///
  /// In en, this message translates to:
  /// **'One cue per line'**
  String get subtitlePlain;

  /// No description provided for @subtitleDuration.
  ///
  /// In en, this message translates to:
  /// **'Seconds per line'**
  String get subtitleDuration;

  /// No description provided for @subtitleDurationHint.
  ///
  /// In en, this message translates to:
  /// **'Blank lines are skipped. Timing starts at zero.'**
  String get subtitleDurationHint;

  /// No description provided for @subtitleBadDuration.
  ///
  /// In en, this message translates to:
  /// **'Use a positive duration. Total time must be less than 10,000 hours.'**
  String get subtitleBadDuration;

  /// No description provided for @subtitlePasteError.
  ///
  /// In en, this message translates to:
  /// **'No cues found. Check the timing or choose one cue per line.'**
  String get subtitlePasteError;

  /// No description provided for @subtitleTextFormat.
  ///
  /// In en, this message translates to:
  /// **'Text format'**
  String get subtitleTextFormat;

  /// No description provided for @subtitleAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get subtitleAuto;

  /// No description provided for @subtitleTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Create subtitles from text'**
  String get subtitleTextTitle;

  /// No description provided for @subtitleEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a script or timed subtitles. Review the timings and translations before importing.'**
  String get subtitleEmptyHint;

  /// No description provided for @subtitleFirstLine.
  ///
  /// In en, this message translates to:
  /// **'Original text is required.'**
  String get subtitleFirstLine;

  /// No description provided for @subtitleTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cue} other{{count} cues}}'**
  String subtitleTotal(int count);

  /// No description provided for @subtitleMatches.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total}'**
  String subtitleMatches(int shown, int total);

  /// No description provided for @subtitleTranslated.
  ///
  /// In en, this message translates to:
  /// **'{count} translated'**
  String subtitleTranslated(int count);

  /// No description provided for @subtitleRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get subtitleRedo;

  /// No description provided for @subtitleSearch.
  ///
  /// In en, this message translates to:
  /// **'Search original or translation'**
  String get subtitleSearch;

  /// No description provided for @subtitleOverlap.
  ///
  /// In en, this message translates to:
  /// **'{count} overlapping cues'**
  String subtitleOverlap(int count);

  /// No description provided for @subtitleOverlapOnly.
  ///
  /// In en, this message translates to:
  /// **'Show overlapping cues only'**
  String get subtitleOverlapOnly;

  /// No description provided for @subtitleTrim.
  ///
  /// In en, this message translates to:
  /// **'Review overlaps'**
  String get subtitleTrim;

  /// No description provided for @subtitleTrimHint.
  ///
  /// In en, this message translates to:
  /// **'Selected cues will end when the next cue starts. Review the whole file, including filtered cues. Uncheck any intentional overlap.'**
  String get subtitleTrimHint;

  /// No description provided for @subtitleTrimSmart.
  ///
  /// In en, this message translates to:
  /// **'Preselected when trimming at most 500 ms leaves at least 250 ms. Cues with the same start are left alone.'**
  String get subtitleTrimSmart;

  /// No description provided for @subtitleTrimNone.
  ///
  /// In en, this message translates to:
  /// **'These cues start together. Adjust them individually if needed.'**
  String get subtitleTrimNone;

  /// No description provided for @subtitleTrimAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get subtitleTrimAll;

  /// No description provided for @subtitleTrimClear.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get subtitleTrimClear;

  /// No description provided for @subtitleTrimApply.
  ///
  /// In en, this message translates to:
  /// **'Trim {count}'**
  String subtitleTrimApply(int count);

  /// No description provided for @subtitleTrimBy.
  ///
  /// In en, this message translates to:
  /// **'Shorten by {ms} ms'**
  String subtitleTrimBy(int ms);

  /// No description provided for @subtitleLocalDraft.
  ///
  /// In en, this message translates to:
  /// **'Local draft'**
  String get subtitleLocalDraft;

  /// No description provided for @subtitleAutoOn.
  ///
  /// In en, this message translates to:
  /// **'Autosave on'**
  String get subtitleAutoOn;

  /// No description provided for @subtitleAutoBusy.
  ///
  /// In en, this message translates to:
  /// **'Saving local draft…'**
  String get subtitleAutoBusy;

  /// No description provided for @subtitleLocalHint.
  ///
  /// In en, this message translates to:
  /// **'Keep one draft in this app or browser. It contains text, translations and timing. Media, file paths and model settings are excluded. Export a JSON file for a separate backup.'**
  String get subtitleLocalHint;

  /// No description provided for @subtitleLocalHow.
  ///
  /// In en, this message translates to:
  /// **'Only edits to this timeline update the draft. Opening a different file or transcribing new media stops autosave. Removing all cues keeps the last nonempty copy.'**
  String get subtitleLocalHow;

  /// No description provided for @subtitleLocalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local draft yet. Import or add a cue to enable autosave.'**
  String get subtitleLocalEmpty;

  /// No description provided for @subtitleLocalStart.
  ///
  /// In en, this message translates to:
  /// **'Save and enable autosave'**
  String get subtitleLocalStart;

  /// No description provided for @subtitleLocalReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace local draft'**
  String get subtitleLocalReplace;

  /// No description provided for @subtitleLocalReplaceHint.
  ///
  /// In en, this message translates to:
  /// **'Your current subtitles will replace the saved draft and turn on autosave. This cannot be undone.'**
  String get subtitleLocalReplaceHint;

  /// No description provided for @subtitleLocalPause.
  ///
  /// In en, this message translates to:
  /// **'Stop autosave'**
  String get subtitleLocalPause;

  /// No description provided for @subtitleLocalPaused.
  ///
  /// In en, this message translates to:
  /// **'Autosave stopped. The saved draft is still available.'**
  String get subtitleLocalPaused;

  /// No description provided for @subtitleLocalResume.
  ///
  /// In en, this message translates to:
  /// **'Resume editing'**
  String get subtitleLocalResume;

  /// No description provided for @subtitleLocalRemove.
  ///
  /// In en, this message translates to:
  /// **'Delete local draft'**
  String get subtitleLocalRemove;

  /// No description provided for @subtitleLocalRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Delete the saved draft and stop autosave? Your open subtitles and exported files will stay unchanged.'**
  String get subtitleLocalRemoveHint;

  /// No description provided for @subtitleLocalBad.
  ///
  /// In en, this message translates to:
  /// **'The saved draft could not be read. Your open subtitles are safe.'**
  String get subtitleLocalBad;

  /// No description provided for @subtitleLocalChanged.
  ///
  /// In en, this message translates to:
  /// **'A different session changed the draft. Autosave stopped to protect both versions. Open Local draft to review it.'**
  String get subtitleLocalChanged;

  /// No description provided for @subtitleLocalError.
  ///
  /// In en, this message translates to:
  /// **'Cannot access the local draft. Autosave is off. Save a JSON copy of your edits.'**
  String get subtitleLocalError;

  /// No description provided for @subtitleAutoError.
  ///
  /// In en, this message translates to:
  /// **'Autosave stopped'**
  String get subtitleAutoError;

  /// No description provided for @subtitleLocalStored.
  ///
  /// In en, this message translates to:
  /// **'Local draft saved. Autosave is on for these subtitles.'**
  String get subtitleLocalStored;

  /// No description provided for @subtitleLocalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Local draft deleted'**
  String get subtitleLocalDeleted;

  /// No description provided for @subtitleResumeHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Resume this draft with autosave enabled. This replaces the open cue and its undo history.} other{Resume this draft with autosave enabled. This replaces all {count} open cues and their undo history.}}'**
  String subtitleResumeHint(int count);

  /// No description provided for @subtitleShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all cues'**
  String get subtitleShowAll;

  /// No description provided for @subtitleClockHint.
  ///
  /// In en, this message translates to:
  /// **'Enter seconds or mm:ss.SSS. Hours are optional.'**
  String get subtitleClockHint;

  /// No description provided for @subtitleClockError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid time, for example 1.250 or 01:02.003.'**
  String get subtitleClockError;

  /// No description provided for @subtitleShift.
  ///
  /// In en, this message translates to:
  /// **'Shift all timings'**
  String get subtitleShift;

  /// No description provided for @subtitleShiftHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Use a negative value for an earlier cue or a positive value for a later one.} other{Use a negative value for earlier subtitles or a positive value for later ones. All {count} cues move together.}}'**
  String subtitleShiftHint(int count);

  /// No description provided for @subtitleShiftMs.
  ///
  /// In en, this message translates to:
  /// **'Offset (ms)'**
  String get subtitleShiftMs;

  /// No description provided for @subtitleShiftError.
  ///
  /// In en, this message translates to:
  /// **'Enter whole milliseconds. No cue can start before zero or end past the time limit.'**
  String get subtitleShiftError;

  /// No description provided for @subtitleReplace.
  ///
  /// In en, this message translates to:
  /// **'Find and replace'**
  String get subtitleReplace;

  /// No description provided for @subtitleFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get subtitleFind;

  /// No description provided for @subtitleReplacement.
  ///
  /// In en, this message translates to:
  /// **'Replace with'**
  String get subtitleReplacement;

  /// No description provided for @subtitlePreviewChanges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Preview changes to 1 cue} other{Preview changes to {count} cues}}'**
  String subtitlePreviewChanges(int count);

  /// No description provided for @subtitleEmptyResult.
  ///
  /// In en, this message translates to:
  /// **'This would empty cue {index}. Change the replacement text.'**
  String subtitleEmptyResult(int index);

  /// No description provided for @subtitleReplaceHint.
  ///
  /// In en, this message translates to:
  /// **'Literal search, ignoring case. Applies to the entire file, including hidden cues.'**
  String get subtitleReplaceHint;

  /// No description provided for @subtitleWillExport.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exports the cue even when it is filtered out.} other{Exports all {count} cues in time order, including hidden ones.}}'**
  String subtitleWillExport(int count);

  /// No description provided for @subtitleFallback.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 untranslated cue will use the original text.} other{{count} untranslated cues will use the original text.}}'**
  String subtitleFallback(int count);

  /// No description provided for @subtitleLyricsHint.
  ///
  /// In en, this message translates to:
  /// **'LRC keeps start times only and joins line breaks with spaces.'**
  String get subtitleLyricsHint;

  /// No description provided for @subtitleCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy subtitles'**
  String get subtitleCopy;

  /// No description provided for @subtitleCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied the full subtitle file.'**
  String get subtitleCopied;

  /// No description provided for @subtitleTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate subtitles'**
  String get subtitleTranslate;

  /// No description provided for @subtitleTranslateMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Fill 1 missing translation} other{Fill {count} missing translations}}'**
  String subtitleTranslateMissing(int count);

  /// No description provided for @subtitleTranslateAll.
  ///
  /// In en, this message translates to:
  /// **'Translate all'**
  String get subtitleTranslateAll;

  /// No description provided for @subtitleTranslationWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This will replace 1 existing translation. You can undo this change.} other{Translating all will replace {count} existing translations. You can undo this change.}}'**
  String subtitleTranslationWarning(int count);

  /// No description provided for @subtitleTranslationModelHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Select a language model to translate the text. No speech recognition needed.'**
  String get subtitleTranslationModelHint;

  /// No description provided for @subtitleTranscribeAgain.
  ///
  /// In en, this message translates to:
  /// **'Transcribe again'**
  String get subtitleTranscribeAgain;

  /// No description provided for @subtitleNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech was detected. The current subtitles have been kept.'**
  String get subtitleNoSpeech;

  /// No description provided for @subtitleVideoChanged.
  ///
  /// In en, this message translates to:
  /// **'The project changed during import. Reopen the file to review the latest cues.'**
  String get subtitleVideoChanged;

  /// No description provided for @subtitleEditSource.
  ///
  /// In en, this message translates to:
  /// **'Subtitle file'**
  String get subtitleEditSource;

  /// No description provided for @subtitleGenerateSource.
  ///
  /// In en, this message translates to:
  /// **'Audio or video'**
  String get subtitleGenerateSource;

  /// No description provided for @subtitleAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Translation options'**
  String get subtitleAdvanced;

  /// No description provided for @subtitleSetup.
  ///
  /// In en, this message translates to:
  /// **'To translate, enable a language model in AI Services. You can edit and export offline.'**
  String get subtitleSetup;

  /// No description provided for @subtitleMediaSetup.
  ///
  /// In en, this message translates to:
  /// **'To transcribe, enable speech recognition and voice activity detection in AI Services.'**
  String get subtitleMediaSetup;

  /// No description provided for @subtitleInputs.
  ///
  /// In en, this message translates to:
  /// **'File & models'**
  String get subtitleInputs;

  /// No description provided for @subtitleMissingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} untranslated'**
  String subtitleMissingCount(int count);

  /// No description provided for @subtitleMissingOnly.
  ///
  /// In en, this message translates to:
  /// **'Show untranslated cues only'**
  String get subtitleMissingOnly;

  /// No description provided for @subtitleJoin.
  ///
  /// In en, this message translates to:
  /// **'Merge with next cue'**
  String get subtitleJoin;

  /// No description provided for @subtitleJoinConfirm.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get subtitleJoinConfirm;

  /// No description provided for @subtitleSplit.
  ///
  /// In en, this message translates to:
  /// **'Split cue'**
  String get subtitleSplit;

  /// No description provided for @subtitleSplitAt.
  ///
  /// In en, this message translates to:
  /// **'Split at'**
  String get subtitleSplitAt;

  /// No description provided for @subtitleSplitBounds.
  ///
  /// In en, this message translates to:
  /// **'Enter a time between the start and the end.'**
  String get subtitleSplitBounds;

  /// No description provided for @subtitleSplitFirst.
  ///
  /// In en, this message translates to:
  /// **'First cue'**
  String get subtitleSplitFirst;

  /// No description provided for @subtitleSplitSecond.
  ///
  /// In en, this message translates to:
  /// **'Second cue'**
  String get subtitleSplitSecond;

  /// No description provided for @subtitleMore.
  ///
  /// In en, this message translates to:
  /// **'More actions for cue {number}'**
  String subtitleMore(int number);

  /// No description provided for @subtitleJoinOriginal.
  ///
  /// In en, this message translates to:
  /// **'One translation is missing. Its original text is included below. You can edit it before merging.'**
  String get subtitleJoinOriginal;

  /// No description provided for @subtitleJoinRange.
  ///
  /// In en, this message translates to:
  /// **'Cues #{first} and #{second} will become one, including any gap. Check the text and timings before merging.'**
  String subtitleJoinRange(int first, int second);

  /// No description provided for @subtitleSplitHint.
  ///
  /// In en, this message translates to:
  /// **'Adjust the timing and both parts. The end of the first cue becomes the start of the second.'**
  String get subtitleSplitHint;

  /// No description provided for @subtitleSplitTooShort.
  ///
  /// In en, this message translates to:
  /// **'The cue must last at least 2 ms to split.'**
  String get subtitleSplitTooShort;

  /// No description provided for @subtitleAlignEnd.
  ///
  /// In en, this message translates to:
  /// **'End at the next cue’s start ({time})'**
  String subtitleAlignEnd(String time);

  /// No description provided for @subtitleNavigation.
  ///
  /// In en, this message translates to:
  /// **'Go to cue {number}'**
  String subtitleNavigation(int number);

  /// No description provided for @subtitleChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese (Simplified)'**
  String get subtitleChinese;

  /// No description provided for @subtitleEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get subtitleEnglish;

  /// No description provided for @subtitleJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get subtitleJapanese;

  /// No description provided for @subtitleKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get subtitleKorean;

  /// No description provided for @subtitleFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get subtitleFrench;

  /// No description provided for @subtitleGerman.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get subtitleGerman;

  /// No description provided for @subtitleSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get subtitleSpanish;

  /// No description provided for @subtitleRussian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get subtitleRussian;

  /// No description provided for @subtitleToDub.
  ///
  /// In en, this message translates to:
  /// **'Send to Video Dub'**
  String get subtitleToDub;

  /// No description provided for @subtitleToDubHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 cue with its original timing. Existing cues stay in place. No audio is generated.} other{Add {count} cues with their exact timings. Existing cues stay in place. No audio is generated.}}'**
  String subtitleToDubHint(int count);

  /// No description provided for @subtitleDubAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Added 1 cue to “{name}”. Open the project in Video Dub.} other{Added {count} cues to “{name}”. Open the project in Video Dub.}}'**
  String subtitleDubAdded(int count, String name);

  /// No description provided for @subtitleDubTarget.
  ///
  /// In en, this message translates to:
  /// **'Destination project'**
  String get subtitleDubTarget;

  /// No description provided for @subtitleDubOutput.
  ///
  /// In en, this message translates to:
  /// **'Text for dubbing'**
  String get subtitleDubOutput;

  /// No description provided for @subtitleDubBoth.
  ///
  /// In en, this message translates to:
  /// **'Both lines will be spoken. For a single language, select Original or Translation.'**
  String get subtitleDubBoth;

  /// No description provided for @videoCueChanged.
  ///
  /// In en, this message translates to:
  /// **'This cue changed. Check the latest version and try again.'**
  String get videoCueChanged;

  /// No description provided for @videoClearWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This removes the only cue, even if it is hidden. The audio file stays on disk. You can undo from the confirmation bar.} other{This removes all {count} cues, including hidden ones. The audio files stay on disk. You can undo from the confirmation bar.}}'**
  String videoClearWarning(int count);

  /// No description provided for @videoRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Removed 1 cue} other{Removed {count} cues}}'**
  String videoRemoved(int count);

  /// No description provided for @videoRestored.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Restored 1 cue} other{Restored {count} cues}}'**
  String videoRestored(int count);

  /// No description provided for @videoUndoBlocked.
  ///
  /// In en, this message translates to:
  /// **'The project changed. No newer cues were replaced.'**
  String get videoUndoBlocked;

  /// No description provided for @videoStopAndLeave.
  ///
  /// In en, this message translates to:
  /// **'Stop and leave'**
  String get videoStopAndLeave;

  /// No description provided for @videoLeaving.
  ///
  /// In en, this message translates to:
  /// **'Stop generating and return to projects? Completed takes and edits are saved.'**
  String get videoLeaving;

  /// No description provided for @videoExportWait.
  ///
  /// In en, this message translates to:
  /// **'An export is in progress. Please let it finish before leaving.'**
  String get videoExportWait;

  /// No description provided for @videoAutoSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get videoAutoSaved;

  /// No description provided for @videoWebAudio.
  ///
  /// In en, this message translates to:
  /// **'Export WAV'**
  String get videoWebAudio;

  /// No description provided for @videoWebFiles.
  ///
  /// In en, this message translates to:
  /// **'Download subtitle and audio ZIP'**
  String get videoWebFiles;

  /// No description provided for @videoShowPreview.
  ///
  /// In en, this message translates to:
  /// **'Show preview'**
  String get videoShowPreview;

  /// No description provided for @videoShowTracks.
  ///
  /// In en, this message translates to:
  /// **'Show tracks'**
  String get videoShowTracks;

  /// No description provided for @videoRestart.
  ///
  /// In en, this message translates to:
  /// **'Return to start'**
  String get videoRestart;

  /// No description provided for @videoPlay.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get videoPlay;

  /// No description provided for @videoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause video'**
  String get videoPause;

  /// No description provided for @videoMute.
  ///
  /// In en, this message translates to:
  /// **'Mute original audio'**
  String get videoMute;

  /// No description provided for @videoUnmute.
  ///
  /// In en, this message translates to:
  /// **'Enable original audio'**
  String get videoUnmute;

  /// No description provided for @videoSyncOn.
  ///
  /// In en, this message translates to:
  /// **'Play dubbed cues with the video'**
  String get videoSyncOn;

  /// No description provided for @videoSyncOff.
  ///
  /// In en, this message translates to:
  /// **'Stop playing dubbed cues with the video'**
  String get videoSyncOff;

  /// No description provided for @videoCaptionOn.
  ///
  /// In en, this message translates to:
  /// **'Show subtitles in the preview'**
  String get videoCaptionOn;

  /// No description provided for @videoCaptionOff.
  ///
  /// In en, this message translates to:
  /// **'Hide preview subtitles'**
  String get videoCaptionOff;

  /// No description provided for @videoPreviewHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a cue to preview it, or import a video on the timeline.'**
  String get videoPreviewHelp;

  /// No description provided for @videoTrackVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get videoTrackVideo;

  /// No description provided for @videoTrackOriginal.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get videoTrackOriginal;

  /// No description provided for @videoTrackAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get videoTrackAudio;

  /// No description provided for @videoTimelineSummary.
  ///
  /// In en, this message translates to:
  /// **'{cues, plural, =1{1 cue} other{{cues} cues}} · {clips, plural, =1{1 clip} other{{clips} clips}}'**
  String videoTimelineSummary(int cues, int clips);

  /// No description provided for @videoFitAll.
  ///
  /// In en, this message translates to:
  /// **'Fit the whole timeline'**
  String get videoFitAll;

  /// No description provided for @videoSourceBusy.
  ///
  /// In en, this message translates to:
  /// **'Importing media…'**
  String get videoSourceBusy;

  /// No description provided for @videoImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read this media file. Check the file or try another format.'**
  String get videoImportFailed;

  /// No description provided for @videoRemoveClip.
  ///
  /// In en, this message translates to:
  /// **'Remove from timeline'**
  String get videoRemoveClip;

  /// No description provided for @videoRemovePair.
  ///
  /// In en, this message translates to:
  /// **'Remove the video and linked original audio from this project? Subtitles, other audio and the original file will stay in place.'**
  String get videoRemovePair;

  /// No description provided for @videoRemoveAudio.
  ///
  /// In en, this message translates to:
  /// **'Remove this audio clip? The original file will stay in place.'**
  String get videoRemoveAudio;

  /// No description provided for @videoSpoken.
  ///
  /// In en, this message translates to:
  /// **'Generated audio available'**
  String get videoSpoken;

  /// No description provided for @videoNeedsVoice.
  ///
  /// In en, this message translates to:
  /// **'Choose a voice from this bank'**
  String get videoNeedsVoice;

  /// No description provided for @videoSyncCount.
  ///
  /// In en, this message translates to:
  /// **'Adjusted {changed, plural, =1{1 cue} other{{changed} cues}}. Skipped {skipped, plural, =1{1 unavailable or changed cue} other{{skipped} unavailable or changed cues}}.'**
  String videoSyncCount(int changed, int skipped);

  /// No description provided for @videoBatchProgress.
  ///
  /// In en, this message translates to:
  /// **'Generated {done} of {total} · {failed} failed'**
  String videoBatchProgress(int done, int total, int failed);

  /// No description provided for @videoClipFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not generate this cue. Check the voice and service settings.'**
  String get videoClipFailure;

  /// No description provided for @videoStopMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Stopped. Kept 1 completed clip.} other{Stopped. Kept {count} completed clips.}}'**
  String videoStopMessage(int count);

  /// No description provided for @videoMissingAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio file missing. Generate this cue to restore it.'**
  String get videoMissingAudio;

  /// No description provided for @videoSearch.
  ///
  /// In en, this message translates to:
  /// **'Search cues or voices'**
  String get videoSearch;

  /// No description provided for @videoFailedOnly.
  ///
  /// In en, this message translates to:
  /// **'Failed cues'**
  String get videoFailedOnly;

  /// No description provided for @videoBundleContents.
  ///
  /// In en, this message translates to:
  /// **'Includes SRT, WebVTT, a TSV list and individual audio files. Every subtitle is retained.'**
  String get videoBundleContents;

  /// No description provided for @videoBundleDone.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 cue} other{{total} cues}} · {copied, plural, =1{1 audio file} other{{copied} audio files}} · {missing} without audio'**
  String videoBundleDone(int total, int copied, int missing);

  /// No description provided for @videoExportVoices.
  ///
  /// In en, this message translates to:
  /// **'Dubbed cues · {ready} of {total}'**
  String videoExportVoices(int ready, int total);

  /// No description provided for @videoExportSound.
  ///
  /// In en, this message translates to:
  /// **'Imported clips · {count} available'**
  String videoExportSound(int count);

  /// No description provided for @videoExportSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 audio clip is unavailable and will be skipped.} other{{count} audio clips are unavailable and will be skipped.}}'**
  String videoExportSkipped(int count);

  /// No description provided for @videoExportOriginal.
  ///
  /// In en, this message translates to:
  /// **'Include the original soundtrack'**
  String get videoExportOriginal;

  /// No description provided for @videoExportSilent.
  ///
  /// In en, this message translates to:
  /// **'This video has no audio track.'**
  String get videoExportSilent;

  /// No description provided for @videoExportSrt.
  ///
  /// In en, this message translates to:
  /// **'Save an SRT file alongside the video'**
  String get videoExportSrt;

  /// No description provided for @videoUniqueOutput.
  ///
  /// In en, this message translates to:
  /// **'If a name is taken, a number is added to keep the existing files.'**
  String get videoUniqueOutput;

  /// No description provided for @videoUniqueFolder.
  ///
  /// In en, this message translates to:
  /// **'Each export goes into its own new folder.'**
  String get videoUniqueFolder;

  /// No description provided for @videoExportDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get videoExportDownload;

  /// No description provided for @videoChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get videoChooseFolder;

  /// No description provided for @videoBundleProgress.
  ///
  /// In en, this message translates to:
  /// **'Preparing subtitles and audio…'**
  String get videoBundleProgress;

  /// No description provided for @videoSourceMissing.
  ///
  /// In en, this message translates to:
  /// **'The source video is missing. Its soundtrack will be skipped.'**
  String get videoSourceMissing;

  /// No description provided for @videoNothingToMix.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one audio source.'**
  String get videoNothingToMix;

  /// No description provided for @videoInProgress.
  ///
  /// In en, this message translates to:
  /// **'Generating audio'**
  String get videoInProgress;

  /// No description provided for @videoUnassignedOnly.
  ///
  /// In en, this message translates to:
  /// **'Without a voice'**
  String get videoUnassignedOnly;

  /// No description provided for @videoPendingOnly.
  ///
  /// In en, this message translates to:
  /// **'Needs audio'**
  String get videoPendingOnly;

  /// No description provided for @videoAllCues.
  ///
  /// In en, this message translates to:
  /// **'All cues'**
  String get videoAllCues;

  /// No description provided for @videoGenerateSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Generate 1 visible cue} other{Generate {count} visible cues}}'**
  String videoGenerateSelected(int count);

  /// No description provided for @videoAssignVisible.
  ///
  /// In en, this message translates to:
  /// **'Assign voice to visible cues'**
  String get videoAssignVisible;

  /// No description provided for @videoVoiceHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Change the voice for 1 visible cue. You will need to generate its audio again. The previous audio file is kept.} other{Change the voice for {count} visible cues. Changed cues will need new audio. Previous audio files are kept.}}'**
  String videoVoiceHint(int count);

  /// No description provided for @videoVoiceAssigned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Voice changed on 1 cue.} other{Voice changed on {count} cues.}}'**
  String videoVoiceAssigned(int count);

  /// No description provided for @videoNoChange.
  ///
  /// In en, this message translates to:
  /// **'The selected voice is already assigned.'**
  String get videoNoChange;

  /// No description provided for @modalityText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get modalityText;

  /// No description provided for @modalityImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get modalityImage;

  /// No description provided for @modalityAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get modalityAudio;

  /// No description provided for @modalityVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get modalityVideo;

  /// No description provided for @modalityPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get modalityPdf;

  /// No description provided for @llmThinkUnknown.
  ///
  /// In en, this message translates to:
  /// **'Thinking ?'**
  String get llmThinkUnknown;

  /// No description provided for @llmThinkNone.
  ///
  /// In en, this message translates to:
  /// **'No thinking'**
  String get llmThinkNone;

  /// No description provided for @llmThinkLevelsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Thinking (levels unknown)'**
  String get llmThinkLevelsUnknown;

  /// No description provided for @llmThinkLevels.
  ///
  /// In en, this message translates to:
  /// **'Thinking {count} levels {from}→{to}'**
  String llmThinkLevels(int count, String from, String to);

  /// No description provided for @llmThinkCanDisable.
  ///
  /// In en, this message translates to:
  /// **', can turn off'**
  String get llmThinkCanDisable;

  /// No description provided for @llmThinkDefault.
  ///
  /// In en, this message translates to:
  /// **'Default: {level}'**
  String llmThinkDefault(String level);

  /// No description provided for @llmThinkModes.
  ///
  /// In en, this message translates to:
  /// **'Modes: {modes}'**
  String llmThinkModes(String modes);

  /// No description provided for @llmTools.
  ///
  /// In en, this message translates to:
  /// **'Tool calling'**
  String get llmTools;

  /// No description provided for @llmToolsNo.
  ///
  /// In en, this message translates to:
  /// **'No tool calling'**
  String get llmToolsNo;

  /// No description provided for @llmToolsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Tool calling ?'**
  String get llmToolsUnknown;

  /// No description provided for @llmToolsParallel.
  ///
  /// In en, this message translates to:
  /// **'Can call several tools in one turn'**
  String get llmToolsParallel;

  /// No description provided for @llmInputsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Input ?'**
  String get llmInputsUnknown;

  /// No description provided for @llmSchema.
  ///
  /// In en, this message translates to:
  /// **'JSON schema'**
  String get llmSchema;

  /// No description provided for @llmContext.
  ///
  /// In en, this message translates to:
  /// **'{tokens} context'**
  String llmContext(String tokens);

  /// No description provided for @llmSourceCatalog.
  ///
  /// In en, this message translates to:
  /// **'Built-in catalog'**
  String get llmSourceCatalog;

  /// No description provided for @llmSourceAccount.
  ///
  /// In en, this message translates to:
  /// **'Found in this account'**
  String get llmSourceAccount;

  /// No description provided for @llmSourceUnlisted.
  ///
  /// In en, this message translates to:
  /// **'Built-in catalog · not listed by this account'**
  String get llmSourceUnlisted;

  /// No description provided for @llmPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Language models · {provider}'**
  String llmPickerTitle(String provider);

  /// No description provided for @llmPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search, or type a model ID'**
  String get llmPickerSearch;

  /// No description provided for @llmPickerToolsOnly.
  ///
  /// In en, this message translates to:
  /// **'Tool calling only'**
  String get llmPickerToolsOnly;

  /// No description provided for @llmPickerLoading.
  ///
  /// In en, this message translates to:
  /// **'Reading the model list…'**
  String get llmPickerLoading;

  /// No description provided for @llmPickerFound.
  ///
  /// In en, this message translates to:
  /// **'The account lists {count} models; traits come from the public catalog.'**
  String llmPickerFound(int count);

  /// No description provided for @llmPickerDenied.
  ///
  /// In en, this message translates to:
  /// **'Credentials rejected: {error}'**
  String llmPickerDenied(String error);

  /// No description provided for @llmPickerOffline.
  ///
  /// In en, this message translates to:
  /// **'No model list from this provider; showing the built-in catalog.'**
  String get llmPickerOffline;

  /// No description provided for @llmPickerUse.
  ///
  /// In en, this message translates to:
  /// **'Use {id}'**
  String llmPickerUse(String id);

  /// No description provided for @llmNeedsToolsNo.
  ///
  /// In en, this message translates to:
  /// **'This model cannot call tools; role analysis needs tool calling.'**
  String get llmNeedsToolsNo;

  /// No description provided for @llmNeedsToolsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Tool calling unknown; one small test request runs before the first analysis.'**
  String get llmNeedsToolsUnknown;

  /// No description provided for @llmProviderDisabled.
  ///
  /// In en, this message translates to:
  /// **'(disabled)'**
  String get llmProviderDisabled;

  /// No description provided for @llmProviderHint.
  ///
  /// In en, this message translates to:
  /// **'Only providers that offer a language model are listed'**
  String get llmProviderHint;

  /// No description provided for @voiceFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Filter voices'**
  String get voiceFilterHint;

  /// No description provided for @voiceMoreHidden.
  ///
  /// In en, this message translates to:
  /// **'{count} more — type to filter'**
  String voiceMoreHidden(int count);

  /// No description provided for @voiceEngineVoices.
  ///
  /// In en, this message translates to:
  /// **'{engine} voices'**
  String voiceEngineVoices(String engine);

  /// No description provided for @navMusic.
  ///
  /// In en, this message translates to:
  /// **'Song Studio'**
  String get navMusic;

  /// No description provided for @musicModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get musicModel;

  /// No description provided for @musicTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get musicTitle;

  /// No description provided for @musicTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Untitled song'**
  String get musicTitleHint;

  /// No description provided for @musicPrompt.
  ///
  /// In en, this message translates to:
  /// **'Style & arrangement'**
  String get musicPrompt;

  /// No description provided for @musicPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Genre, mood, instruments, vocalist, tempo, length…'**
  String get musicPromptHint;

  /// No description provided for @musicLyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get musicLyrics;

  /// No description provided for @musicLyricsHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to let the model write them. Section tags such as [Verse] and [Chorus] shape the song.'**
  String get musicLyricsHint;

  /// No description provided for @musicInstrumental.
  ///
  /// In en, this message translates to:
  /// **'Instrumental (no vocals)'**
  String get musicInstrumental;

  /// No description provided for @musicLossless.
  ///
  /// In en, this message translates to:
  /// **'Lossless WAV when the model offers it'**
  String get musicLossless;

  /// No description provided for @musicImages.
  ///
  /// In en, this message translates to:
  /// **'Reference images'**
  String get musicImages;

  /// No description provided for @musicAddImage.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get musicAddImage;

  /// No description provided for @musicGenerate.
  ///
  /// In en, this message translates to:
  /// **'Compose'**
  String get musicGenerate;

  /// No description provided for @musicGenerating.
  ///
  /// In en, this message translates to:
  /// **'Composing… {seconds}s'**
  String musicGenerating(int seconds);

  /// No description provided for @musicNoModel.
  ///
  /// In en, this message translates to:
  /// **'No enabled provider offers song generation. Add a Google Gemini provider.'**
  String get musicNoModel;

  /// No description provided for @musicEmpty.
  ///
  /// In en, this message translates to:
  /// **'Generated songs appear here.'**
  String get musicEmpty;

  /// No description provided for @musicShowInFolder.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get musicShowInFolder;

  /// No description provided for @musicSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get musicSaveAs;

  /// No description provided for @musicDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get musicDelete;

  /// No description provided for @musicReuse.
  ///
  /// In en, this message translates to:
  /// **'Reuse settings'**
  String get musicReuse;

  /// No description provided for @musicNoLyrics.
  ///
  /// In en, this message translates to:
  /// **'Instrumental, no lyrics.'**
  String get musicNoLyrics;

  /// No description provided for @musicWatermark.
  ///
  /// In en, this message translates to:
  /// **'Lyria audio carries an inaudible SynthID watermark.'**
  String get musicWatermark;

  /// No description provided for @musicSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String musicSaved(String path);

  /// No description provided for @liveRealtimeModel.
  ///
  /// In en, this message translates to:
  /// **'Realtime model'**
  String get liveRealtimeModel;

  /// No description provided for @chainTitle.
  ///
  /// In en, this message translates to:
  /// **'Processing chain'**
  String get chainTitle;

  /// No description provided for @chainHint.
  ///
  /// In en, this message translates to:
  /// **'Steps wrap the TTS of this character like chained functions: text steps rewrite the line first, voice conversion re-voices the audio after. Applies wherever the character speaks.'**
  String get chainHint;

  /// No description provided for @chainInput.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get chainInput;

  /// No description provided for @chainOutput.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get chainOutput;

  /// No description provided for @chainAdd.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get chainAdd;

  /// No description provided for @chainTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate (LLM)'**
  String get chainTranslate;

  /// No description provided for @chainRewrite.
  ///
  /// In en, this message translates to:
  /// **'Rewrite (LLM)'**
  String get chainRewrite;

  /// No description provided for @chainConvert.
  ///
  /// In en, this message translates to:
  /// **'Voice conversion'**
  String get chainConvert;

  /// No description provided for @chainTranslateTo.
  ///
  /// In en, this message translates to:
  /// **'Translate → {language}'**
  String chainTranslateTo(String language);

  /// No description provided for @chainConvertTo.
  ///
  /// In en, this message translates to:
  /// **'Re-voice → {voice}'**
  String chainConvertTo(String voice);

  /// No description provided for @chainTargetLanguage.
  ///
  /// In en, this message translates to:
  /// **'Target language'**
  String get chainTargetLanguage;

  /// No description provided for @chainTargetLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Japanese, English, Cantonese'**
  String get chainTargetLanguageHint;

  /// No description provided for @chainInstruction.
  ///
  /// In en, this message translates to:
  /// **'Instruction'**
  String get chainInstruction;

  /// No description provided for @chainInstructionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Say it in a calm, old-fashioned tone and keep it short.'**
  String get chainInstructionHint;

  /// No description provided for @chainTargetVoice.
  ///
  /// In en, this message translates to:
  /// **'Target voice'**
  String get chainTargetVoice;

  /// No description provided for @chainModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get chainModel;

  /// No description provided for @chainNoModels.
  ///
  /// In en, this message translates to:
  /// **'No enabled provider offers this capability yet.'**
  String get chainNoModels;

  /// No description provided for @chainNeedsSetup.
  ///
  /// In en, this message translates to:
  /// **'Needs setup'**
  String get chainNeedsSetup;

  /// No description provided for @chainNoStreaming.
  ///
  /// In en, this message translates to:
  /// **'Voice conversion runs sentence by sentence: playback starts once the first sentence is converted. On the web, converters that only return files convert the whole line first.'**
  String get chainNoStreaming;

  /// No description provided for @retireBadge.
  ///
  /// In en, this message translates to:
  /// **'Retires {date}'**
  String retireBadge(Object date);

  /// No description provided for @retireHint.
  ///
  /// In en, this message translates to:
  /// **'{model} stops working on {date}. Switch to {replacement}.'**
  String retireHint(Object model, Object date, Object replacement);

  /// No description provided for @retireHintNoReplacement.
  ///
  /// In en, this message translates to:
  /// **'{model} stops working on {date}. Pick a model from another provider.'**
  String retireHintNoReplacement(Object model, Object date);

  /// No description provided for @retireBanner.
  ///
  /// In en, this message translates to:
  /// **'{count} characters use models that stop working on {date} ({days} days left).'**
  String retireBanner(Object count, Object date, Object days);

  /// No description provided for @retireMigrate.
  ///
  /// In en, this message translates to:
  /// **'Migrate'**
  String get retireMigrate;

  /// No description provided for @retireMigrateTitle.
  ///
  /// In en, this message translates to:
  /// **'Move characters to replacement models?'**
  String get retireMigrateTitle;

  /// No description provided for @retireMigrateManual.
  ///
  /// In en, this message translates to:
  /// **'No replacement runs here; change these in the character inspector:'**
  String get retireMigrateManual;

  /// No description provided for @retireMigrated.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} characters.'**
  String retireMigrated(Object count);

  /// No description provided for @retireSwitchTo.
  ///
  /// In en, this message translates to:
  /// **'Switch to {model}'**
  String retireSwitchTo(Object model);

  /// No description provided for @retireLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get retireLater;

  /// No description provided for @retireBannerPast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 character uses a model} other{{count} characters use models}} that stopped working on {date}.'**
  String retireBannerPast(int count, Object date);

  /// No description provided for @retireNotice.
  ///
  /// In en, this message translates to:
  /// **'Some speech models stop working on {date} ({days, plural, =1{1 day} other{{days} days}} left)'**
  String retireNotice(Object date, int days);

  /// No description provided for @retireNoticePast.
  ///
  /// In en, this message translates to:
  /// **'Some speech models stopped working on {date}'**
  String retireNoticePast(Object date);

  /// No description provided for @retireNoticeModels.
  ///
  /// In en, this message translates to:
  /// **'Affected: {models}.'**
  String retireNoticeModels(Object models);

  /// No description provided for @retireNoticeUses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 character on this connection still uses them.} other{{count} characters on this connection still use them.}}'**
  String retireNoticeUses(int count);

  /// No description provided for @retireNoticeDefault.
  ///
  /// In en, this message translates to:
  /// **'The default model of this connection is {model}.'**
  String retireNoticeDefault(Object model);

  /// No description provided for @retireNoticeClear.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this connection uses them, so there is nothing to change.'**
  String get retireNoticeClear;

  /// No description provided for @retireNoticeOfficial.
  ///
  /// In en, this message translates to:
  /// **'This adapter cannot run the replacement, {model}. Add an OpenAI TTS (Official) connection and move the characters there.'**
  String retireNoticeOfficial(Object model);

  /// No description provided for @chainTrim.
  ///
  /// In en, this message translates to:
  /// **'Trim silence'**
  String get chainTrim;

  /// No description provided for @chainVerify.
  ///
  /// In en, this message translates to:
  /// **'ASR check'**
  String get chainVerify;

  /// No description provided for @chainTrimHint.
  ///
  /// In en, this message translates to:
  /// **'Cuts silence at both ends of each sentence and shortens pauses longer than 0.35 s.'**
  String get chainTrimHint;

  /// No description provided for @chainVerifyHint.
  ///
  /// In en, this message translates to:
  /// **'Transcribes what was spoken, compares it with the line and lists skipped words. Playback is not delayed.'**
  String get chainVerifyHint;

  /// No description provided for @chainVerifyLanguage.
  ///
  /// In en, this message translates to:
  /// **'Recognition language (optional)'**
  String get chainVerifyLanguage;

  /// No description provided for @chainCheckMissing.
  ///
  /// In en, this message translates to:
  /// **'Heard {score}% · missing: {missing}'**
  String chainCheckMissing(Object score, Object missing);

  /// No description provided for @chainCheckClean.
  ///
  /// In en, this message translates to:
  /// **'Heard {score}% · nothing missing'**
  String chainCheckClean(Object score);

  /// No description provided for @chainCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'ASR check failed: {error}'**
  String chainCheckFailed(Object error);

  /// No description provided for @chainCheckNone.
  ///
  /// In en, this message translates to:
  /// **'No ASR check yet; preview the character to run one.'**
  String get chainCheckNone;

  /// No description provided for @settingsAiCapabilities.
  ///
  /// In en, this message translates to:
  /// **'AI capabilities'**
  String get settingsAiCapabilities;

  /// No description provided for @settingsAiCapabilitiesDescription.
  ///
  /// In en, this message translates to:
  /// **'Default models, per-capability limits and added models'**
  String get settingsAiCapabilitiesDescription;

  /// No description provided for @capLlm.
  ///
  /// In en, this message translates to:
  /// **'Language model'**
  String get capLlm;

  /// No description provided for @capTts.
  ///
  /// In en, this message translates to:
  /// **'Speech synthesis'**
  String get capTts;

  /// No description provided for @capStt.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition'**
  String get capStt;

  /// No description provided for @capRealtime.
  ///
  /// In en, this message translates to:
  /// **'Realtime voice'**
  String get capRealtime;

  /// No description provided for @capTranslate.
  ///
  /// In en, this message translates to:
  /// **'Speech translation'**
  String get capTranslate;

  /// No description provided for @capVc.
  ///
  /// In en, this message translates to:
  /// **'Voice conversion'**
  String get capVc;

  /// No description provided for @capVad.
  ///
  /// In en, this message translates to:
  /// **'Voice activity'**
  String get capVad;

  /// No description provided for @capMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get capMusic;

  /// No description provided for @capDefaultModel.
  ///
  /// In en, this message translates to:
  /// **'Default model'**
  String get capDefaultModel;

  /// No description provided for @capAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic (first available)'**
  String get capAutomatic;

  /// No description provided for @capConnections.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get capConnections;

  /// No description provided for @capNoConnections.
  ///
  /// In en, this message translates to:
  /// **'No enabled connection offers this capability.'**
  String get capNoConnections;

  /// No description provided for @capLimits.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get capLimits;

  /// No description provided for @capLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'{capability} limits · {connection}'**
  String capLimitsTitle(Object capability, Object connection);

  /// No description provided for @capLimitsHint.
  ///
  /// In en, this message translates to:
  /// **'Leave a field empty to inherit the connection limit. Each capability queues on its own, so language-model calls do not take speech slots.'**
  String get capLimitsHint;

  /// No description provided for @capInherited.
  ///
  /// In en, this message translates to:
  /// **'Inherited'**
  String get capInherited;

  /// No description provided for @capConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Concurrent requests'**
  String get capConcurrency;

  /// No description provided for @capRpm.
  ///
  /// In en, this message translates to:
  /// **'Requests / minute'**
  String get capRpm;

  /// No description provided for @capRpd.
  ///
  /// In en, this message translates to:
  /// **'Requests / day'**
  String get capRpd;

  /// No description provided for @capTpm.
  ///
  /// In en, this message translates to:
  /// **'Tokens / minute'**
  String get capTpm;

  /// No description provided for @capTpd.
  ///
  /// In en, this message translates to:
  /// **'Tokens / day'**
  String get capTpd;

  /// No description provided for @capAddModel.
  ///
  /// In en, this message translates to:
  /// **'Add model'**
  String get capAddModel;

  /// No description provided for @capModelId.
  ///
  /// In en, this message translates to:
  /// **'Model id'**
  String get capModelId;

  /// No description provided for @capDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name (optional)'**
  String get capDisplayName;

  /// No description provided for @capModelRejected.
  ///
  /// In en, this message translates to:
  /// **'This connection cannot open model {model}.'**
  String capModelRejected(Object model);

  /// No description provided for @capOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get capOff;

  /// No description provided for @capAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get capAll;

  /// No description provided for @inspectorTabBasic.
  ///
  /// In en, this message translates to:
  /// **'Basics'**
  String get inspectorTabBasic;

  /// No description provided for @inspectorTabVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get inspectorTabVoice;

  /// No description provided for @provTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get provTabOverview;

  /// No description provided for @provCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get provCapabilities;

  /// No description provided for @provCapUse.
  ///
  /// In en, this message translates to:
  /// **'Use {capability} on this connection'**
  String provCapUse(Object capability);

  /// No description provided for @provCapOffHint.
  ///
  /// In en, this message translates to:
  /// **'{capability} is off here; features will not route to this connection.'**
  String provCapOffHint(Object capability);

  /// No description provided for @provConnectionOff.
  ///
  /// In en, this message translates to:
  /// **'This connection is turned off. Switch it on in the list before features use its models.'**
  String get provConnectionOff;

  /// No description provided for @provSetDefault.
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get provSetDefault;

  /// No description provided for @provIsDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get provIsDefault;

  /// No description provided for @provSourceAdded.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get provSourceAdded;

  /// No description provided for @provSourceFetched.
  ///
  /// In en, this message translates to:
  /// **'Fetched from the account'**
  String get provSourceFetched;

  /// No description provided for @provDiscoverLlm.
  ///
  /// In en, this message translates to:
  /// **'Discover from account'**
  String get provDiscoverLlm;

  /// No description provided for @provOtherModels.
  ///
  /// In en, this message translates to:
  /// **'Other fetched models'**
  String get provOtherModels;

  /// No description provided for @provCheckAll.
  ///
  /// In en, this message translates to:
  /// **'Check capabilities'**
  String get provCheckAll;

  /// No description provided for @provHealthOk.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get provHealthOk;

  /// No description provided for @provHealthFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get provHealthFailed;

  /// No description provided for @provHealthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get provHealthUnavailable;

  /// No description provided for @provHealthUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get provHealthUnknown;

  /// No description provided for @provHealthNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get provHealthNotChecked;

  /// No description provided for @provHealthSome.
  ///
  /// In en, this message translates to:
  /// **'Some capabilities failed: {list}'**
  String provHealthSome(Object list);

  /// No description provided for @provLimitsConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection limits'**
  String get provLimitsConnection;

  /// No description provided for @provLimitsPerCapability.
  ///
  /// In en, this message translates to:
  /// **'Per capability'**
  String get provLimitsPerCapability;

  /// No description provided for @provAddPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a provider'**
  String get provAddPick;

  /// No description provided for @provAddHint.
  ///
  /// In en, this message translates to:
  /// **'Fill in the address and key on the Overview tab after creating it, then check its capabilities.'**
  String get provAddHint;

  /// No description provided for @featPresetVoices.
  ///
  /// In en, this message translates to:
  /// **'Preset voices'**
  String get featPresetVoices;

  /// No description provided for @featInstructions.
  ///
  /// In en, this message translates to:
  /// **'Style instructions'**
  String get featInstructions;

  /// No description provided for @featStreamingOutput.
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get featStreamingOutput;

  /// No description provided for @featCloudClone.
  ///
  /// In en, this message translates to:
  /// **'Cloud cloning'**
  String get featCloudClone;

  /// No description provided for @featZeroShotClone.
  ///
  /// In en, this message translates to:
  /// **'Zero-shot cloning'**
  String get featZeroShotClone;

  /// No description provided for @featFileTranscription.
  ///
  /// In en, this message translates to:
  /// **'File transcription'**
  String get featFileTranscription;

  /// No description provided for @featStreamingTranscription.
  ///
  /// In en, this message translates to:
  /// **'Streaming transcription'**
  String get featStreamingTranscription;

  /// No description provided for @featWordTimestamps.
  ///
  /// In en, this message translates to:
  /// **'Word timestamps'**
  String get featWordTimestamps;

  /// No description provided for @featDiarization.
  ///
  /// In en, this message translates to:
  /// **'Speaker labels'**
  String get featDiarization;

  /// No description provided for @featLanguageDetection.
  ///
  /// In en, this message translates to:
  /// **'Language detection'**
  String get featLanguageDetection;

  /// No description provided for @featKeywords.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get featKeywords;

  /// No description provided for @featAudioOutput.
  ///
  /// In en, this message translates to:
  /// **'Audio output'**
  String get featAudioOutput;

  /// No description provided for @featTextOutput.
  ///
  /// In en, this message translates to:
  /// **'Text output'**
  String get featTextOutput;

  /// No description provided for @featToolCalls.
  ///
  /// In en, this message translates to:
  /// **'Tool calls'**
  String get featToolCalls;

  /// No description provided for @featServerVad.
  ///
  /// In en, this message translates to:
  /// **'Server VAD'**
  String get featServerVad;

  /// No description provided for @featInputTranscription.
  ///
  /// In en, this message translates to:
  /// **'Input transcript'**
  String get featInputTranscription;

  /// No description provided for @featSourceTranscript.
  ///
  /// In en, this message translates to:
  /// **'Source transcript'**
  String get featSourceTranscript;

  /// No description provided for @featStructuredOutput.
  ///
  /// In en, this message translates to:
  /// **'Structured output'**
  String get featStructuredOutput;

  /// No description provided for @featReasoning.
  ///
  /// In en, this message translates to:
  /// **'Reasoning'**
  String get featReasoning;

  /// No description provided for @featVocals.
  ///
  /// In en, this message translates to:
  /// **'Vocals'**
  String get featVocals;

  /// No description provided for @featTimedLyrics.
  ///
  /// In en, this message translates to:
  /// **'Timed lyrics'**
  String get featTimedLyrics;

  /// No description provided for @featImagePrompt.
  ///
  /// In en, this message translates to:
  /// **'Image prompt'**
  String get featImagePrompt;

  /// No description provided for @featLosslessOutput.
  ///
  /// In en, this message translates to:
  /// **'Lossless output'**
  String get featLosslessOutput;

  /// No description provided for @featZeroShot.
  ///
  /// In en, this message translates to:
  /// **'Zero-shot'**
  String get featZeroShot;

  /// No description provided for @featLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get featLocal;

  /// No description provided for @sidebarExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get sidebarExpand;

  /// No description provided for @sidebarCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get sidebarCollapse;

  /// No description provided for @musicSearch.
  ///
  /// In en, this message translates to:
  /// **'Search songs'**
  String get musicSearch;

  /// No description provided for @musicCount.
  ///
  /// In en, this message translates to:
  /// **'{count} songs'**
  String musicCount(Object count);

  /// No description provided for @musicNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No song matches.'**
  String get musicNoMatch;

  /// No description provided for @musicStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get musicStyle;

  /// No description provided for @musicGenre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get musicGenre;

  /// No description provided for @musicMood.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get musicMood;

  /// No description provided for @musicInstruments.
  ///
  /// In en, this message translates to:
  /// **'Instruments'**
  String get musicInstruments;

  /// No description provided for @musicVoice.
  ///
  /// In en, this message translates to:
  /// **'Vocals'**
  String get musicVoice;

  /// No description provided for @musicTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get musicTempo;

  /// No description provided for @musicStyleHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a tag to add it to the style; tap again to remove it.'**
  String get musicStyleHint;

  /// No description provided for @musicLyricsStats.
  ///
  /// In en, this message translates to:
  /// **'{lines} lines · {chars} characters'**
  String musicLyricsStats(Object lines, Object chars);

  /// No description provided for @musicOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get musicOptions;

  /// No description provided for @musicNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get musicNowPlaying;

  /// No description provided for @musicPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get musicPlay;

  /// No description provided for @musicPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get musicPause;

  /// No description provided for @musicLyricsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get musicLyricsTitle;

  /// No description provided for @musicSeekHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a timed line to jump there.'**
  String get musicSeekHint;

  /// No description provided for @musicGenPop.
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get musicGenPop;

  /// No description provided for @musicGenRock.
  ///
  /// In en, this message translates to:
  /// **'Rock'**
  String get musicGenRock;

  /// No description provided for @musicGenElectronic.
  ///
  /// In en, this message translates to:
  /// **'Electronic'**
  String get musicGenElectronic;

  /// No description provided for @musicGenFolk.
  ///
  /// In en, this message translates to:
  /// **'Folk'**
  String get musicGenFolk;

  /// No description provided for @musicGenChinese.
  ///
  /// In en, this message translates to:
  /// **'Chinese traditional'**
  String get musicGenChinese;

  /// No description provided for @musicGenJazz.
  ///
  /// In en, this message translates to:
  /// **'Jazz'**
  String get musicGenJazz;

  /// No description provided for @musicGenHipHop.
  ///
  /// In en, this message translates to:
  /// **'Hip-hop'**
  String get musicGenHipHop;

  /// No description provided for @musicGenLofi.
  ///
  /// In en, this message translates to:
  /// **'Lo-fi'**
  String get musicGenLofi;

  /// No description provided for @musicGenOrchestral.
  ///
  /// In en, this message translates to:
  /// **'Orchestral'**
  String get musicGenOrchestral;

  /// No description provided for @musicGenAnime.
  ///
  /// In en, this message translates to:
  /// **'Anime'**
  String get musicGenAnime;

  /// No description provided for @musicMoodHappy.
  ///
  /// In en, this message translates to:
  /// **'Upbeat'**
  String get musicMoodHappy;

  /// No description provided for @musicMoodSad.
  ///
  /// In en, this message translates to:
  /// **'Melancholy'**
  String get musicMoodSad;

  /// No description provided for @musicMoodEpic.
  ///
  /// In en, this message translates to:
  /// **'Epic'**
  String get musicMoodEpic;

  /// No description provided for @musicMoodCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get musicMoodCalm;

  /// No description provided for @musicMoodDreamy.
  ///
  /// In en, this message translates to:
  /// **'Dreamy'**
  String get musicMoodDreamy;

  /// No description provided for @musicMoodDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get musicMoodDark;

  /// No description provided for @musicInsPiano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get musicInsPiano;

  /// No description provided for @musicInsGuitar.
  ///
  /// In en, this message translates to:
  /// **'Acoustic guitar'**
  String get musicInsGuitar;

  /// No description provided for @musicInsSynth.
  ///
  /// In en, this message translates to:
  /// **'Synthesizer'**
  String get musicInsSynth;

  /// No description provided for @musicInsStrings.
  ///
  /// In en, this message translates to:
  /// **'Strings'**
  String get musicInsStrings;

  /// No description provided for @musicInsGuzheng.
  ///
  /// In en, this message translates to:
  /// **'Guzheng'**
  String get musicInsGuzheng;

  /// No description provided for @musicInsDrums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get musicInsDrums;

  /// No description provided for @musicVoxFemale.
  ///
  /// In en, this message translates to:
  /// **'Female vocals'**
  String get musicVoxFemale;

  /// No description provided for @musicVoxMale.
  ///
  /// In en, this message translates to:
  /// **'Male vocals'**
  String get musicVoxMale;

  /// No description provided for @musicVoxChoir.
  ///
  /// In en, this message translates to:
  /// **'Choir'**
  String get musicVoxChoir;

  /// No description provided for @musicTempoSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get musicTempoSlow;

  /// No description provided for @musicTempoMid.
  ///
  /// In en, this message translates to:
  /// **'Mid-tempo'**
  String get musicTempoMid;

  /// No description provided for @musicTempoFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get musicTempoFast;

  /// No description provided for @chainCheckExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra: {extra}'**
  String chainCheckExtra(Object extra);

  /// No description provided for @capModelUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{model} (unavailable)'**
  String capModelUnavailable(Object model);

  /// No description provided for @capFollowDefault.
  ///
  /// In en, this message translates to:
  /// **'Follow default ({model})'**
  String capFollowDefault(Object model);

  /// No description provided for @capFollowDefaultNone.
  ///
  /// In en, this message translates to:
  /// **'Follow default'**
  String get capFollowDefaultNone;

  /// No description provided for @subtitleModels.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get subtitleModels;

  /// No description provided for @subtitleTranslateModel.
  ///
  /// In en, this message translates to:
  /// **'Translation model'**
  String get subtitleTranslateModel;

  /// No description provided for @provHubDefaults.
  ///
  /// In en, this message translates to:
  /// **'Default models'**
  String get provHubDefaults;

  /// No description provided for @provHubDefaultsHint.
  ///
  /// In en, this message translates to:
  /// **'The model each capability uses by default; click a provider to open it'**
  String get provHubDefaultsHint;

  /// No description provided for @provHubDefaultsShort.
  ///
  /// In en, this message translates to:
  /// **'What each capability runs on'**
  String get provHubDefaultsShort;

  /// No description provided for @provHubRoleAiShort.
  ///
  /// In en, this message translates to:
  /// **'Profiles, model and stage prompts'**
  String get provHubRoleAiShort;

  /// No description provided for @provHubConnections.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get provHubConnections;

  /// No description provided for @provHubFeatureModels.
  ///
  /// In en, this message translates to:
  /// **'Models chosen by features'**
  String get provHubFeatureModels;

  /// No description provided for @provHubFeatureModelsHint.
  ///
  /// In en, this message translates to:
  /// **'These features do not follow the defaults below'**
  String get provHubFeatureModelsHint;

  /// No description provided for @provHubResetFeatureModel.
  ///
  /// In en, this message translates to:
  /// **'Follow the default again'**
  String get provHubResetFeatureModel;

  /// No description provided for @provModelCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 model} other{{count} models}}'**
  String provModelCount(int count);

  /// No description provided for @provConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get provConnection;

  /// No description provided for @settingsAiServicesHint.
  ///
  /// In en, this message translates to:
  /// **'Providers, default models and role AI'**
  String get settingsAiServicesHint;

  /// No description provided for @capAutomaticInOrder.
  ///
  /// In en, this message translates to:
  /// **'Automatic: in the order below ({model})'**
  String capAutomaticInOrder(Object model);

  /// No description provided for @capAutoOrderHint.
  ///
  /// In en, this message translates to:
  /// **'With no default set, the first available connection below and its preferred model are used. Drag the handles to reorder; switched-off connections are skipped.'**
  String get capAutoOrderHint;

  /// No description provided for @capPreferred.
  ///
  /// In en, this message translates to:
  /// **'Preferred'**
  String get capPreferred;

  /// No description provided for @capPreferredModel.
  ///
  /// In en, this message translates to:
  /// **'Preferred: {model}'**
  String capPreferredModel(Object model);

  /// No description provided for @capModelAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get capModelAdded;

  /// No description provided for @capModelOrder.
  ///
  /// In en, this message translates to:
  /// **'Model order'**
  String get capModelOrder;

  /// No description provided for @capUseCustomModel.
  ///
  /// In en, this message translates to:
  /// **'Use “{model}” on {connection}'**
  String capUseCustomModel(Object model, Object connection);

  /// No description provided for @provHubConnectionsShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 connection} other{{count} connections}} · {enabled} on'**
  String provHubConnectionsShort(int count, int enabled);

  /// No description provided for @provProvidersHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to open its settings; drag the handle to reorder'**
  String get provProvidersHint;

  /// No description provided for @roleAnalysisModelPick.
  ///
  /// In en, this message translates to:
  /// **'Analysis model'**
  String get roleAnalysisModelPick;

  /// No description provided for @roleModelFollowDefault.
  ///
  /// In en, this message translates to:
  /// **'Follow the default LLM ({model})'**
  String roleModelFollowDefault(Object model);

  /// No description provided for @roleModelHint.
  ///
  /// In en, this message translates to:
  /// **'Role assignment checks and corrects itself through function calling. Type to search; a picked model is tested at once.'**
  String get roleModelHint;

  /// No description provided for @roleToolChecking.
  ///
  /// In en, this message translates to:
  /// **'Testing function calling…'**
  String get roleToolChecking;

  /// No description provided for @roleToolSupported.
  ///
  /// In en, this message translates to:
  /// **'Supports function calling'**
  String get roleToolSupported;

  /// No description provided for @roleToolUnsupported.
  ///
  /// In en, this message translates to:
  /// **'No function calling: role assignment cannot correct itself, pick another model'**
  String get roleToolUnsupported;

  /// No description provided for @roleToolUnknown.
  ///
  /// In en, this message translates to:
  /// **'Function calling not tested yet'**
  String get roleToolUnknown;

  /// No description provided for @roleToolFailed.
  ///
  /// In en, this message translates to:
  /// **'Function calling test failed: {error}'**
  String roleToolFailed(Object error);

  /// No description provided for @roleToolTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get roleToolTest;

  /// No description provided for @provAvailableModels.
  ///
  /// In en, this message translates to:
  /// **'Models you can add · {count}'**
  String provAvailableModels(int count);

  /// No description provided for @provAvailableModelsHint.
  ///
  /// In en, this message translates to:
  /// **'Listed by the model catalog or your account. Added models appear in the defaults, the model order and every model picker; starring one as the default adds it too.'**
  String get provAvailableModelsHint;

  /// No description provided for @quickTtsSendHint.
  ///
  /// In en, this message translates to:
  /// **'Enter to generate, Shift+Enter for a new line'**
  String get quickTtsSendHint;

  /// No description provided for @voiceRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a voice'**
  String get voiceRequired;

  /// No description provided for @voiceNotForModel.
  ///
  /// In en, this message translates to:
  /// **'{model} does not offer the voice {voice}; choose another'**
  String voiceNotForModel(String voice, String model);

  /// No description provided for @bankSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch voice bank'**
  String get bankSwitch;

  /// No description provided for @bankActions.
  ///
  /// In en, this message translates to:
  /// **'Voice bank actions'**
  String get bankActions;

  /// No description provided for @paneCharacterSettings.
  ///
  /// In en, this message translates to:
  /// **'Character settings'**
  String get paneCharacterSettings;

  /// No description provided for @navOrderReset.
  ///
  /// In en, this message translates to:
  /// **'Restore default'**
  String get navOrderReset;

  /// No description provided for @navOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Sidebar'**
  String get navOrderTitle;

  /// No description provided for @navOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder, and use the eye to hide pages you don\'\'t use; AI services and Settings stay at the bottom.'**
  String get navOrderSubtitle;

  /// No description provided for @navOrderHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get navOrderHidden;

  /// No description provided for @navOrderHiddenCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page hidden} other{{count} pages hidden}}; Restore default shows them all.'**
  String navOrderHiddenCount(int count);

  /// No description provided for @navOrderHide.
  ///
  /// In en, this message translates to:
  /// **'Hide {page} from the sidebar'**
  String navOrderHide(String page);

  /// No description provided for @navOrderShow.
  ///
  /// In en, this message translates to:
  /// **'Show {page} in the sidebar'**
  String navOrderShow(String page);

  /// No description provided for @navCharacterChat.
  ///
  /// In en, this message translates to:
  /// **'Character Chat'**
  String get navCharacterChat;

  /// No description provided for @chatNew.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatNew;

  /// No description provided for @chatListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No chats yet. Start one with a character.'**
  String get chatListEmpty;

  /// No description provided for @chatPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a chat, or start a new one'**
  String get chatPick;

  /// No description provided for @chatCharacter.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get chatCharacter;

  /// No description provided for @chatEngine.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get chatEngine;

  /// No description provided for @chatTitleOptional.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get chatTitleOptional;

  /// No description provided for @chatNoCharacters.
  ///
  /// In en, this message translates to:
  /// **'Add a character in the Voice Bank first.'**
  String get chatNoCharacters;

  /// No description provided for @chatDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\" and all of its messages?'**
  String chatDeleteConfirm(String title);

  /// No description provided for @chatComposerHint.
  ///
  /// In en, this message translates to:
  /// **'Message {name}'**
  String chatComposerHint(String name);

  /// No description provided for @chatMicStart.
  ///
  /// In en, this message translates to:
  /// **'Talk (microphone)'**
  String get chatMicStart;

  /// No description provided for @chatMicStop.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get chatMicStop;

  /// No description provided for @chatMicUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speaking needs speech recognition and VAD services'**
  String get chatMicUnavailable;

  /// No description provided for @chatCallStart.
  ///
  /// In en, this message translates to:
  /// **'Start call'**
  String get chatCallStart;

  /// No description provided for @chatCallEnd.
  ///
  /// In en, this message translates to:
  /// **'Hang up'**
  String get chatCallEnd;

  /// No description provided for @chatEmptyCompanion.
  ///
  /// In en, this message translates to:
  /// **'Type a message, or turn on the microphone and talk. {name} answers in their own voice.'**
  String chatEmptyCompanion(String name);

  /// No description provided for @chatEmptyRealtime.
  ///
  /// In en, this message translates to:
  /// **'Start the call and just talk; {name} answers in real time. You can type too.'**
  String chatEmptyRealtime(String name);

  /// No description provided for @chatToolTime.
  ///
  /// In en, this message translates to:
  /// **'Checked the time'**
  String get chatToolTime;

  /// No description provided for @chatToolRemember.
  ///
  /// In en, this message translates to:
  /// **'Remembered: {fact}'**
  String chatToolRemember(String fact);

  /// No description provided for @chatToolForget.
  ///
  /// In en, this message translates to:
  /// **'Forgot: {fact}'**
  String chatToolForget(String fact);

  /// No description provided for @chatToolOther.
  ///
  /// In en, this message translates to:
  /// **'Used {name}'**
  String chatToolOther(String name);

  /// No description provided for @chatMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get chatMemory;

  /// No description provided for @chatMemoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing remembered yet. Tell the character something about yourself.'**
  String get chatMemoryEmpty;

  /// No description provided for @chatLlmModel.
  ///
  /// In en, this message translates to:
  /// **'Chat model'**
  String get chatLlmModel;

  /// No description provided for @chatUseTools.
  ///
  /// In en, this message translates to:
  /// **'Let the character use tools'**
  String get chatUseTools;

  /// No description provided for @chatUseToolsHint.
  ///
  /// In en, this message translates to:
  /// **'Check the time and remember what you tell them. The model must support function calling.'**
  String get chatUseToolsHint;

  /// No description provided for @chatEmotion.
  ///
  /// In en, this message translates to:
  /// **'{emotion, select, happy{happy} sad{sad} angry{angry} surprised{surprised} shy{shy} serious{serious} playful{playful} other{calm}}'**
  String chatEmotion(String emotion);

  /// No description provided for @chatReplay.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get chatReplay;

  /// No description provided for @chatStopReplay.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get chatStopReplay;

  /// No description provided for @chatPanelPersona.
  ///
  /// In en, this message translates to:
  /// **'Persona'**
  String get chatPanelPersona;

  /// No description provided for @chatPersonaHint.
  ///
  /// In en, this message translates to:
  /// **'Who the character is: personality, way of speaking, relationship with you. Empty uses the default below.'**
  String get chatPersonaHint;

  /// No description provided for @chatPersonaDefault.
  ///
  /// In en, this message translates to:
  /// **'Default persona'**
  String get chatPersonaDefault;

  /// No description provided for @chatPanelModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get chatPanelModel;

  /// No description provided for @chatPanelVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get chatPanelVoice;

  /// No description provided for @chatModelFeatures.
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get chatModelFeatures;

  /// No description provided for @chatFeatureTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get chatFeatureTools;

  /// No description provided for @chatFeatureStructured.
  ///
  /// In en, this message translates to:
  /// **'Structured reply'**
  String get chatFeatureStructured;

  /// No description provided for @chatFeatureTranscribe.
  ///
  /// In en, this message translates to:
  /// **'Transcribes you'**
  String get chatFeatureTranscribe;

  /// No description provided for @chatFeatureVad.
  ///
  /// In en, this message translates to:
  /// **'Turn detection'**
  String get chatFeatureVad;

  /// No description provided for @chatFeatureUnknown.
  ///
  /// In en, this message translates to:
  /// **'Capabilities unknown; tools are tried and dropped if refused'**
  String get chatFeatureUnknown;

  /// No description provided for @chatToolsUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This model has no tools; the character just talks.'**
  String get chatToolsUnsupported;

  /// No description provided for @chatVoiceChain.
  ///
  /// In en, this message translates to:
  /// **'Chain: {steps}'**
  String chatVoiceChain(String steps);

  /// No description provided for @chatVoiceNoChain.
  ///
  /// In en, this message translates to:
  /// **'No processing chain'**
  String get chatVoiceNoChain;

  /// No description provided for @chatVoiceChainHint.
  ///
  /// In en, this message translates to:
  /// **'Translation, rewriting and voice conversion are set in the character\'\'s processing chain in the Voice Bank.'**
  String get chatVoiceChainHint;

  /// No description provided for @chatVoiceRealtimeHint.
  ///
  /// In en, this message translates to:
  /// **'A call speaks with the Realtime voice; the chain\'\'s voice conversion is applied to it.'**
  String get chatVoiceRealtimeHint;

  /// No description provided for @chatAppliesNextCall.
  ///
  /// In en, this message translates to:
  /// **'Changes apply the next time you start a call.'**
  String get chatAppliesNextCall;

  /// No description provided for @chatChainConverts.
  ///
  /// In en, this message translates to:
  /// **'Voice conversion from the processing chain'**
  String get chatChainConverts;

  /// No description provided for @themeSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeSettingsTitle;

  /// No description provided for @themeSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow the system, or always use light or dark.'**
  String get themeSettingsSubtitle;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied to the clipboard.'**
  String get linkCopied;

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'Software update'**
  String get updateTitle;

  /// No description provided for @updateCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current version v{version}'**
  String updateCurrent(String version);

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'v{version} is the latest version.'**
  String updateUpToDate(String version);

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reach GitHub; try again later.'**
  String get updateCheckFailed;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Version v{version} is available'**
  String updateAvailableTitle(String version);

  /// No description provided for @updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'You have v{current}; v{latest} is ready to download.'**
  String updateAvailableBody(String current, String latest);

  /// No description provided for @updatePublished.
  ///
  /// In en, this message translates to:
  /// **'Released {date}'**
  String updatePublished(String date);

  /// No description provided for @updateSkipVersion.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateSkipVersion;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get updateDownload;

  /// No description provided for @updateCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheckNow;

  /// No description provided for @updateAutoTitle.
  ///
  /// In en, this message translates to:
  /// **'Check at startup'**
  String get updateAutoTitle;

  /// No description provided for @updateAutoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When the app opens, look for a newer release on GitHub and say so.'**
  String get updateAutoSubtitle;

  /// No description provided for @updateReleasesPage.
  ///
  /// In en, this message translates to:
  /// **'Releases page'**
  String get updateReleasesPage;

  /// No description provided for @novelGenerateChapter.
  ///
  /// In en, this message translates to:
  /// **'Generate Chapter'**
  String get novelGenerateChapter;

  /// No description provided for @novelExportChapter.
  ///
  /// In en, this message translates to:
  /// **'Export Chapter'**
  String get novelExportChapter;

  /// No description provided for @novelExportEachChapter.
  ///
  /// In en, this message translates to:
  /// **'Export Each Chapter'**
  String get novelExportEachChapter;

  /// No description provided for @novelExportEachChapterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Write one audio file per chapter into a new folder'**
  String get novelExportEachChapterTooltip;

  /// No description provided for @novelExportChaptersFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder for the chapter files'**
  String get novelExportChaptersFolder;

  /// No description provided for @novelGenerateChapterBeforeExport.
  ///
  /// In en, this message translates to:
  /// **'Generate the cache of “{chapter}” before exporting.'**
  String novelGenerateChapterBeforeExport(String chapter);

  /// No description provided for @voiceSeed.
  ///
  /// In en, this message translates to:
  /// **'Random seed (optional)'**
  String get voiceSeed;

  /// No description provided for @voiceSeedHelper.
  ///
  /// In en, this message translates to:
  /// **'Same seed, same text → the same take. Keeps a cloned voice steady across lines. Leave empty for a new take each time.'**
  String get voiceSeedHelper;

  /// No description provided for @voiceSeedInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 0 to 4294967295.'**
  String get voiceSeedInvalid;

  /// No description provided for @voiceSeedRandomize.
  ///
  /// In en, this message translates to:
  /// **'Pick a random seed'**
  String get voiceSeedRandomize;

  /// No description provided for @webDownloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Export ready. Your browser is downloading {name}.'**
  String webDownloadStarted(String name);

  /// No description provided for @webExportMissing.
  ///
  /// In en, this message translates to:
  /// **'The export produced no file.'**
  String get webExportMissing;

  /// No description provided for @webStorageFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Browser files'**
  String get webStorageFilesTitle;

  /// No description provided for @webStorageFiles.
  ///
  /// In en, this message translates to:
  /// **'{size} in {count} files'**
  String webStorageFiles(String size, int count);

  /// No description provided for @webStorageSite.
  ///
  /// In en, this message translates to:
  /// **'Site storage: {used} of {quota} available'**
  String webStorageSite(String used, String quota);

  /// No description provided for @webStoragePersisted.
  ///
  /// In en, this message translates to:
  /// **'The browser keeps this data until you clear it.'**
  String get webStoragePersisted;

  /// No description provided for @webStorageBestEffort.
  ///
  /// In en, this message translates to:
  /// **'The browser may clear this data when space runs low. Download a backup to keep it.'**
  String get webStorageBestEffort;

  /// No description provided for @webStorageBackup.
  ///
  /// In en, this message translates to:
  /// **'Download files as ZIP'**
  String get webStorageBackup;

  /// No description provided for @webStorageClearAudio.
  ///
  /// In en, this message translates to:
  /// **'Clear Quick Test audio'**
  String get webStorageClearAudio;

  /// No description provided for @webStorageClearAudioConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete every Quick Test clip and its history in this browser? Voice assets and project audio are kept.'**
  String get webStorageClearAudioConfirm;

  /// No description provided for @webStorageCleared.
  ///
  /// In en, this message translates to:
  /// **'Generated audio cleared.'**
  String get webStorageCleared;

  /// No description provided for @webStorageWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save files in this browser: {error}'**
  String webStorageWriteFailed(String error);

  /// No description provided for @webApiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Browsers cannot host a local server, so the local API and MCP endpoint need the desktop app.'**
  String get webApiUnavailable;

  /// No description provided for @webMediaDescription.
  ///
  /// In en, this message translates to:
  /// **'The browser decodes and merges audio itself and exports WAV. FFmpeg formats, video muxing and loudness matching need the desktop app.'**
  String get webMediaDescription;

  /// No description provided for @webSpeechServerReference.
  ///
  /// In en, this message translates to:
  /// **'GPT-SoVITS clone mode reads the reference clip from the server\'\'s own disk, which a browser cannot reach. Use a trained voice here, or the desktop app.'**
  String get webSpeechServerReference;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
