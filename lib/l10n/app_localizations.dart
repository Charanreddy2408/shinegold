import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
    Locale('kn'),
    Locale('te')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold'**
  String get appTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @changeLanguageLaterHint.
  ///
  /// In en, this message translates to:
  /// **'You can change this later from your profile.'**
  String get changeLanguageLaterHint;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @changeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get changeLanguage;

  /// No description provided for @changeLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'English, Telugu, or Kannada'**
  String get changeLanguageSubtitle;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @telugu.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get telugu;

  /// No description provided for @kannada.
  ///
  /// In en, this message translates to:
  /// **'ಕನ್ನಡ'**
  String get kannada;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of Shine Gold'**
  String get logoutSubtitle;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navFarms.
  ///
  /// In en, this message translates to:
  /// **'Farms'**
  String get navFarms;

  /// No description provided for @navVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get navVisits;

  /// No description provided for @navOnboard.
  ///
  /// In en, this message translates to:
  /// **'Onboard'**
  String get navOnboard;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get navTeam;

  /// No description provided for @navHarvests.
  ///
  /// In en, this message translates to:
  /// **'Harvests'**
  String get navHarvests;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @useEmployeeCredentials.
  ///
  /// In en, this message translates to:
  /// **'Use the employee ID your office gave you.'**
  String get useEmployeeCredentials;

  /// No description provided for @employeeId.
  ///
  /// In en, this message translates to:
  /// **'Employee ID'**
  String get employeeId;

  /// No description provided for @employeeIdHint.
  ///
  /// In en, this message translates to:
  /// **'EXEC001'**
  String get employeeIdHint;

  /// No description provided for @enterEmployeeId.
  ///
  /// In en, this message translates to:
  /// **'Enter your employee ID'**
  String get enterEmployeeId;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterPassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'This employee ID and password do not match. Check both and try again.'**
  String get invalidCredentials;

  /// No description provided for @demoCredentials.
  ///
  /// In en, this message translates to:
  /// **'Demo: EXEC001 or ADMIN001 · ChangeMe123!'**
  String get demoCredentials;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get forgotPasswordTitle;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreOptions;

  /// No description provided for @nearbyFarms.
  ///
  /// In en, this message translates to:
  /// **'Farms near you'**
  String get nearbyFarms;

  /// No description provided for @farmers.
  ///
  /// In en, this message translates to:
  /// **'Farmers'**
  String get farmers;

  /// No description provided for @farmersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everyone whose farm is with Shine Gold'**
  String get farmersSubtitle;

  /// No description provided for @passwordResets.
  ///
  /// In en, this message translates to:
  /// **'New passwords'**
  String get passwordResets;

  /// No description provided for @passwordResetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Executives who forgot their password'**
  String get passwordResetsSubtitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your admin account details'**
  String get profileSubtitle;

  /// No description provided for @fieldExecutive.
  ///
  /// In en, this message translates to:
  /// **'Field executive'**
  String get fieldExecutive;

  /// No description provided for @superAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super Admin'**
  String get superAdmin;

  /// No description provided for @farmsVisited.
  ///
  /// In en, this message translates to:
  /// **'Farms visited'**
  String get farmsVisited;

  /// No description provided for @onboarded.
  ///
  /// In en, this message translates to:
  /// **'Farms onboarded'**
  String get onboarded;

  /// No description provided for @homeLocationUpdated.
  ///
  /// In en, this message translates to:
  /// **'Home location saved'**
  String get homeLocationUpdated;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordUpdated;

  /// No description provided for @mobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get mobile;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @usedForNearbyFarms.
  ///
  /// In en, this message translates to:
  /// **'Used to find farms near you'**
  String get usedForNearbyFarms;

  /// No description provided for @notSetNearbyFarms.
  ///
  /// In en, this message translates to:
  /// **'Not set. Needed to find farms near you.'**
  String get notSetNearbyFarms;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password again'**
  String get confirmNewPassword;

  /// No description provided for @updatePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get updatePassword;

  /// No description provided for @refreshStatus.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get refreshStatus;

  /// No description provided for @refreshing.
  ///
  /// In en, this message translates to:
  /// **'Refreshing…'**
  String get refreshing;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get currentLocation;

  /// No description provided for @locating.
  ///
  /// In en, this message translates to:
  /// **'Locating…'**
  String get locating;

  /// No description provided for @fetchCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use where I am now'**
  String get fetchCurrentLocation;

  /// No description provided for @saveLocation.
  ///
  /// In en, this message translates to:
  /// **'Save location'**
  String get saveLocation;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @farms.
  ///
  /// In en, this message translates to:
  /// **'Farms'**
  String get farms;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// No description provided for @harvests.
  ///
  /// In en, this message translates to:
  /// **'Harvests'**
  String get harvests;

  /// No description provided for @executives.
  ///
  /// In en, this message translates to:
  /// **'Executives'**
  String get executives;

  /// No description provided for @totalFarms.
  ///
  /// In en, this message translates to:
  /// **'Total farms'**
  String get totalFarms;

  /// No description provided for @totalAcres.
  ///
  /// In en, this message translates to:
  /// **'Total acres'**
  String get totalAcres;

  /// No description provided for @withinKmRadius.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String withinKmRadius(String km);

  /// No description provided for @noFarmsFound.
  ///
  /// In en, this message translates to:
  /// **'No farms found'**
  String get noFarmsFound;

  /// No description provided for @farmDetails.
  ///
  /// In en, this message translates to:
  /// **'Farm details'**
  String get farmDetails;

  /// No description provided for @farmer.
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get farmer;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @acres.
  ///
  /// In en, this message translates to:
  /// **'Acres'**
  String get acres;

  /// No description provided for @plants.
  ///
  /// In en, this message translates to:
  /// **'Plants'**
  String get plants;

  /// No description provided for @plantCount.
  ///
  /// In en, this message translates to:
  /// **'Plant count'**
  String get plantCount;

  /// No description provided for @aadhar.
  ///
  /// In en, this message translates to:
  /// **'Aadhar'**
  String get aadhar;

  /// No description provided for @showAadhar.
  ///
  /// In en, this message translates to:
  /// **'Show Aadhar number'**
  String get showAadhar;

  /// No description provided for @hideAadhar.
  ///
  /// In en, this message translates to:
  /// **'Hide Aadhar number'**
  String get hideAadhar;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsapp;

  /// No description provided for @startVisit.
  ///
  /// In en, this message translates to:
  /// **'Start visit'**
  String get startVisit;

  /// No description provided for @visitReport.
  ///
  /// In en, this message translates to:
  /// **'Visit report'**
  String get visitReport;

  /// No description provided for @sharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get sharePdf;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @distance.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String distance(String km);

  /// No description provided for @sortNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby first'**
  String get sortNearby;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name A–Z'**
  String get sortName;

  /// No description provided for @sortFarthest.
  ///
  /// In en, this message translates to:
  /// **'Farthest first'**
  String get sortFarthest;

  /// No description provided for @myVisits.
  ///
  /// In en, this message translates to:
  /// **'My visits'**
  String get myVisits;

  /// No description provided for @noVisitsYet.
  ///
  /// In en, this message translates to:
  /// **'No visits yet'**
  String get noVisitsYet;

  /// No description provided for @visitInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get visitInProgress;

  /// No description provided for @visitCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get visitCompleted;

  /// No description provided for @harvestReminderScheduled.
  ///
  /// In en, this message translates to:
  /// **'{count} harvest reminder scheduled'**
  String harvestReminderScheduled(int count);

  /// No description provided for @harvestRemindersScheduled.
  ///
  /// In en, this message translates to:
  /// **'{count} harvest reminders scheduled'**
  String harvestRemindersScheduled(int count);

  /// No description provided for @onboardFarm.
  ///
  /// In en, this message translates to:
  /// **'Onboard farm'**
  String get onboardFarm;

  /// No description provided for @farmerName.
  ///
  /// In en, this message translates to:
  /// **'Farmer name'**
  String get farmerName;

  /// No description provided for @farmName.
  ///
  /// In en, this message translates to:
  /// **'Farm name'**
  String get farmName;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @pincode.
  ///
  /// In en, this message translates to:
  /// **'PIN code'**
  String get pincode;

  /// No description provided for @interactions.
  ///
  /// In en, this message translates to:
  /// **'Leads'**
  String get interactions;

  /// No description provided for @noInteractions.
  ///
  /// In en, this message translates to:
  /// **'No leads yet'**
  String get noInteractions;

  /// No description provided for @saveInteraction.
  ///
  /// In en, this message translates to:
  /// **'Save lead'**
  String get saveInteraction;

  /// No description provided for @farmInvitations.
  ///
  /// In en, this message translates to:
  /// **'Farm invitations'**
  String get farmInvitations;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @passwordResetRequests.
  ///
  /// In en, this message translates to:
  /// **'Password reset requests'**
  String get passwordResetRequests;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approved;

  /// No description provided for @rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @recordAudio.
  ///
  /// In en, this message translates to:
  /// **'Record audio'**
  String get recordAudio;

  /// No description provided for @stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @pendingSync.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get pendingSync;

  /// No description provided for @updatedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get updatedJustNow;

  /// No description provided for @updatedMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {count} min ago'**
  String updatedMinutesAgo(int count);

  /// No description provided for @updatedHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {count} h ago'**
  String updatedHoursAgo(int count);

  /// No description provided for @updatedOn.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String updatedOn(String date);

  /// No description provided for @nextVisitInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Next visit tomorrow} other{Next visit in {count} days}}'**
  String nextVisitInDays(int count);

  /// No description provided for @syncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncSynced;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Not synced'**
  String get syncFailed;

  /// No description provided for @healthHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get healthHealthy;

  /// No description provided for @healthNeedsWater.
  ///
  /// In en, this message translates to:
  /// **'Needs water'**
  String get healthNeedsWater;

  /// No description provided for @healthNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get healthNeedsAttention;

  /// No description provided for @healthCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get healthCritical;

  /// No description provided for @healthUrgentVisit.
  ///
  /// In en, this message translates to:
  /// **'Visit urgently'**
  String get healthUrgentVisit;

  /// No description provided for @filterRecentlyVisited.
  ///
  /// In en, this message translates to:
  /// **'Recently visited'**
  String get filterRecentlyVisited;

  /// No description provided for @interactionReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to onboard'**
  String get interactionReady;

  /// No description provided for @interactionTakingTime.
  ///
  /// In en, this message translates to:
  /// **'Needs time'**
  String get interactionTakingTime;

  /// No description provided for @interactionUncertain.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet'**
  String get interactionUncertain;

  /// No description provided for @harvestUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get harvestUpcoming;

  /// No description provided for @acresLabel.
  ///
  /// In en, this message translates to:
  /// **'{value} acres'**
  String acresLabel(String value);

  /// No description provided for @kmAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String kmAway(String km);

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @homeLocation.
  ///
  /// In en, this message translates to:
  /// **'Home location'**
  String get homeLocation;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords are not the same'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @nearbyFarmsWithinKm.
  ///
  /// In en, this message translates to:
  /// **'Farms within 25 km while travelling'**
  String get nearbyFarmsWithinKm;

  /// No description provided for @contactDetails.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get contactDetails;

  /// No description provided for @adminApprovesPassword.
  ///
  /// In en, this message translates to:
  /// **'The admin approves it'**
  String get adminApprovesPassword;

  /// No description provided for @waitingAdminApproval.
  ///
  /// In en, this message translates to:
  /// **'Your request is sent. You can close the app and come back here once the admin has approved it.'**
  String get waitingAdminApproval;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @requestPasswordReset.
  ///
  /// In en, this message translates to:
  /// **'Ask for a new password'**
  String get requestPasswordReset;

  /// No description provided for @updateHomeLocation.
  ///
  /// In en, this message translates to:
  /// **'Update home location'**
  String get updateHomeLocation;

  /// No description provided for @couldNotGetLocation.
  ///
  /// In en, this message translates to:
  /// **'Could not find where you are. Turn on location, or search for the place.'**
  String get couldNotGetLocation;

  /// No description provided for @syncHarvestReminders.
  ///
  /// In en, this message translates to:
  /// **'Harvest reminders'**
  String get syncHarvestReminders;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncing;

  /// No description provided for @couldNotSyncReminders.
  ///
  /// In en, this message translates to:
  /// **'Could not get the reminders. Check your signal and try again.'**
  String get couldNotSyncReminders;

  /// No description provided for @harvestRemindersScheduledTest.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Test sent. No harvests in the next 90 days.} =1{Test sent. 1 reminder is set.} other{Test sent. {count} reminders are set.}}'**
  String harvestRemindersScheduledTest(int count);

  /// No description provided for @checkingSession.
  ///
  /// In en, this message translates to:
  /// **'Opening your account…'**
  String get checkingSession;

  /// No description provided for @stillConnecting.
  ///
  /// In en, this message translates to:
  /// **'The signal is weak. This can take a minute.'**
  String get stillConnecting;

  /// No description provided for @forgotYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Whose password is it? Your admin has to approve the change.'**
  String get forgotYourPassword;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @adminNotApprovedYet.
  ///
  /// In en, this message translates to:
  /// **'Not approved yet. Call your admin if it is urgent.'**
  String get adminNotApprovedYet;

  /// No description provided for @requestPasswordResetButton.
  ///
  /// In en, this message translates to:
  /// **'Ask the admin'**
  String get requestPasswordResetButton;

  /// No description provided for @passwordUpdatedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Sign in with the new one.'**
  String get passwordUpdatedSignIn;

  /// No description provided for @operations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get operations;

  /// No description provided for @fieldTeam.
  ///
  /// In en, this message translates to:
  /// **'Field team'**
  String get fieldTeam;

  /// No description provided for @createFarm.
  ///
  /// In en, this message translates to:
  /// **'Create farm'**
  String get createFarm;

  /// No description provided for @addExecutive.
  ///
  /// In en, this message translates to:
  /// **'Add executive'**
  String get addExecutive;

  /// No description provided for @createExecutive.
  ///
  /// In en, this message translates to:
  /// **'Create executive'**
  String get createExecutive;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @fullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name is required'**
  String get fullNameRequired;

  /// No description provided for @mobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileNumber;

  /// No description provided for @tenDigitMobile.
  ///
  /// In en, this message translates to:
  /// **'10-digit mobile'**
  String get tenDigitMobile;

  /// No description provided for @mobileNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'Mobile number is required'**
  String get mobileNumberRequired;

  /// No description provided for @enterValidMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit mobile number'**
  String get enterValidMobileNumber;

  /// No description provided for @addressRequired.
  ///
  /// In en, this message translates to:
  /// **'Address is required'**
  String get addressRequired;

  /// No description provided for @enterFullerAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a fuller address (street / area / city)'**
  String get enterFullerAddress;

  /// No description provided for @includeLocalityCity.
  ///
  /// In en, this message translates to:
  /// **'Include locality and city'**
  String get includeLocalityCity;

  /// No description provided for @pinCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'PIN code is required'**
  String get pinCodeRequired;

  /// No description provided for @enterValid6DigitPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 6-digit PIN'**
  String get enterValid6DigitPin;

  /// No description provided for @enterValidIndianPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Indian PIN code'**
  String get enterValidIndianPin;

  /// No description provided for @atLeast6Characters.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get atLeast6Characters;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get passwordRequired;

  /// No description provided for @passwordMustBe6Chars.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordMustBe6Chars;

  /// No description provided for @executiveCreated.
  ///
  /// In en, this message translates to:
  /// **'Executive created successfully'**
  String get executiveCreated;

  /// No description provided for @searchByNameIdMobile.
  ///
  /// In en, this message translates to:
  /// **'Search name, ID or mobile'**
  String get searchByNameIdMobile;

  /// No description provided for @noExecutives.
  ///
  /// In en, this message translates to:
  /// **'No executives'**
  String get noExecutives;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get noMatches;

  /// No description provided for @addFirstExecutive.
  ///
  /// In en, this message translates to:
  /// **'Add your first field executive'**
  String get addFirstExecutive;

  /// No description provided for @tryDifferentSearch.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get tryDifferentSearch;

  /// No description provided for @assignedFarms.
  ///
  /// In en, this message translates to:
  /// **'Assigned farms'**
  String get assignedFarms;

  /// No description provided for @noFarmsAssigned.
  ///
  /// In en, this message translates to:
  /// **'No farms assigned yet'**
  String get noFarmsAssigned;

  /// No description provided for @visitHistory.
  ///
  /// In en, this message translates to:
  /// **'Visit history'**
  String get visitHistory;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @ongoing.
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get ongoing;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @executiveHasNoVisits.
  ///
  /// In en, this message translates to:
  /// **'This executive has no visit records'**
  String get executiveHasNoVisits;

  /// No description provided for @unblockExecutive.
  ///
  /// In en, this message translates to:
  /// **'Unblock executive'**
  String get unblockExecutive;

  /// No description provided for @blockExecutive.
  ///
  /// In en, this message translates to:
  /// **'Block executive'**
  String get blockExecutive;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @lastVisitDate.
  ///
  /// In en, this message translates to:
  /// **'Last visit: {date}'**
  String lastVisitDate(String date);

  /// No description provided for @notVisitedYet.
  ///
  /// In en, this message translates to:
  /// **'Not visited yet'**
  String get notVisitedYet;

  /// No description provided for @searchFarmersFarms.
  ///
  /// In en, this message translates to:
  /// **'Search farmers, farms, or location...'**
  String get searchFarmersFarms;

  /// No description provided for @noFarmers.
  ///
  /// In en, this message translates to:
  /// **'No farmers'**
  String get noFarmers;

  /// No description provided for @onboardedFarmersAppear.
  ///
  /// In en, this message translates to:
  /// **'Onboarded farmers will appear here'**
  String get onboardedFarmersAppear;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @noFarmsWithinKmLocation.
  ///
  /// In en, this message translates to:
  /// **'No farms within {km} km of your current location.'**
  String noFarmsWithinKmLocation(String km);

  /// No description provided for @noFarmsClosestAway.
  ///
  /// In en, this message translates to:
  /// **'No farms within {km} km. Closest farm is {closest} km away.'**
  String noFarmsClosestAway(String km, String closest);

  /// No description provided for @noFarmsNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'No farms nearby'**
  String get noFarmsNearbyTitle;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @noPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending requests'**
  String get noPendingRequests;

  /// No description provided for @approvePasswordResetQuestion.
  ///
  /// In en, this message translates to:
  /// **'Approve password reset?'**
  String get approvePasswordResetQuestion;

  /// No description provided for @superAdminId.
  ///
  /// In en, this message translates to:
  /// **'Super admin · {id}'**
  String superAdminId(String id);

  /// No description provided for @saveMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Save number'**
  String get saveMobileNumber;

  /// No description provided for @enterMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number'**
  String get enterMobileNumber;

  /// No description provided for @enterValidMobile.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number'**
  String get enterValidMobile;

  /// No description provided for @mobileNumberUpdated.
  ///
  /// In en, this message translates to:
  /// **'Mobile number updated'**
  String get mobileNumberUpdated;

  /// No description provided for @saveAddress.
  ///
  /// In en, this message translates to:
  /// **'Save address'**
  String get saveAddress;

  /// No description provided for @officeAddress.
  ///
  /// In en, this message translates to:
  /// **'Office address'**
  String get officeAddress;

  /// No description provided for @enterYourAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter your address'**
  String get enterYourAddress;

  /// No description provided for @officeAddressUpdated.
  ///
  /// In en, this message translates to:
  /// **'Office address updated'**
  String get officeAddressUpdated;

  /// No description provided for @chooseNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose your new password'**
  String get chooseNewPassword;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @recordConversations.
  ///
  /// In en, this message translates to:
  /// **'Farmers who may join, and when to call them'**
  String get recordConversations;

  /// No description provided for @farmsYouOnboarded.
  ///
  /// In en, this message translates to:
  /// **'Farms you onboarded'**
  String get farmsYouOnboarded;

  /// No description provided for @harvest.
  ///
  /// In en, this message translates to:
  /// **'Harvest'**
  String get harvest;

  /// No description provided for @assignedFarmsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 farm} other{{count} farms}}'**
  String assignedFarmsCount(int count);

  /// No description provided for @nearbyUnassignedFarms.
  ///
  /// In en, this message translates to:
  /// **'Nearby unassigned farms'**
  String get nearbyUnassignedFarms;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @searchFarmFarmerMobile.
  ///
  /// In en, this message translates to:
  /// **'Search farm, farmer or mobile'**
  String get searchFarmFarmerMobile;

  /// No description provided for @tryAdjustingFilters.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your search or filters'**
  String get tryAdjustingFilters;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @unassignedFarmsWithinKm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 farm within 70 km} other{{count} farms within 70 km}}'**
  String unassignedFarmsWithinKm(int count);

  /// No description provided for @noNearbyInvitations.
  ///
  /// In en, this message translates to:
  /// **'No farms waiting nearby'**
  String get noNearbyInvitations;

  /// No description provided for @unassignedFarmsDescription.
  ///
  /// In en, this message translates to:
  /// **'Unassigned farms within 70 km of your home location will appear here. Set your home location in Profile if needed.'**
  String get unassignedFarmsDescription;

  /// No description provided for @acceptAssignment.
  ///
  /// In en, this message translates to:
  /// **'Accept farm'**
  String get acceptAssignment;

  /// No description provided for @setHarvestDate.
  ///
  /// In en, this message translates to:
  /// **'Set harvest date'**
  String get setHarvestDate;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @updateHarvestDate.
  ///
  /// In en, this message translates to:
  /// **'Update harvest date'**
  String get updateHarvestDate;

  /// No description provided for @mapLabel.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mapLabel;

  /// No description provided for @noVisitsRecordedYet.
  ///
  /// In en, this message translates to:
  /// **'No visits recorded yet'**
  String get noVisitsRecordedYet;

  /// No description provided for @continueVisit.
  ///
  /// In en, this message translates to:
  /// **'Continue visit'**
  String get continueVisit;

  /// No description provided for @currentHarvestDate.
  ///
  /// In en, this message translates to:
  /// **'Current: {date}'**
  String currentHarvestDate(String date);

  /// No description provided for @currentNotSet.
  ///
  /// In en, this message translates to:
  /// **'Current: Not set'**
  String get currentNotSet;

  /// No description provided for @tapToPickNewDate.
  ///
  /// In en, this message translates to:
  /// **'Tap to pick a new date'**
  String get tapToPickNewDate;

  /// No description provided for @reasonOptional.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get reasonOptional;

  /// No description provided for @whyHarvestDateChanging.
  ///
  /// In en, this message translates to:
  /// **'Why is the harvest date changing?'**
  String get whyHarvestDateChanging;

  /// No description provided for @saveHarvestDate.
  ///
  /// In en, this message translates to:
  /// **'Save harvest date'**
  String get saveHarvestDate;

  /// No description provided for @harvestDateUpdated.
  ///
  /// In en, this message translates to:
  /// **'Harvest date updated'**
  String get harvestDateUpdated;

  /// No description provided for @pickDifferentDateToSave.
  ///
  /// In en, this message translates to:
  /// **'Pick a different date to save a change'**
  String get pickDifferentDateToSave;

  /// No description provided for @farmNotFound.
  ///
  /// In en, this message translates to:
  /// **'Farm not found.'**
  String get farmNotFound;

  /// No description provided for @noMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'No mobile number'**
  String get noMobileNumber;

  /// No description provided for @assignExecutives.
  ///
  /// In en, this message translates to:
  /// **'Assign executives'**
  String get assignExecutives;

  /// No description provided for @saveAssignment.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAssignment;

  /// No description provided for @approvedCanSetPassword.
  ///
  /// In en, this message translates to:
  /// **'Approved. {id} can now set a new password.'**
  String approvedCanSetPassword(String id);

  /// No description provided for @whatsappGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, this is Shine Gold.'**
  String whatsappGreeting(String name);

  /// No description provided for @executivesLabel.
  ///
  /// In en, this message translates to:
  /// **'Executives'**
  String get executivesLabel;

  /// No description provided for @farmVisit.
  ///
  /// In en, this message translates to:
  /// **'Farm Visit'**
  String get farmVisit;

  /// No description provided for @reportLabel.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportLabel;

  /// No description provided for @offlineAnswersStayOnDevice.
  ///
  /// In en, this message translates to:
  /// **'No signal. Everything is saved on this phone and goes later.'**
  String get offlineAnswersStayOnDevice;

  /// No description provided for @startVisitButton.
  ///
  /// In en, this message translates to:
  /// **'Start visit'**
  String get startVisitButton;

  /// No description provided for @continueToMedia.
  ///
  /// In en, this message translates to:
  /// **'Next: photos'**
  String get continueToMedia;

  /// No description provided for @photosAndVoice.
  ///
  /// In en, this message translates to:
  /// **'Photos and voice'**
  String get photosAndVoice;

  /// No description provided for @optionalPhotosVoice.
  ///
  /// In en, this message translates to:
  /// **'Both are optional. Up to 5 photos and one voice note.'**
  String get optionalPhotosVoice;

  /// No description provided for @reviewAndSubmit.
  ///
  /// In en, this message translates to:
  /// **'Next: check and send'**
  String get reviewAndSubmit;

  /// No description provided for @reviewVisit.
  ///
  /// In en, this message translates to:
  /// **'Check and send'**
  String get reviewVisit;

  /// No description provided for @voiceNote.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get voiceNote;

  /// No description provided for @marked.
  ///
  /// In en, this message translates to:
  /// **'Marked'**
  String get marked;

  /// No description provided for @skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skipped;

  /// No description provided for @submitVisit.
  ///
  /// In en, this message translates to:
  /// **'Send visit'**
  String get submitVisit;

  /// No description provided for @voiceNoteAutoSaved.
  ///
  /// In en, this message translates to:
  /// **'Voice note saved. It reached the 2:30 limit.'**
  String get voiceNoteAutoSaved;

  /// No description provided for @noInternetFarmNotCached.
  ///
  /// In en, this message translates to:
  /// **'No signal, and this farm is not saved on the phone yet. Open the farm once when you have signal.'**
  String get noInternetFarmNotCached;

  /// No description provided for @noInternetNoFormCached.
  ///
  /// In en, this message translates to:
  /// **'No signal, and the visit form is not on this phone yet. Do one visit with signal first.'**
  String get noInternetNoFormCached;

  /// No description provided for @microphonePermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Turn on the microphone for Shine Gold in Settings to record.'**
  String get microphonePermissionRequired;

  /// No description provided for @voiceSavedLocallyWillUpload.
  ///
  /// In en, this message translates to:
  /// **'Voice note saved on this phone. It goes when you have signal.'**
  String get voiceSavedLocallyWillUpload;

  /// No description provided for @visitSubmittedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Visit sent'**
  String get visitSubmittedSuccessfully;

  /// No description provided for @visitSavedOfflineSyncLater.
  ///
  /// In en, this message translates to:
  /// **'Visit saved on this phone. It goes when you have signal.'**
  String get visitSavedOfflineSyncLater;

  /// No description provided for @searchByFarmName.
  ///
  /// In en, this message translates to:
  /// **'Search by farm name'**
  String get searchByFarmName;

  /// No description provided for @ongoingLabel.
  ///
  /// In en, this message translates to:
  /// **'Ongoing'**
  String get ongoingLabel;

  /// No description provided for @completedLabel.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedLabel;

  /// No description provided for @yourFarmVisitsAppearHere.
  ///
  /// In en, this message translates to:
  /// **'Open a farm and tap Start visit. Your visits are listed here.'**
  String get yourFarmVisitsAppearHere;

  /// No description provided for @stillOfflineSyncRetryLater.
  ///
  /// In en, this message translates to:
  /// **'No signal yet. The visits stay on this phone and go later.'**
  String get stillOfflineSyncRetryLater;

  /// No description provided for @onboardAnother.
  ///
  /// In en, this message translates to:
  /// **'Onboard another farm'**
  String get onboardAnother;

  /// No description provided for @nextFarmerDetails.
  ///
  /// In en, this message translates to:
  /// **'Next: farmer'**
  String get nextFarmerDetails;

  /// No description provided for @farmNameInput.
  ///
  /// In en, this message translates to:
  /// **'Farm name'**
  String get farmNameInput;

  /// No description provided for @editFarmBoundary.
  ///
  /// In en, this message translates to:
  /// **'Edit farm boundary'**
  String get editFarmBoundary;

  /// No description provided for @markFarmBoundaryOnMap.
  ///
  /// In en, this message translates to:
  /// **'Mark the land on the map'**
  String get markFarmBoundaryOnMap;

  /// No description provided for @locationAddressOptional.
  ///
  /// In en, this message translates to:
  /// **'Address (optional)'**
  String get locationAddressOptional;

  /// No description provided for @locationAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Village, mandal, PIN code'**
  String get locationAddressHint;

  /// No description provided for @cropInput.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get cropInput;

  /// No description provided for @harvestTypeInput.
  ///
  /// In en, this message translates to:
  /// **'Harvest type'**
  String get harvestTypeInput;

  /// No description provided for @harvestTypeBabyFruit.
  ///
  /// In en, this message translates to:
  /// **'Baby fruit'**
  String get harvestTypeBabyFruit;

  /// No description provided for @harvestTypeVegetable.
  ///
  /// In en, this message translates to:
  /// **'Vegetable'**
  String get harvestTypeVegetable;

  /// No description provided for @harvestTypeFruit.
  ///
  /// In en, this message translates to:
  /// **'Fruit'**
  String get harvestTypeFruit;

  /// No description provided for @harvestTypeVegetableAndFruit.
  ///
  /// In en, this message translates to:
  /// **'Vegetable & Fruit'**
  String get harvestTypeVegetableAndFruit;

  /// No description provided for @selectHarvestType.
  ///
  /// In en, this message translates to:
  /// **'Choose the harvest type'**
  String get selectHarvestType;

  /// No description provided for @harvestDateInput.
  ///
  /// In en, this message translates to:
  /// **'Harvest date'**
  String get harvestDateInput;

  /// No description provided for @boundaryTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The corners are more than {km} km apart. Keep only the corners of this farm.'**
  String boundaryTooLarge(int km);

  /// No description provided for @acresTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Total acres cannot be more than {max}. Check the number.'**
  String acresTooLarge(int max);

  /// No description provided for @selectHarvestDate.
  ///
  /// In en, this message translates to:
  /// **'Choose the harvest date'**
  String get selectHarvestDate;

  /// No description provided for @totalAcresInput.
  ///
  /// In en, this message translates to:
  /// **'Total acres'**
  String get totalAcresInput;

  /// No description provided for @numberOfPlantsInput.
  ///
  /// In en, this message translates to:
  /// **'Number of plants'**
  String get numberOfPlantsInput;

  /// No description provided for @aadharNumberInput.
  ///
  /// In en, this message translates to:
  /// **'Aadhaar number'**
  String get aadharNumberInput;

  /// No description provided for @enterFarmName.
  ///
  /// In en, this message translates to:
  /// **'Enter the farm name'**
  String get enterFarmName;

  /// No description provided for @pinFarmBoundaryMinimum3.
  ///
  /// In en, this message translates to:
  /// **'Mark at least 3 corners of the land'**
  String get pinFarmBoundaryMinimum3;

  /// No description provided for @enterCropName.
  ///
  /// In en, this message translates to:
  /// **'Enter the crop'**
  String get enterCropName;

  /// No description provided for @enterNumberOfPlants.
  ///
  /// In en, this message translates to:
  /// **'Enter the number of plants'**
  String get enterNumberOfPlants;

  /// No description provided for @enterFarmerName.
  ///
  /// In en, this message translates to:
  /// **'Enter the farmer\'s name'**
  String get enterFarmerName;

  /// No description provided for @enterValid12DigitAadhar.
  ///
  /// In en, this message translates to:
  /// **'Enter all 12 digits of the Aadhaar number'**
  String get enterValid12DigitAadhar;

  /// No description provided for @pleaseSelectGender.
  ///
  /// In en, this message translates to:
  /// **'Choose the gender'**
  String get pleaseSelectGender;

  /// No description provided for @enterValidFarmerAge.
  ///
  /// In en, this message translates to:
  /// **'Enter the farmer\'s age'**
  String get enterValidFarmerAge;

  /// No description provided for @farmCreatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Farm added'**
  String get farmCreatedSuccessfully;

  /// No description provided for @youMustBeSignedInToOnboard.
  ///
  /// In en, this message translates to:
  /// **'You must be signed in to onboard a farm.'**
  String get youMustBeSignedInToOnboard;

  /// No description provided for @recenterOnMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Go to where I am'**
  String get recenterOnMyLocation;

  /// No description provided for @searchVillageDistrict.
  ///
  /// In en, this message translates to:
  /// **'Search village or town'**
  String get searchVillageDistrict;

  /// No description provided for @tapMapAtEachCorner.
  ///
  /// In en, this message translates to:
  /// **'Tap each corner of the land.'**
  String get tapMapAtEachCorner;

  /// No description provided for @undoLabel.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoLabel;

  /// No description provided for @clearLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearLabel;

  /// No description provided for @filterNoExecutive.
  ///
  /// In en, this message translates to:
  /// **'No executive'**
  String get filterNoExecutive;

  /// No description provided for @farmsUpToDate.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} farms visited on time'**
  String farmsUpToDate(int done, int total);

  /// No description provided for @seeFarmsToVisit.
  ///
  /// In en, this message translates to:
  /// **'See farms to visit'**
  String get seeFarmsToVisit;

  /// No description provided for @farmsWithoutExecutive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 farm has no executive} other{{count} farms have no executive}}'**
  String farmsWithoutExecutive(int count);

  /// No description provided for @tapToAssign.
  ///
  /// In en, this message translates to:
  /// **'Choose who looks after them'**
  String get tapToAssign;

  /// No description provided for @passwordRequestsWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 person needs a new password} other{{count} people need a new password}}'**
  String passwordRequestsWaiting(int count);

  /// No description provided for @waitingForApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your approval'**
  String get waitingForApproval;

  /// No description provided for @needsYou.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get needsYou;

  /// No description provided for @inNumbers.
  ///
  /// In en, this message translates to:
  /// **'In numbers'**
  String get inNumbers;

  /// No description provided for @monthsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 month} other{{count} months}}'**
  String monthsCount(int count);

  /// No description provided for @farmsRightNow.
  ///
  /// In en, this message translates to:
  /// **'Farms right now'**
  String get farmsRightNow;

  /// No description provided for @harvestsAhead.
  ///
  /// In en, this message translates to:
  /// **'Harvests ahead'**
  String get harvestsAhead;

  /// No description provided for @landByCrop.
  ///
  /// In en, this message translates to:
  /// **'Land by crop'**
  String get landByCrop;

  /// No description provided for @farmHealthNow.
  ///
  /// In en, this message translates to:
  /// **'Farm health'**
  String get farmHealthNow;

  /// No description provided for @notReported.
  ///
  /// In en, this message translates to:
  /// **'Not reported'**
  String get notReported;

  /// No description provided for @visitsEachWeek.
  ///
  /// In en, this message translates to:
  /// **'Your visits each week'**
  String get visitsEachWeek;

  /// No description provided for @moneyEachMonth.
  ///
  /// In en, this message translates to:
  /// **'Money each month'**
  String get moneyEachMonth;

  /// No description provided for @finishedVisits.
  ///
  /// In en, this message translates to:
  /// **'Finished visits'**
  String get finishedVisits;

  /// No description provided for @farmsByState.
  ///
  /// In en, this message translates to:
  /// **'Farms by state'**
  String get farmsByState;

  /// No description provided for @farmsByStateLabel.
  ///
  /// In en, this message translates to:
  /// **'Map of India. {places}'**
  String farmsByStateLabel(String places);

  /// No description provided for @placeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Place not known'**
  String get placeUnknown;

  /// No description provided for @measuredFromHome.
  ///
  /// In en, this message translates to:
  /// **'Measured from your home location'**
  String get measuredFromHome;

  /// No description provided for @placeNotKnown.
  ///
  /// In en, this message translates to:
  /// **'We do not know where you are'**
  String get placeNotKnown;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to Shine Gold. Check your signal and try again.'**
  String get errorOffline;

  /// No description provided for @errorSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Log in again to continue.'**
  String get errorSignInAgain;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold is not answering right now. Try again in a minute.'**
  String get errorServer;

  /// No description provided for @errorCheckDetails.
  ///
  /// In en, this message translates to:
  /// **'Something in the form is not right. Check it and try again.'**
  String get errorCheckDetails;

  /// No description provided for @errorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Your account cannot do this. Ask your admin.'**
  String get errorNotAllowed;

  /// No description provided for @errorGone.
  ///
  /// In en, this message translates to:
  /// **'This is no longer there. Pull down to refresh.'**
  String get errorGone;

  /// No description provided for @errorChangedMeanwhile.
  ///
  /// In en, this message translates to:
  /// **'Someone changed this meanwhile. Pull down to refresh, then try again.'**
  String get errorChangedMeanwhile;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Try again.'**
  String get errorUnknown;

  /// No description provided for @harvestReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Harvest today} =1{Harvest tomorrow} other{Harvest in {count} days}}'**
  String harvestReminderTitle(int count);

  /// No description provided for @reminderTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Harvest reminders work'**
  String get reminderTestTitle;

  /// No description provided for @reminderTestBody.
  ///
  /// In en, this message translates to:
  /// **'A message like this comes 5 days before each harvest.'**
  String get reminderTestBody;

  /// No description provided for @farmerNoName.
  ///
  /// In en, this message translates to:
  /// **'Name not known'**
  String get farmerNoName;

  /// No description provided for @executivesUpdated.
  ///
  /// In en, this message translates to:
  /// **'Executives updated'**
  String get executivesUpdated;

  /// No description provided for @executivesNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Executives not changed. {reason}'**
  String executivesNotSaved(String reason);

  /// No description provided for @executiveBlockedNow.
  ///
  /// In en, this message translates to:
  /// **'{name} is blocked and cannot use the app'**
  String executiveBlockedNow(String name);

  /// No description provided for @executiveUnblockedNow.
  ///
  /// In en, this message translates to:
  /// **'{name} can use the app again'**
  String executiveUnblockedNow(String name);

  /// No description provided for @blockNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed for {name}. {reason}'**
  String blockNotSaved(String name, String reason);

  /// No description provided for @blockHint.
  ///
  /// In en, this message translates to:
  /// **'They are signed out and cannot sign in again'**
  String get blockHint;

  /// No description provided for @unblockHint.
  ///
  /// In en, this message translates to:
  /// **'They can sign in again'**
  String get unblockHint;

  /// No description provided for @executiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 executive} other{{count} executives}}'**
  String executiveCount(int count);

  /// No description provided for @farmerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 farmer} other{{count} farmers}}'**
  String farmerCount(int count);

  /// No description provided for @harvestCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 harvest} other{{count} harvests}}'**
  String harvestCount(int count);

  /// No description provided for @noHarvestThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No harvest this month'**
  String get noHarvestThisMonth;

  /// No description provided for @noHarvestThisDay.
  ///
  /// In en, this message translates to:
  /// **'No harvest on this day'**
  String get noHarvestThisDay;

  /// No description provided for @nextHarvestOn.
  ///
  /// In en, this message translates to:
  /// **'Go to next harvest, {date}'**
  String nextHarvestOn(String date);

  /// No description provided for @noHarvestDatesYet.
  ///
  /// In en, this message translates to:
  /// **'No harvest dates yet'**
  String get noHarvestDatesYet;

  /// No description provided for @harvestDatesHint.
  ///
  /// In en, this message translates to:
  /// **'Open a farm and set its harvest date. It then shows here.'**
  String get harvestDatesHint;

  /// No description provided for @showWholeMonth.
  ///
  /// In en, this message translates to:
  /// **'Show whole month'**
  String get showWholeMonth;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @askedAt.
  ///
  /// In en, this message translates to:
  /// **'Asked: {when}'**
  String askedAt(String when);

  /// No description provided for @approveResetWarning.
  ///
  /// In en, this message translates to:
  /// **'After this, anyone who knows the ID {id} can set a new password for {name}. Call {name} first to check that they asked.'**
  String approveResetWarning(String id, String name);

  /// No description provided for @resetNotApproved.
  ///
  /// In en, this message translates to:
  /// **'Not approved. {reason}'**
  String resetNotApproved(String reason);

  /// No description provided for @earlierRequests.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get earlierRequests;

  /// No description provided for @passwordChangedTag.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChangedTag;

  /// No description provided for @noResetsHint.
  ///
  /// In en, this message translates to:
  /// **'When an executive forgets their password and asks for a new one, it shows here.'**
  String get noResetsHint;

  /// No description provided for @yearsOld.
  ///
  /// In en, this message translates to:
  /// **'{count} years old'**
  String yearsOld(int count);

  /// No description provided for @checkHomeOnMap.
  ///
  /// In en, this message translates to:
  /// **'This is the place we found for that address. If it is right, tap the button again.'**
  String get checkHomeOnMap;

  /// No description provided for @homeNotFound.
  ///
  /// In en, this message translates to:
  /// **'This address was not found on the map. Choose a place from the list while typing, or add the village and district.'**
  String get homeNotFound;

  /// No description provided for @shareIdAndPassword.
  ///
  /// In en, this message translates to:
  /// **'Give them the ID {id} and the password you set.'**
  String shareIdAndPassword(String id);

  /// No description provided for @noFarmsYetAdmin.
  ///
  /// In en, this message translates to:
  /// **'Create the first farm, or let an executive add one.'**
  String get noFarmsYetAdmin;

  /// No description provided for @onboardedByThem.
  ///
  /// In en, this message translates to:
  /// **'Onboarded'**
  String get onboardedByThem;

  /// No description provided for @leadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No leads} =1{1 lead} other{{count} leads}}'**
  String leadCount(int count);

  /// No description provided for @noLeadsFound.
  ///
  /// In en, this message translates to:
  /// **'No leads found'**
  String get noLeadsFound;

  /// No description provided for @callPerson.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String callPerson(String name);

  /// No description provided for @enterLandPlace.
  ///
  /// In en, this message translates to:
  /// **'Enter the village or area'**
  String get enterLandPlace;

  /// No description provided for @chooseOne.
  ///
  /// In en, this message translates to:
  /// **'Choose one'**
  String get chooseOne;

  /// No description provided for @leadNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Lead not saved. {reason} Your answers are kept.'**
  String leadNotSaved(String reason);

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'This page does not exist'**
  String get pageNotFound;

  /// No description provided for @pageNotFoundHelp.
  ///
  /// In en, this message translates to:
  /// **'The link may be old or typed wrong.'**
  String get pageNotFoundHelp;

  /// No description provided for @goHome.
  ///
  /// In en, this message translates to:
  /// **'Go to home'**
  String get goHome;

  /// No description provided for @shineGoldStaff.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold staff'**
  String get shineGoldStaff;

  /// No description provided for @farmerSignInHelp.
  ///
  /// In en, this message translates to:
  /// **'Use the password you chose with your Shine Gold executive.'**
  String get farmerSignInHelp;

  /// No description provided for @tooManyPinTries.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait 15 minutes, then try again.'**
  String get tooManyPinTries;

  /// No description provided for @farmerLoginOff.
  ///
  /// In en, this message translates to:
  /// **'This login is switched off. Call Shine Gold.'**
  String get farmerLoginOff;

  /// No description provided for @amountChanged.
  ///
  /// In en, this message translates to:
  /// **'The amount you need to pay has changed. Check it and pay again.'**
  String get amountChanged;

  /// No description provided for @navShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get navShop;

  /// No description provided for @navMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get navMoney;

  /// No description provided for @navMyFarm.
  ///
  /// In en, this message translates to:
  /// **'My farm'**
  String get navMyFarm;

  /// No description provided for @youNeedToPay.
  ///
  /// In en, this message translates to:
  /// **'You need to pay'**
  String get youNeedToPay;

  /// No description provided for @allPaid.
  ///
  /// In en, this message translates to:
  /// **'All paid'**
  String get allPaid;

  /// No description provided for @nothingToPay.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pay now'**
  String get nothingToPay;

  /// No description provided for @moneyBeingChecked.
  ///
  /// In en, this message translates to:
  /// **'The office is checking {amount} you sent'**
  String moneyBeingChecked(String amount);

  /// No description provided for @payNow.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get payNow;

  /// No description provided for @paidOutOf.
  ///
  /// In en, this message translates to:
  /// **'{paid} paid out of {total}'**
  String paidOutOf(String paid, String total);

  /// No description provided for @forKgSold.
  ///
  /// In en, this message translates to:
  /// **'For {kg} kg you sold'**
  String forKgSold(String kg);

  /// No description provided for @yourExecutive.
  ///
  /// In en, this message translates to:
  /// **'Your Shine Gold executive'**
  String get yourExecutive;

  /// No description provided for @shineGoldOffice.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold office'**
  String get shineGoldOffice;

  /// No description provided for @latestLabel.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get latestLabel;

  /// No description provided for @shopHelp.
  ///
  /// In en, this message translates to:
  /// **'Order on WhatsApp. Your executive confirms it.'**
  String get shopHelp;

  /// No description provided for @fertilizers.
  ///
  /// In en, this message translates to:
  /// **'Fertilizers'**
  String get fertilizers;

  /// No description provided for @bioPesticides.
  ///
  /// In en, this message translates to:
  /// **'Bio-pesticides'**
  String get bioPesticides;

  /// No description provided for @otherProducts.
  ///
  /// In en, this message translates to:
  /// **'Other products'**
  String get otherProducts;

  /// No description provided for @notAvailableNow.
  ///
  /// In en, this message translates to:
  /// **'Not available now'**
  String get notAvailableNow;

  /// No description provided for @pointsOffNextOrder.
  ///
  /// In en, this message translates to:
  /// **'{amount} off your next order'**
  String pointsOffNextOrder(String amount);

  /// No description provided for @noProducts.
  ///
  /// In en, this message translates to:
  /// **'No products yet'**
  String get noProducts;

  /// No description provided for @noProductsHelp.
  ///
  /// In en, this message translates to:
  /// **'Products show here when Shine Gold adds them.'**
  String get noProductsHelp;

  /// No description provided for @aboutProduct.
  ///
  /// In en, this message translates to:
  /// **'What it does'**
  String get aboutProduct;

  /// No description provided for @howToUse.
  ///
  /// In en, this message translates to:
  /// **'How to use it'**
  String get howToUse;

  /// No description provided for @howMany.
  ///
  /// In en, this message translates to:
  /// **'How many?'**
  String get howMany;

  /// No description provided for @oneLess.
  ///
  /// In en, this message translates to:
  /// **'One less'**
  String get oneLess;

  /// No description provided for @oneMore.
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get oneMore;

  /// No description provided for @orderOnWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Order on WhatsApp'**
  String get orderOnWhatsApp;

  /// No description provided for @orderOnWhatsAppHelp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp opens with your order typed. Press send, and your executive confirms it.'**
  String get orderOnWhatsAppHelp;

  /// No description provided for @orderMessage.
  ///
  /// In en, this message translates to:
  /// **'Hello, I am {name}, {mobile}. I want to order {product} ({pack}). How many: {count}.'**
  String orderMessage(
      String name, String mobile, String product, String pack, int count);

  /// No description provided for @noNumberToOrder.
  ///
  /// In en, this message translates to:
  /// **'There is no number to order on yet. Ask your executive when you meet.'**
  String get noNumberToOrder;

  /// No description provided for @ordersAndBills.
  ///
  /// In en, this message translates to:
  /// **'Orders and bills'**
  String get ordersAndBills;

  /// No description provided for @soldToShineGold.
  ///
  /// In en, this message translates to:
  /// **'Sold to Shine Gold'**
  String get soldToShineGold;

  /// No description provided for @amountToCome.
  ///
  /// In en, this message translates to:
  /// **'{amount} to come to you'**
  String amountToCome(String amount);

  /// No description provided for @passbook.
  ///
  /// In en, this message translates to:
  /// **'Passbook'**
  String get passbook;

  /// No description provided for @youPaid.
  ///
  /// In en, this message translates to:
  /// **'You paid'**
  String get youPaid;

  /// No description provided for @shineGoldPaidYou.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold paid you'**
  String get shineGoldPaidYou;

  /// No description provided for @paidOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get paidOnline;

  /// No description provided for @paidAtBank.
  ///
  /// In en, this message translates to:
  /// **'Bank deposit'**
  String get paidAtBank;

  /// No description provided for @beingChecked.
  ///
  /// In en, this message translates to:
  /// **'Being checked'**
  String get beingChecked;

  /// No description provided for @notReceived.
  ///
  /// In en, this message translates to:
  /// **'Not received'**
  String get notReceived;

  /// No description provided for @noPassbook.
  ///
  /// In en, this message translates to:
  /// **'No payments yet'**
  String get noPassbook;

  /// No description provided for @noPassbookHelp.
  ///
  /// In en, this message translates to:
  /// **'What you pay and what Shine Gold pays you shows here.'**
  String get noPassbookHelp;

  /// No description provided for @orderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order {number}'**
  String orderNumber(String number);

  /// No description provided for @noOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get noOrders;

  /// No description provided for @noOrdersHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose something in the shop. Your executive then adds the order.'**
  String get noOrdersHelp;

  /// No description provided for @openShop.
  ///
  /// In en, this message translates to:
  /// **'Open the shop'**
  String get openShop;

  /// No description provided for @orderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Ordered'**
  String get orderPlaced;

  /// No description provided for @orderDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderDelivered;

  /// No description provided for @amountToPay.
  ///
  /// In en, this message translates to:
  /// **'{amount} to pay'**
  String amountToPay(String amount);

  /// No description provided for @paidLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paidLabel;

  /// No description provided for @whatYouOrdered.
  ///
  /// In en, this message translates to:
  /// **'What you ordered'**
  String get whatYouOrdered;

  /// No description provided for @billLabel.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get billLabel;

  /// No description provided for @priceOfItems.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get priceOfItems;

  /// No description provided for @discountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discountLabel;

  /// No description provided for @pointsUsed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 point used} other{{count} points used}}'**
  String pointsUsed(int count);

  /// No description provided for @stillToPay.
  ///
  /// In en, this message translates to:
  /// **'Still to pay'**
  String get stillToPay;

  /// No description provided for @openBill.
  ///
  /// In en, this message translates to:
  /// **'Open the bill'**
  String get openBill;

  /// No description provided for @fileNotOpened.
  ///
  /// In en, this message translates to:
  /// **'This did not open. Check your signal and try again.'**
  String get fileNotOpened;

  /// No description provided for @notHereAnyMore.
  ///
  /// In en, this message translates to:
  /// **'This is not here any more'**
  String get notHereAnyMore;

  /// No description provided for @payShineGold.
  ///
  /// In en, this message translates to:
  /// **'Pay Shine Gold'**
  String get payShineGold;

  /// No description provided for @howMuchToPay.
  ///
  /// In en, this message translates to:
  /// **'How much do you want to pay?'**
  String get howMuchToPay;

  /// No description provided for @payEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get payEverything;

  /// No description provided for @payAnotherAmount.
  ///
  /// In en, this message translates to:
  /// **'Another amount'**
  String get payAnotherAmount;

  /// No description provided for @amountInRupees.
  ///
  /// In en, this message translates to:
  /// **'Amount in rupees'**
  String get amountInRupees;

  /// No description provided for @enterAmountAtLeast.
  ///
  /// In en, this message translates to:
  /// **'Enter {amount} or more'**
  String enterAmountAtLeast(String amount);

  /// No description provided for @enterAmountAtMost.
  ///
  /// In en, this message translates to:
  /// **'You only need to pay {amount}. Enter that or less.'**
  String enterAmountAtMost(String amount);

  /// No description provided for @payAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String payAmount(String amount);

  /// No description provided for @payPageHelp.
  ///
  /// In en, this message translates to:
  /// **'The Razorpay page opens. Pay there, then come back here.'**
  String get payPageHelp;

  /// No description provided for @waitingForPayment.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your payment'**
  String get waitingForPayment;

  /// No description provided for @waitingForPaymentHelp.
  ///
  /// In en, this message translates to:
  /// **'If you have paid, wait here a little. Do not pay again.'**
  String get waitingForPaymentHelp;

  /// No description provided for @openPaymentPage.
  ///
  /// In en, this message translates to:
  /// **'Open the payment page'**
  String get openPaymentPage;

  /// No description provided for @paymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get paymentReceived;

  /// No description provided for @paymentCheckedHelp.
  ///
  /// In en, this message translates to:
  /// **'The office is checking it. Do not pay again.'**
  String get paymentCheckedHelp;

  /// No description provided for @paymentNotReceived.
  ///
  /// In en, this message translates to:
  /// **'Payment not received'**
  String get paymentNotReceived;

  /// No description provided for @paymentNotReceivedHelp.
  ///
  /// In en, this message translates to:
  /// **'If money left your bank, call Shine Gold before you pay again.'**
  String get paymentNotReceivedHelp;

  /// No description provided for @referenceNumber.
  ///
  /// In en, this message translates to:
  /// **'Reference {number}'**
  String referenceNumber(String number);

  /// No description provided for @soldSoFar.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get soldSoFar;

  /// No description provided for @youEarned.
  ///
  /// In en, this message translates to:
  /// **'You earned'**
  String get youEarned;

  /// No description provided for @paidToYou.
  ///
  /// In en, this message translates to:
  /// **'Paid to you'**
  String get paidToYou;

  /// No description provided for @stillToCome.
  ///
  /// In en, this message translates to:
  /// **'Still to come'**
  String get stillToCome;

  /// No description provided for @rateToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s rate: {amount} for 1 kg'**
  String rateToday(String amount);

  /// No description provided for @kgAt.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg at {amount}'**
  String kgAt(String kg, String amount);

  /// No description provided for @kgAmount.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg'**
  String kgAmount(String kg);

  /// No description provided for @whatYouSold.
  ///
  /// In en, this message translates to:
  /// **'What you sold'**
  String get whatYouSold;

  /// No description provided for @noSales.
  ///
  /// In en, this message translates to:
  /// **'Nothing sold yet'**
  String get noSales;

  /// No description provided for @noSalesHelp.
  ///
  /// In en, this message translates to:
  /// **'When Shine Gold buys your crop, the weight and the money show here.'**
  String get noSalesHelp;

  /// No description provided for @pointsLabel.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get pointsLabel;

  /// No description provided for @pointsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 point} other{{count} points}}'**
  String pointsCount(int count);

  /// No description provided for @referralHelp.
  ///
  /// In en, this message translates to:
  /// **'Tell another farmer about Shine Gold. When they join with your mobile number, points come to you.'**
  String get referralHelp;

  /// No description provided for @farmerJoined.
  ///
  /// In en, this message translates to:
  /// **'{name} joined'**
  String farmerJoined(String name);

  /// No description provided for @aFarmerJoined.
  ///
  /// In en, this message translates to:
  /// **'A farmer joined'**
  String get aFarmerJoined;

  /// No description provided for @usedOnOrder.
  ///
  /// In en, this message translates to:
  /// **'Used on an order'**
  String get usedOnOrder;

  /// No description provided for @changedByOffice.
  ///
  /// In en, this message translates to:
  /// **'Changed by the office'**
  String get changedByOffice;

  /// No description provided for @soilReport.
  ///
  /// In en, this message translates to:
  /// **'Soil report'**
  String get soilReport;

  /// No description provided for @waterReport.
  ///
  /// In en, this message translates to:
  /// **'Water report'**
  String get waterReport;

  /// No description provided for @soilAndWaterReports.
  ///
  /// In en, this message translates to:
  /// **'Soil and water reports'**
  String get soilAndWaterReports;

  /// No description provided for @noReports.
  ///
  /// In en, this message translates to:
  /// **'No reports yet'**
  String get noReports;

  /// No description provided for @noReportsHelp.
  ///
  /// In en, this message translates to:
  /// **'Your executive adds soil and water test results here.'**
  String get noReportsHelp;

  /// No description provided for @whatItMeans.
  ///
  /// In en, this message translates to:
  /// **'What it means'**
  String get whatItMeans;

  /// No description provided for @openReport.
  ///
  /// In en, this message translates to:
  /// **'Open the report'**
  String get openReport;

  /// No description provided for @harvestDateNotSet.
  ///
  /// In en, this message translates to:
  /// **'Harvest date not set yet'**
  String get harvestDateNotSet;

  /// No description provided for @noFarmHere.
  ///
  /// In en, this message translates to:
  /// **'Your farm is not here yet'**
  String get noFarmHere;

  /// No description provided for @noFarmHereHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask your executive to add it.'**
  String get noFarmHereHelp;

  /// No description provided for @photosAndVideos.
  ///
  /// In en, this message translates to:
  /// **'Photos and videos'**
  String get photosAndVideos;

  /// No description provided for @photosAndVideosHelp.
  ///
  /// In en, this message translates to:
  /// **'Other farms, and how to do things'**
  String get photosAndVideosHelp;

  /// No description provided for @playVideo.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get playVideo;

  /// No description provided for @videosLabel.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videosLabel;

  /// No description provided for @noMedia.
  ///
  /// In en, this message translates to:
  /// **'No photos or videos yet'**
  String get noMedia;

  /// No description provided for @noMediaHelp.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold adds farm photos and videos here.'**
  String get noMediaHelp;

  /// No description provided for @farmerAppLogin.
  ///
  /// In en, this message translates to:
  /// **'Farmer app login'**
  String get farmerAppLogin;

  /// No description provided for @farmerAppLoginHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a password with the farmer. They sign in with {mobile} and this password.'**
  String farmerAppLoginHelp(String mobile);

  /// No description provided for @farmerAppLoginLine.
  ///
  /// In en, this message translates to:
  /// **'Give a login, or set a new password'**
  String get farmerAppLoginLine;

  /// No description provided for @farmerCanSignIn.
  ///
  /// In en, this message translates to:
  /// **'{name} can sign in now'**
  String farmerCanSignIn(String name);

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get appSettings;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @testRemindersHelp.
  ///
  /// In en, this message translates to:
  /// **'Send a test to this phone'**
  String get testRemindersHelp;

  /// No description provided for @choosePlaceFromList.
  ///
  /// In en, this message translates to:
  /// **'Search for the place and choose it from the list'**
  String get choosePlaceFromList;

  /// No description provided for @logoutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Log out of this phone?'**
  String get logoutQuestion;

  /// No description provided for @logoutNeedsSignal.
  ///
  /// In en, this message translates to:
  /// **'To sign in again you need signal and your password.'**
  String get logoutNeedsSignal;

  /// No description provided for @visitsOnlyOnPhone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 visit is only on this phone and not sent yet. Get signal and let it send before you log out.} other{{count} visits are only on this phone and not sent yet. Get signal and let them send before you log out.}}'**
  String visitsOnlyOnPhone(int count);

  /// No description provided for @landStep.
  ///
  /// In en, this message translates to:
  /// **'Land'**
  String get landStep;

  /// No description provided for @nextCrop.
  ///
  /// In en, this message translates to:
  /// **'Next: crop'**
  String get nextCrop;

  /// No description provided for @saveFarm.
  ///
  /// In en, this message translates to:
  /// **'Save farm'**
  String get saveFarm;

  /// No description provided for @cornersMarked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 corner marked} other{{count} corners marked}}'**
  String cornersMarked(int count);

  /// No description provided for @markMoreCorners.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Mark 1 more corner} other{Mark {count} more corners}}'**
  String markMoreCorners(int count);

  /// No description provided for @cornerNumber.
  ///
  /// In en, this message translates to:
  /// **'Corner {number}'**
  String cornerNumber(int number);

  /// No description provided for @dragCornerToMove.
  ///
  /// In en, this message translates to:
  /// **'Drag a corner to move it.'**
  String get dragCornerToMove;

  /// No description provided for @addressFromMap.
  ///
  /// In en, this message translates to:
  /// **'Filled in from the map. Change it if it is wrong.'**
  String get addressFromMap;

  /// No description provided for @keptYourAnswers.
  ///
  /// In en, this message translates to:
  /// **'We kept what you filled in earlier.'**
  String get keptYourAnswers;

  /// No description provided for @startAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get startAgain;

  /// No description provided for @formCleared.
  ///
  /// In en, this message translates to:
  /// **'Form cleared'**
  String get formCleared;

  /// No description provided for @farmNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The farm is not saved yet. {reason}'**
  String farmNotSaved(String reason);

  /// No description provided for @farmAdded.
  ///
  /// In en, this message translates to:
  /// **'{farm} is added'**
  String farmAdded(String farm);

  /// No description provided for @couldNotFindYou.
  ///
  /// In en, this message translates to:
  /// **'We could not find where you are. Search for the village, or move the map to the farm.'**
  String get couldNotFindYou;

  /// No description provided for @noPlaceFound.
  ///
  /// In en, this message translates to:
  /// **'No place found. Check the spelling, or move the map to the farm.'**
  String get noPlaceFound;

  /// No description provided for @hoursCount.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String hoursCount(int count);

  /// No description provided for @visitCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 visit} other{{count} visits}}'**
  String visitCount(int count);

  /// No description provided for @photoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 photo} other{{count} photos}}'**
  String photoCount(int count);

  /// No description provided for @visitsSent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 visit sent} other{{count} visits sent}}'**
  String visitsSent(int count);

  /// No description provided for @sendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get sendNow;

  /// No description provided for @noVisitsFound.
  ///
  /// In en, this message translates to:
  /// **'No visits found'**
  String get noVisitsFound;

  /// No description provided for @startedLabel.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get startedLabel;

  /// No description provided for @finishedLabel.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finishedLabel;

  /// No description provided for @timeSpentLabel.
  ///
  /// In en, this message translates to:
  /// **'Time spent'**
  String get timeSpentLabel;

  /// No description provided for @pdfNotMade.
  ///
  /// In en, this message translates to:
  /// **'The PDF was not made. Try again.'**
  String get pdfNotMade;

  /// No description provided for @playVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Play voice note'**
  String get playVoiceNote;

  /// No description provided for @pauseVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Pause voice note'**
  String get pauseVoiceNote;

  /// No description provided for @recordingNow.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get recordingNow;

  /// No description provided for @voiceSavedLength.
  ///
  /// In en, this message translates to:
  /// **'Saved, {length}. Tap to record again.'**
  String voiceSavedLength(String length);

  /// No description provided for @visitStartedAt.
  ///
  /// In en, this message translates to:
  /// **'Started {time}'**
  String visitStartedAt(String time);

  /// No description provided for @noPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photos'**
  String get noPhotos;

  /// No description provided for @noVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'No voice note'**
  String get noVoiceNote;

  /// No description provided for @notAnswered.
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get notAnswered;

  /// No description provided for @answerThisQuestion.
  ///
  /// In en, this message translates to:
  /// **'Answer this question'**
  String get answerThisQuestion;

  /// No description provided for @optionalQuestion.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optionalQuestion;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total} · {name}'**
  String stepOf(int step, int total, String name);

  /// No description provided for @startingVisit.
  ///
  /// In en, this message translates to:
  /// **'Starting the visit…'**
  String get startingVisit;

  /// No description provided for @earlierAnswersBack.
  ///
  /// In en, this message translates to:
  /// **'Your earlier answers are back.'**
  String get earlierAnswersBack;

  /// No description provided for @photoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Photo removed'**
  String get photoRemoved;

  /// No description provided for @visitDeleted.
  ///
  /// In en, this message translates to:
  /// **'Visit deleted'**
  String get visitDeleted;

  /// No description provided for @directions.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get directions;

  /// No description provided for @harvestInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Today} =1{Tomorrow} other{In {count} days}}'**
  String harvestInDays(int count);

  /// No description provided for @harvestDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Yesterday} other{{count} days ago}}'**
  String harvestDaysAgo(int count);

  /// No description provided for @plantsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 plant} other{{count} plants}}'**
  String plantsCount(int count);

  /// No description provided for @minutesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutesCount(int count);

  /// No description provided for @hoursMinutesCount.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String hoursMinutesCount(int hours, int minutes);

  /// No description provided for @photoNumber.
  ///
  /// In en, this message translates to:
  /// **'Photo {number} of {total}'**
  String photoNumber(int number, int total);

  /// No description provided for @farmerGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, this is Shine Gold.'**
  String farmerGreeting(String name);

  /// No description provided for @harvestDateNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Harvest date not changed. {reason}'**
  String harvestDateNotSaved(String reason);

  /// No description provided for @turnOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOnLabel;

  /// No description provided for @filterToVisit.
  ///
  /// In en, this message translates to:
  /// **'To visit'**
  String get filterToVisit;

  /// No description provided for @kmShort.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String kmShort(String km);

  /// No description provided for @turnOnLocationForNearest.
  ///
  /// In en, this message translates to:
  /// **'Turn on location to see the nearest farms first.'**
  String get turnOnLocationForNearest;

  /// No description provided for @farmNotAccepted.
  ///
  /// In en, this message translates to:
  /// **'{farm} was not accepted. {reason}'**
  String farmNotAccepted(String farm, String reason);

  /// No description provided for @farmsToVisitCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 farm to visit} other{{count} farms to visit}}'**
  String farmsToVisitCount(int count);

  /// No description provided for @visitedTodayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 visited today} other{{count} visited today}}'**
  String visitedTodayCount(int count);

  /// No description provided for @nextFarmIs.
  ///
  /// In en, this message translates to:
  /// **'Next: {farm}'**
  String nextFarmIs(String farm);

  /// No description provided for @dayRingLabel.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} farms visited today'**
  String dayRingLabel(int done, int total);

  /// No description provided for @allFarmsVisited.
  ///
  /// In en, this message translates to:
  /// **'No farm needs a visit now'**
  String get allFarmsVisited;

  /// No description provided for @noFarmsAssignedYet.
  ///
  /// In en, this message translates to:
  /// **'No farms yet'**
  String get noFarmsAssignedYet;

  /// No description provided for @noFarmsAssignedHint.
  ///
  /// In en, this message translates to:
  /// **'Add your first farm, or ask your admin to assign one.'**
  String get noFarmsAssignedHint;

  /// No description provided for @farmsToVisit.
  ///
  /// In en, this message translates to:
  /// **'Farms to visit'**
  String get farmsToVisit;

  /// No description provided for @harvestNextTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'Harvest in the next 14 days'**
  String get harvestNextTwoWeeks;

  /// No description provided for @visitsWaitingToSend.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 visit waiting to be sent} other{{count} visits waiting to be sent}}'**
  String visitsWaitingToSend(int count);

  /// No description provided for @visitsWaitingHint.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. They go when you have signal.'**
  String get visitsWaitingHint;

  /// No description provided for @showAllCount.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String showAllCount(int count);

  /// No description provided for @farmsAndAcres.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 farm} other{{count} farms}} · {acres} acres'**
  String farmsAndAcres(int count, String acres);

  /// No description provided for @photosBlocked.
  ///
  /// In en, this message translates to:
  /// **'Photos are off for Shine Gold. Turn them on in Settings.'**
  String get photosBlocked;

  /// No description provided for @photoNotAdded.
  ///
  /// In en, this message translates to:
  /// **'The photo was not added. Try again.'**
  String get photoNotAdded;

  /// No description provided for @cameraBlocked.
  ///
  /// In en, this message translates to:
  /// **'Camera is off for Shine Gold. Turn it on in Settings.'**
  String get cameraBlocked;

  /// No description provided for @cameraNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera to take a photo, or choose one from the gallery.'**
  String get cameraNeeded;

  /// No description provided for @addPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addPhotoTitle;

  /// No description provided for @answersStillNeeded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 answer still needed} other{{count} answers still needed}}'**
  String answersStillNeeded(int count);

  /// No description provided for @recordingNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Recording did not start: {reason}'**
  String recordingNotStarted(String reason);

  /// No description provided for @recordingNotStopped.
  ///
  /// In en, this message translates to:
  /// **'Recording did not stop: {reason}'**
  String recordingNotStopped(String reason);

  /// No description provided for @voiceNotUploaded.
  ///
  /// In en, this message translates to:
  /// **'Voice note not sent: {reason}'**
  String voiceNotUploaded(String reason);

  /// No description provided for @farmAddedToYours.
  ///
  /// In en, this message translates to:
  /// **'{farm} is now one of your farms'**
  String farmAddedToYours(String farm);

  /// No description provided for @phoneAppNotOpened.
  ///
  /// In en, this message translates to:
  /// **'The phone app did not open. Call {number} yourself.'**
  String phoneAppNotOpened(String number);

  /// No description provided for @whatsAppNotOpened.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp did not open. Check that it is installed.'**
  String get whatsAppNotOpened;

  /// No description provided for @searchEverything.
  ///
  /// In en, this message translates to:
  /// **'Universal search'**
  String get searchEverything;

  /// No description provided for @searchEverythingHint.
  ///
  /// In en, this message translates to:
  /// **'Farm, farmer, team, crop or phone'**
  String get searchEverythingHint;

  /// No description provided for @actionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actionsLabel;

  /// No description provided for @openLabel.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openLabel;

  /// No description provided for @nothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches “{query}”'**
  String nothingMatches(String query);

  /// No description provided for @nothingMatchesHint.
  ///
  /// In en, this message translates to:
  /// **'Check the spelling, or try the phone number.'**
  String get nothingMatchesHint;

  /// No description provided for @farmsNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Farms could not load. Check your signal and try again.'**
  String get farmsNotLoaded;

  /// No description provided for @confirmBoundaryButton.
  ///
  /// In en, this message translates to:
  /// **'Save boundary'**
  String get confirmBoundaryButton;

  /// No description provided for @farmBoundaryMustBeInIndia.
  ///
  /// In en, this message translates to:
  /// **'The land must be inside India.'**
  String get farmBoundaryMustBeInIndia;

  /// No description provided for @yourGpsOutsideIndiaSearch.
  ///
  /// In en, this message translates to:
  /// **'Your location is outside India. Search for the village instead.'**
  String get yourGpsOutsideIndiaSearch;

  /// No description provided for @recordInteractionButton.
  ///
  /// In en, this message translates to:
  /// **'Add a lead'**
  String get recordInteractionButton;

  /// No description provided for @editInteractionTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit lead'**
  String get editInteractionTitle;

  /// No description provided for @captureProspectFarmerDetails.
  ///
  /// In en, this message translates to:
  /// **'A farmer who may join'**
  String get captureProspectFarmerDetails;

  /// No description provided for @landLocationInput.
  ///
  /// In en, this message translates to:
  /// **'Where is the land?'**
  String get landLocationInput;

  /// No description provided for @landLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Village, mandal'**
  String get landLocationHint;

  /// No description provided for @currentCropInput.
  ///
  /// In en, this message translates to:
  /// **'Current crop'**
  String get currentCropInput;

  /// No description provided for @specifyCrop.
  ///
  /// In en, this message translates to:
  /// **'Which crop?'**
  String get specifyCrop;

  /// No description provided for @planningToTake.
  ///
  /// In en, this message translates to:
  /// **'When do they want to start?'**
  String get planningToTake;

  /// No description provided for @onboardingStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'How ready are they?'**
  String get onboardingStatusLabel;

  /// No description provided for @notesOptionalInput.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesOptionalInput;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @enterTheCropName.
  ///
  /// In en, this message translates to:
  /// **'Enter the crop name'**
  String get enterTheCropName;

  /// No description provided for @interactionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Lead saved'**
  String get interactionUpdated;

  /// No description provided for @interactionSaved.
  ///
  /// In en, this message translates to:
  /// **'Lead saved'**
  String get interactionSaved;

  /// No description provided for @selectACrop.
  ///
  /// In en, this message translates to:
  /// **'Select a crop'**
  String get selectACrop;

  /// No description provided for @searchNamePhoneLocation.
  ///
  /// In en, this message translates to:
  /// **'Name, phone or village'**
  String get searchNamePhoneLocation;

  /// No description provided for @logConversationsWithFarmers.
  ///
  /// In en, this message translates to:
  /// **'Met a farmer who may join? Add them here so you remember to call.'**
  String get logConversationsWithFarmers;

  /// No description provided for @pdfLabel.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get pdfLabel;

  /// No description provided for @preparingPdf.
  ///
  /// In en, this message translates to:
  /// **'Making the PDF…'**
  String get preparingPdf;

  /// No description provided for @noStructuredReportAnswers.
  ///
  /// In en, this message translates to:
  /// **'No answers were saved for this visit.'**
  String get noStructuredReportAnswers;

  /// No description provided for @additionalNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Additional notes'**
  String get additionalNotesLabel;

  /// No description provided for @voiceNoteRecordedButNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'A voice note was recorded, but the sound file is missing.'**
  String get voiceNoteRecordedButNotAvailable;

  /// No description provided for @photosCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Photos ({count})'**
  String photosCountLabel(int count);

  /// No description provided for @harvestSoon.
  ///
  /// In en, this message translates to:
  /// **'Harvest soon'**
  String get harvestSoon;

  /// No description provided for @viewFarmDetails.
  ///
  /// In en, this message translates to:
  /// **'View farm'**
  String get viewFarmDetails;

  /// No description provided for @farmsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} farms'**
  String farmsCount(int count);

  /// No description provided for @photosLabel.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photosLabel;

  /// No description provided for @tapToRecordMax.
  ///
  /// In en, this message translates to:
  /// **'Tap to record (max {max})'**
  String tapToRecordMax(String max);

  /// No description provided for @cropCotton.
  ///
  /// In en, this message translates to:
  /// **'Cotton'**
  String get cropCotton;

  /// No description provided for @cropPaddy.
  ///
  /// In en, this message translates to:
  /// **'Paddy'**
  String get cropPaddy;

  /// No description provided for @cropWheat.
  ///
  /// In en, this message translates to:
  /// **'Wheat'**
  String get cropWheat;

  /// No description provided for @cropMaize.
  ///
  /// In en, this message translates to:
  /// **'Maize'**
  String get cropMaize;

  /// No description provided for @cropGroundnut.
  ///
  /// In en, this message translates to:
  /// **'Groundnut'**
  String get cropGroundnut;

  /// No description provided for @cropSugarcane.
  ///
  /// In en, this message translates to:
  /// **'Sugarcane'**
  String get cropSugarcane;

  /// No description provided for @cropChilli.
  ///
  /// In en, this message translates to:
  /// **'Chilli'**
  String get cropChilli;

  /// No description provided for @cropTurmeric.
  ///
  /// In en, this message translates to:
  /// **'Turmeric'**
  String get cropTurmeric;

  /// No description provided for @cropVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get cropVegetables;

  /// No description provided for @cropMillets.
  ///
  /// In en, this message translates to:
  /// **'Millets'**
  String get cropMillets;

  /// No description provided for @harvestedLabel.
  ///
  /// In en, this message translates to:
  /// **'Harvested'**
  String get harvestedLabel;

  /// No description provided for @blockedLabel.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get blockedLabel;

  /// No description provided for @cancelledLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelledLabel;

  /// No description provided for @visitedBy.
  ///
  /// In en, this message translates to:
  /// **'Visited by'**
  String get visitedBy;

  /// No description provided for @visitReportNotFound.
  ///
  /// In en, this message translates to:
  /// **'This visit report was not found.'**
  String get visitReportNotFound;

  /// No description provided for @onboardedBy.
  ///
  /// In en, this message translates to:
  /// **'Onboarded by {name}'**
  String onboardedBy(String name);

  /// No description provided for @harvestDateOnly.
  ///
  /// In en, this message translates to:
  /// **'Harvest {date}'**
  String harvestDateOnly(String date);

  /// No description provided for @aadharLabel.
  ///
  /// In en, this message translates to:
  /// **'Aadhar: {number}'**
  String aadharLabel(String number);

  /// No description provided for @findingAddress.
  ///
  /// In en, this message translates to:
  /// **'Finding address…'**
  String get findingAddress;

  /// No description provided for @locationSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search needs signal. You can still move the map to the farm by hand.'**
  String get locationSearchFailed;

  /// No description provided for @openInGoogleMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get openInGoogleMaps;

  /// No description provided for @couldNotOpenGoogleMaps.
  ///
  /// In en, this message translates to:
  /// **'Could not open Google Maps. Install Maps or a browser.'**
  String get couldNotOpenGoogleMaps;

  /// No description provided for @noMatchingPlaces.
  ///
  /// In en, this message translates to:
  /// **'No matching places found. Try area + city names.'**
  String get noMatchingPlaces;

  /// No description provided for @couldNotLoadSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Could not load address suggestions. Check connection and try again.'**
  String get couldNotLoadSuggestions;

  /// No description provided for @pleaseFixHighlightedFields.
  ///
  /// In en, this message translates to:
  /// **'Please fix the highlighted fields above'**
  String get pleaseFixHighlightedFields;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @profilePhotoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated'**
  String get profilePhotoUpdated;

  /// No description provided for @mayTakeAFewMinutes.
  ///
  /// In en, this message translates to:
  /// **'This may take a few minutes…'**
  String get mayTakeAFewMinutes;

  /// No description provided for @offlineTapPlayToRetry.
  ///
  /// In en, this message translates to:
  /// **'No signal. Tap play again when you have signal.'**
  String get offlineTapPlayToRetry;

  /// No description provided for @couldNotLoadVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'This voice note did not load. Tap play to try again.'**
  String get couldNotLoadVoiceNote;

  /// No description provided for @tapPlayToListen.
  ///
  /// In en, this message translates to:
  /// **'Tap play to listen'**
  String get tapPlayToListen;

  /// No description provided for @selectAtLeastOneOption.
  ///
  /// In en, this message translates to:
  /// **'Select at least one option'**
  String get selectAtLeastOneOption;

  /// No description provided for @pleaseCompleteAllRows.
  ///
  /// In en, this message translates to:
  /// **'Please complete all rows'**
  String get pleaseCompleteAllRows;

  /// No description provided for @enterYourResponse.
  ///
  /// In en, this message translates to:
  /// **'Enter your response'**
  String get enterYourResponse;

  /// No description provided for @timelineOneWeek.
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get timelineOneWeek;

  /// No description provided for @timelineTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'2 weeks'**
  String get timelineTwoWeeks;

  /// No description provided for @timelineThreeWeeks.
  ///
  /// In en, this message translates to:
  /// **'3 weeks'**
  String get timelineThreeWeeks;

  /// No description provided for @timelineFourWeeks.
  ///
  /// In en, this message translates to:
  /// **'4 weeks'**
  String get timelineFourWeeks;

  /// No description provided for @timelineTwoMonths.
  ///
  /// In en, this message translates to:
  /// **'2 months'**
  String get timelineTwoMonths;

  /// No description provided for @timelineFourPlusMonths.
  ///
  /// In en, this message translates to:
  /// **'4+ months'**
  String get timelineFourPlusMonths;

  /// No description provided for @planningTimelineLabel.
  ///
  /// In en, this message translates to:
  /// **'Start in {timeline} · Added {date}'**
  String planningTimelineLabel(String timeline, String date);

  /// No description provided for @enterTotalAcres.
  ///
  /// In en, this message translates to:
  /// **'Enter the acres'**
  String get enterTotalAcres;

  /// No description provided for @mobileOrFarmerId.
  ///
  /// In en, this message translates to:
  /// **'Mobile number or farmer ID'**
  String get mobileOrFarmerId;

  /// No description provided for @farmerId.
  ///
  /// In en, this message translates to:
  /// **'Farmer ID'**
  String get farmerId;

  /// No description provided for @enterMobileOrFarmerId.
  ///
  /// In en, this message translates to:
  /// **'Enter your 10-digit mobile number, or your farmer ID'**
  String get enterMobileOrFarmerId;

  /// No description provided for @wrongFarmerLogin.
  ///
  /// In en, this message translates to:
  /// **'This number and password do not match. Check both and try again.'**
  String get wrongFarmerLogin;

  /// No description provided for @forgotPasswordFarmerHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask your Shine Gold executive for a new password. They set it on their own phone, with you.'**
  String get forgotPasswordFarmerHelp;

  /// No description provided for @passwordNow.
  ///
  /// In en, this message translates to:
  /// **'The password you use now'**
  String get passwordNow;

  /// No description provided for @passwordHelp.
  ///
  /// In en, this message translates to:
  /// **'At least 6 letters or numbers that only you know.'**
  String get passwordHelp;

  /// No description provided for @passwordTooEasy.
  ///
  /// In en, this message translates to:
  /// **'This password is easy to guess. Choose another one.'**
  String get passwordTooEasy;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @wrongPasswordNow.
  ///
  /// In en, this message translates to:
  /// **'The password you use now is not right. Type it again.'**
  String get wrongPasswordNow;

  /// No description provided for @logoutNeedsPassword.
  ///
  /// In en, this message translates to:
  /// **'To sign in again you need signal and your password.'**
  String get logoutNeedsPassword;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @statusTitle.
  ///
  /// In en, this message translates to:
  /// **'App status'**
  String get statusTitle;

  /// No description provided for @statusRow.
  ///
  /// In en, this message translates to:
  /// **'Connection, updates and help'**
  String get statusRow;

  /// No description provided for @statusGood.
  ///
  /// In en, this message translates to:
  /// **'Everything is working'**
  String get statusGood;

  /// No description provided for @statusGoodHelp.
  ///
  /// In en, this message translates to:
  /// **'Your phone and Shine Gold are talking.'**
  String get statusGoodHelp;

  /// No description provided for @statusOffline.
  ///
  /// In en, this message translates to:
  /// **'No signal right now'**
  String get statusOffline;

  /// No description provided for @statusOfflineHelp.
  ///
  /// In en, this message translates to:
  /// **'You can go on working. Your work stays on this phone and goes when you have signal.'**
  String get statusOfflineHelp;

  /// No description provided for @statusServer.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold is not answering'**
  String get statusServer;

  /// No description provided for @statusServerHelp.
  ///
  /// In en, this message translates to:
  /// **'Your phone is fine; the problem is ours. The app keeps trying by itself.'**
  String get statusServerHelp;

  /// No description provided for @statusSlow.
  ///
  /// In en, this message translates to:
  /// **'Waking up Shine Gold. This can take a minute.'**
  String get statusSlow;

  /// No description provided for @statusBack.
  ///
  /// In en, this message translates to:
  /// **'Connected again'**
  String get statusBack;

  /// No description provided for @maintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'We are working on Shine Gold'**
  String get maintenanceTitle;

  /// No description provided for @maintenanceHelp.
  ///
  /// In en, this message translates to:
  /// **'It opens again soon. Nothing you saved is lost.'**
  String get maintenanceHelp;

  /// No description provided for @maintenanceUntil.
  ///
  /// In en, this message translates to:
  /// **'Open again around {time}'**
  String maintenanceUntil(String time);

  /// No description provided for @updateTitle.
  ///
  /// In en, this message translates to:
  /// **'A new Shine Gold app is ready'**
  String get updateTitle;

  /// No description provided for @updateHelp.
  ///
  /// In en, this message translates to:
  /// **'This one is too old to go on. The update is free and keeps your work.'**
  String get updateHelp;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Get the new app'**
  String get updateNow;

  /// No description provided for @updateAskOffice.
  ///
  /// In en, this message translates to:
  /// **'Ask your Shine Gold office for the new app.'**
  String get updateAskOffice;

  /// No description provided for @statusSignal.
  ///
  /// In en, this message translates to:
  /// **'Phone signal'**
  String get statusSignal;

  /// No description provided for @statusSignalOn.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get statusSignalOn;

  /// No description provided for @statusSignalOff.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get statusSignalOff;

  /// No description provided for @statusAnswers.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold server'**
  String get statusAnswers;

  /// No description provided for @statusAnsweredIn.
  ///
  /// In en, this message translates to:
  /// **'Answers in {seconds} seconds'**
  String statusAnsweredIn(String seconds);

  /// No description provided for @statusNotAsked.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get statusNotAsked;

  /// No description provided for @statusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting on this phone'**
  String get statusWaiting;

  /// No description provided for @statusNothingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Nothing. Everything has been sent.'**
  String get statusNothingWaiting;

  /// No description provided for @statusVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get statusVersion;

  /// No description provided for @statusLatest.
  ///
  /// In en, this message translates to:
  /// **'{version}, the newest'**
  String statusLatest(String version);

  /// No description provided for @statusOld.
  ///
  /// In en, this message translates to:
  /// **'{version}. A newer one is ready.'**
  String statusOld(String version);

  /// No description provided for @recentProblems.
  ///
  /// In en, this message translates to:
  /// **'Recent problems'**
  String get recentProblems;

  /// No description provided for @noProblems.
  ///
  /// In en, this message translates to:
  /// **'No problems on this phone'**
  String get noProblems;

  /// No description provided for @problemServer.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold did not answer'**
  String get problemServer;

  /// No description provided for @problemApp.
  ///
  /// In en, this message translates to:
  /// **'A part of the app stopped'**
  String get problemApp;

  /// No description provided for @sendToOffice.
  ///
  /// In en, this message translates to:
  /// **'Send to the office'**
  String get sendToOffice;

  /// No description provided for @sendToOfficeHelp.
  ///
  /// In en, this message translates to:
  /// **'Sends the version and these problems. No names, numbers or photos.'**
  String get sendToOfficeHelp;

  /// No description provided for @partBroken.
  ///
  /// In en, this message translates to:
  /// **'This part did not open. Go back and try again.'**
  String get partBroken;

  /// No description provided for @statusLastAnswer.
  ///
  /// In en, this message translates to:
  /// **'Last answer at {time}'**
  String statusLastAnswer(String time);

  /// No description provided for @procurement.
  ///
  /// In en, this message translates to:
  /// **'Procurement'**
  String get procurement;

  /// No description provided for @procurementLine.
  ///
  /// In en, this message translates to:
  /// **'Plan, weigh and pay for the crop'**
  String get procurementLine;

  /// No description provided for @stagePlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get stagePlanned;

  /// No description provided for @stageWeighed.
  ///
  /// In en, this message translates to:
  /// **'Weighed'**
  String get stageWeighed;

  /// No description provided for @stageReceived.
  ///
  /// In en, this message translates to:
  /// **'At store'**
  String get stageReceived;

  /// No description provided for @stagePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get stagePaid;

  /// No description provided for @toWeigh.
  ///
  /// In en, this message translates to:
  /// **'To weigh'**
  String get toWeigh;

  /// No description provided for @toStore.
  ///
  /// In en, this message translates to:
  /// **'To the store'**
  String get toStore;

  /// No description provided for @toPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get toPay;

  /// No description provided for @pickupsToWeigh.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to weigh} one{1 pickup to weigh} other{{count} pickups to weigh}}'**
  String pickupsToWeigh(int count);

  /// No description provided for @pickupsToPay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Everybody is paid} one{1 farmer to pay} other{{count} farmers to pay}}'**
  String pickupsToPay(int count);

  /// No description provided for @planPickup.
  ///
  /// In en, this message translates to:
  /// **'Plan a pickup'**
  String get planPickup;

  /// No description provided for @noPickups.
  ///
  /// In en, this message translates to:
  /// **'No pickups yet'**
  String get noPickups;

  /// No description provided for @noPickupsHelp.
  ///
  /// In en, this message translates to:
  /// **'Plan one when a farm is ready to harvest. Weighing, grade and payment follow from it.'**
  String get noPickupsHelp;

  /// No description provided for @noPickupsHere.
  ///
  /// In en, this message translates to:
  /// **'Nothing here right now'**
  String get noPickupsHere;

  /// No description provided for @procurementNotOn.
  ///
  /// In en, this message translates to:
  /// **'Procurement is not switched on yet'**
  String get procurementNotOn;

  /// No description provided for @notOnYetHelp.
  ///
  /// In en, this message translates to:
  /// **'The app is ready. It starts working when the Shine Gold server is updated.'**
  String get notOnYetHelp;

  /// No description provided for @aboutKg.
  ///
  /// In en, this message translates to:
  /// **'About {kg} kg'**
  String aboutKg(String kg);

  /// No description provided for @moneyToPay.
  ///
  /// In en, this message translates to:
  /// **'Money to pay'**
  String get moneyToPay;

  /// No description provided for @boughtThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Bought in 30 days'**
  String get boughtThisMonth;

  /// No description provided for @boughtEachWeek.
  ///
  /// In en, this message translates to:
  /// **'Bought each week, kg'**
  String get boughtEachWeek;

  /// No description provided for @byGrade.
  ///
  /// In en, this message translates to:
  /// **'By grade, kg'**
  String get byGrade;

  /// No description provided for @byCrop.
  ///
  /// In en, this message translates to:
  /// **'By crop, kg'**
  String get byCrop;

  /// No description provided for @gradeName.
  ///
  /// In en, this message translates to:
  /// **'Grade {letter}'**
  String gradeName(String letter);

  /// No description provided for @ratesTitle.
  ///
  /// In en, this message translates to:
  /// **'Rates for a kg'**
  String get ratesTitle;

  /// No description provided for @ratesLine.
  ///
  /// In en, this message translates to:
  /// **'What Shine Gold pays for each crop'**
  String get ratesLine;

  /// No description provided for @noRates.
  ///
  /// In en, this message translates to:
  /// **'No rates set yet'**
  String get noRates;

  /// No description provided for @noRatesHelp.
  ///
  /// In en, this message translates to:
  /// **'Until there is a rate, a slip shows the weight and the price comes later.'**
  String get noRatesHelp;

  /// No description provided for @addCropRate.
  ///
  /// In en, this message translates to:
  /// **'Add a crop'**
  String get addCropRate;

  /// No description provided for @saveRate.
  ///
  /// In en, this message translates to:
  /// **'Save rate'**
  String get saveRate;

  /// No description provided for @rateSaved.
  ///
  /// In en, this message translates to:
  /// **'Rate for {crop} saved'**
  String rateSaved(String crop);

  /// No description provided for @rateHelp.
  ///
  /// In en, this message translates to:
  /// **'In rupees for 1 kg. It counts for everything weighed from now on.'**
  String get rateHelp;

  /// No description provided for @enterRate.
  ///
  /// In en, this message translates to:
  /// **'Enter a price'**
  String get enterRate;

  /// No description provided for @rateOrder.
  ///
  /// In en, this message translates to:
  /// **'A better grade cannot cost less'**
  String get rateOrder;

  /// No description provided for @whichFarm.
  ///
  /// In en, this message translates to:
  /// **'Which farm?'**
  String get whichFarm;

  /// No description provided for @whichDay.
  ///
  /// In en, this message translates to:
  /// **'Which day?'**
  String get whichDay;

  /// No description provided for @howMuchCrop.
  ///
  /// In en, this message translates to:
  /// **'About how much?'**
  String get howMuchCrop;

  /// No description provided for @expectedKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected weight, kg'**
  String get expectedKgLabel;

  /// No description provided for @enterWeight.
  ///
  /// In en, this message translates to:
  /// **'Enter a weight in kg'**
  String get enterWeight;

  /// No description provided for @pickupNoteHint.
  ///
  /// In en, this message translates to:
  /// **'For the driver: gate, road, who to ask'**
  String get pickupNoteHint;

  /// No description provided for @pickupPlanned.
  ///
  /// In en, this message translates to:
  /// **'Pickup planned for {day}'**
  String pickupPlanned(String day);

  /// No description provided for @otherDay.
  ///
  /// In en, this message translates to:
  /// **'Other day'**
  String get otherDay;

  /// No description provided for @stepWeigh.
  ///
  /// In en, this message translates to:
  /// **'Weigh the crates'**
  String get stepWeigh;

  /// No description provided for @stepGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade and price'**
  String get stepGrade;

  /// No description provided for @stepSign.
  ///
  /// In en, this message translates to:
  /// **'Farmer checks and signs'**
  String get stepSign;

  /// No description provided for @withCrop.
  ///
  /// In en, this message translates to:
  /// **'With crop, kg'**
  String get withCrop;

  /// No description provided for @emptyCrate.
  ///
  /// In en, this message translates to:
  /// **'Empty crate, kg'**
  String get emptyCrate;

  /// No description provided for @emptyCrates.
  ///
  /// In en, this message translates to:
  /// **'Empty crates'**
  String get emptyCrates;

  /// No description provided for @addCrate.
  ///
  /// In en, this message translates to:
  /// **'Add crate'**
  String get addCrate;

  /// No description provided for @crateNumber.
  ///
  /// In en, this message translates to:
  /// **'Crate {number}'**
  String crateNumber(int number);

  /// No description provided for @crateRemoved.
  ///
  /// In en, this message translates to:
  /// **'Crate removed'**
  String get crateRemoved;

  /// No description provided for @removeCrate.
  ///
  /// In en, this message translates to:
  /// **'Remove crate {number}'**
  String removeCrate(int number);

  /// No description provided for @cratesOnTruck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No crates yet} one{1 crate} other{{count} crates}}'**
  String cratesOnTruck(int count);

  /// No description provided for @cratesOnScale.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 crate with crop} other{{count} crates with crop}}'**
  String cratesOnScale(int count);

  /// No description provided for @onTheScale.
  ///
  /// In en, this message translates to:
  /// **'on the scale'**
  String get onTheScale;

  /// No description provided for @cropSoFar.
  ///
  /// In en, this message translates to:
  /// **'crop so far'**
  String get cropSoFar;

  /// No description provided for @crateTooLight.
  ///
  /// In en, this message translates to:
  /// **'The crate with crop must weigh more than the empty one'**
  String get crateTooLight;

  /// No description provided for @weighFirst.
  ///
  /// In en, this message translates to:
  /// **'Weigh at least one crate'**
  String get weighFirst;

  /// No description provided for @whichGrade.
  ///
  /// In en, this message translates to:
  /// **'How good is the crop?'**
  String get whichGrade;

  /// No description provided for @chooseGrade.
  ///
  /// In en, this message translates to:
  /// **'Choose a grade'**
  String get chooseGrade;

  /// No description provided for @gradeBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get gradeBest;

  /// No description provided for @gradeGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get gradeGood;

  /// No description provided for @gradeFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get gradeFair;

  /// No description provided for @cutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Take weight off?'**
  String get cutQuestion;

  /// No description provided for @cutHelp.
  ///
  /// In en, this message translates to:
  /// **'Only for what cannot be sold. The farmer sees the reason on the slip.'**
  String get cutHelp;

  /// No description provided for @takeMoreOff.
  ///
  /// In en, this message translates to:
  /// **'Take off more'**
  String get takeMoreOff;

  /// No description provided for @takeLessOff.
  ///
  /// In en, this message translates to:
  /// **'Take off less'**
  String get takeLessOff;

  /// No description provided for @whyCut.
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get whyCut;

  /// No description provided for @chooseReason.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason'**
  String get chooseReason;

  /// No description provided for @cutWet.
  ///
  /// In en, this message translates to:
  /// **'Wet'**
  String get cutWet;

  /// No description provided for @cutDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get cutDamaged;

  /// No description provided for @cutDirt.
  ///
  /// In en, this message translates to:
  /// **'Soil or stones'**
  String get cutDirt;

  /// No description provided for @cutUnripe.
  ///
  /// In en, this message translates to:
  /// **'Unripe'**
  String get cutUnripe;

  /// No description provided for @cutOther.
  ///
  /// In en, this message translates to:
  /// **'Taken off'**
  String get cutOther;

  /// No description provided for @weightPaid.
  ///
  /// In en, this message translates to:
  /// **'Weight paid for'**
  String get weightPaid;

  /// No description provided for @perKg.
  ///
  /// In en, this message translates to:
  /// **'{amount} for 1 kg'**
  String perKg(String amount);

  /// No description provided for @priceToCome.
  ///
  /// In en, this message translates to:
  /// **'Price to come'**
  String get priceToCome;

  /// No description provided for @toPayFarmer.
  ///
  /// In en, this message translates to:
  /// **'Farmer gets'**
  String get toPayFarmer;

  /// No description provided for @weighingSlip.
  ///
  /// In en, this message translates to:
  /// **'Weighing slip'**
  String get weighingSlip;

  /// No description provided for @signHere.
  ///
  /// In en, this message translates to:
  /// **'{name} signs here'**
  String signHere(String name);

  /// No description provided for @signAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign again'**
  String get signAgain;

  /// No description provided for @signedBy.
  ///
  /// In en, this message translates to:
  /// **'Signed by {name}'**
  String signedBy(String name);

  /// No description provided for @saveWeighing.
  ///
  /// In en, this message translates to:
  /// **'Save the weighing'**
  String get saveWeighing;

  /// No description provided for @weighingSaved.
  ///
  /// In en, this message translates to:
  /// **'Weighing saved'**
  String get weighingSaved;

  /// No description provided for @weighingKept.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. It goes when you have signal.'**
  String get weighingKept;

  /// No description provided for @notSentYet.
  ///
  /// In en, this message translates to:
  /// **'Not sent yet'**
  String get notSentYet;

  /// No description provided for @startWeighing.
  ///
  /// In en, this message translates to:
  /// **'Start weighing'**
  String get startWeighing;

  /// No description provided for @arrivedAtStore.
  ///
  /// In en, this message translates to:
  /// **'Arrived at the store'**
  String get arrivedAtStore;

  /// No description provided for @weightAtStore.
  ///
  /// In en, this message translates to:
  /// **'Weight at the store, kg'**
  String get weightAtStore;

  /// No description provided for @storeHelp.
  ///
  /// In en, this message translates to:
  /// **'It was {kg} kg at the farm. Weigh the load again.'**
  String storeHelp(String kg);

  /// No description provided for @storeLess.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg less than at the farm'**
  String storeLess(String kg);

  /// No description provided for @storeMore.
  ///
  /// In en, this message translates to:
  /// **'{kg} kg more than at the farm'**
  String storeMore(String kg);

  /// No description provided for @storeSame.
  ///
  /// In en, this message translates to:
  /// **'The same as at the farm'**
  String get storeSame;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get markPaid;

  /// No description provided for @markPaidHelp.
  ///
  /// In en, this message translates to:
  /// **'Send {amount} to {name} from the bank first. Then type the number the bank gave.'**
  String markPaidHelp(String amount, String name);

  /// No description provided for @bankReference.
  ///
  /// In en, this message translates to:
  /// **'Bank or UPI number'**
  String get bankReference;

  /// No description provided for @enterReference.
  ///
  /// In en, this message translates to:
  /// **'Type the number'**
  String get enterReference;

  /// No description provided for @farmerPaid.
  ///
  /// In en, this message translates to:
  /// **'{name} is paid'**
  String farmerPaid(String name);

  /// No description provided for @cancelPickup.
  ///
  /// In en, this message translates to:
  /// **'Cancel this pickup'**
  String get cancelPickup;

  /// No description provided for @cancelPickupHelp.
  ///
  /// In en, this message translates to:
  /// **'The farmer no longer sees it. Say why, for the office.'**
  String get cancelPickupHelp;

  /// No description provided for @pickupCancelled.
  ///
  /// In en, this message translates to:
  /// **'Pickup cancelled'**
  String get pickupCancelled;

  /// No description provided for @cancelRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get cancelRain;

  /// No description provided for @cancelNotReady.
  ///
  /// In en, this message translates to:
  /// **'Crop is not ready'**
  String get cancelNotReady;

  /// No description provided for @cancelSoldElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Sold to somebody else'**
  String get cancelSoldElsewhere;

  /// No description provided for @cancelNoTruck.
  ///
  /// In en, this message translates to:
  /// **'No truck'**
  String get cancelNoTruck;

  /// No description provided for @sendSlip.
  ///
  /// In en, this message translates to:
  /// **'Send slip'**
  String get sendSlip;

  /// No description provided for @slipMessage.
  ///
  /// In en, this message translates to:
  /// **'Shine Gold weighing slip {number}\n{farmer}, {crop}\nWeight paid for: {kg} kg\nGrade {grade}, {rate} for 1 kg\nYou get: {amount}'**
  String slipMessage(String number, String farmer, String crop, String kg,
      String grade, String rate, String amount);

  /// No description provided for @pickupNotFound.
  ///
  /// In en, this message translates to:
  /// **'This pickup is not here any more'**
  String get pickupNotFound;

  /// No description provided for @onItsWay.
  ///
  /// In en, this message translates to:
  /// **'On its way to the store'**
  String get onItsWay;

  /// No description provided for @waitingForMoney.
  ///
  /// In en, this message translates to:
  /// **'At the store, waiting for payment'**
  String get waitingForMoney;

  /// No description provided for @pickupOnDay.
  ///
  /// In en, this message translates to:
  /// **'Pickup: {day}'**
  String pickupOnDay(String day);

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @weCollect.
  ///
  /// In en, this message translates to:
  /// **'We collect your crop'**
  String get weCollect;

  /// No description provided for @weighingSlips.
  ///
  /// In en, this message translates to:
  /// **'Weighing slips'**
  String get weighingSlips;

  /// No description provided for @youGet.
  ///
  /// In en, this message translates to:
  /// **'You get'**
  String get youGet;

  /// No description provided for @weighingRefused.
  ///
  /// In en, this message translates to:
  /// **'The server did not take this weighing: {reason} The crates are kept. Check them and send again.'**
  String weighingRefused(String reason);

  /// No description provided for @weighingRefusedTag.
  ///
  /// In en, this message translates to:
  /// **'Not accepted'**
  String get weighingRefusedTag;

  /// No description provided for @shineGoldWillPayYou.
  ///
  /// In en, this message translates to:
  /// **'Coming to you'**
  String get shineGoldWillPayYou;

  /// No description provided for @storeTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders and payments'**
  String get storeTitle;

  /// No description provided for @storeLine.
  ///
  /// In en, this message translates to:
  /// **'Sell to farmers, check their money'**
  String get storeLine;

  /// No description provided for @storeNotOn.
  ///
  /// In en, this message translates to:
  /// **'Orders are not switched on yet'**
  String get storeNotOn;

  /// No description provided for @ordersToDeliver.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Everything is delivered} one{1 order to deliver} other{{count} orders to deliver}}'**
  String ordersToDeliver(int count);

  /// No description provided for @paymentsToCheck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No payments to check} one{1 payment to check} other{{count} payments to check}}'**
  String paymentsToCheck(int count);

  /// No description provided for @newOrder.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get newOrder;

  /// No description provided for @farmersOwe.
  ///
  /// In en, this message translates to:
  /// **'Farmers still owe'**
  String get farmersOwe;

  /// No description provided for @soldThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Sold this month'**
  String get soldThisMonth;

  /// No description provided for @toDeliver.
  ///
  /// In en, this message translates to:
  /// **'To deliver'**
  String get toDeliver;

  /// No description provided for @soldEachWeek.
  ///
  /// In en, this message translates to:
  /// **'Sold each week'**
  String get soldEachWeek;

  /// No description provided for @mostSold.
  ///
  /// In en, this message translates to:
  /// **'What sells most'**
  String get mostSold;

  /// No description provided for @productsAndPrices.
  ///
  /// In en, this message translates to:
  /// **'Products and prices'**
  String get productsAndPrices;

  /// No description provided for @productsLine.
  ///
  /// In en, this message translates to:
  /// **'What farmers can buy'**
  String get productsLine;

  /// No description provided for @paymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get paymentsTitle;

  /// No description provided for @paymentsLine.
  ///
  /// In en, this message translates to:
  /// **'Money that came in from farmers'**
  String get paymentsLine;

  /// No description provided for @noStaffOrdersHelp.
  ///
  /// In en, this message translates to:
  /// **'Write down what a farmer wants. The bill adds itself up.'**
  String get noStaffOrdersHelp;

  /// No description provided for @whatTheyNeed.
  ///
  /// In en, this message translates to:
  /// **'What do they need?'**
  String get whatTheyNeed;

  /// No description provided for @discountInput.
  ///
  /// In en, this message translates to:
  /// **'Discount in rupees (optional)'**
  String get discountInput;

  /// No description provided for @discountTooBig.
  ///
  /// In en, this message translates to:
  /// **'The discount is more than the order'**
  String get discountTooBig;

  /// No description provided for @usePoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Use 1 point} other{Use {count} points}}'**
  String usePoints(int count);

  /// No description provided for @amountOff.
  ///
  /// In en, this message translates to:
  /// **'{amount} off this order'**
  String amountOff(String amount);

  /// No description provided for @stillOwes.
  ///
  /// In en, this message translates to:
  /// **'{name} still owes {amount}'**
  String stillOwes(String name, String amount);

  /// No description provided for @placeOrder.
  ///
  /// In en, this message translates to:
  /// **'Place the order'**
  String get placeOrder;

  /// No description provided for @addProductsFirst.
  ///
  /// In en, this message translates to:
  /// **'Add at least one product'**
  String get addProductsFirst;

  /// No description provided for @orderSaved.
  ///
  /// In en, this message translates to:
  /// **'Order {number} is placed'**
  String orderSaved(String number);

  /// No description provided for @officeAddsProducts.
  ///
  /// In en, this message translates to:
  /// **'The office adds the products first.'**
  String get officeAddsProducts;

  /// No description provided for @markDelivered.
  ///
  /// In en, this message translates to:
  /// **'It is delivered'**
  String get markDelivered;

  /// No description provided for @orderIsDelivered.
  ///
  /// In en, this message translates to:
  /// **'Order {number} is delivered'**
  String orderIsDelivered(String number);

  /// No description provided for @cancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order'**
  String get cancelOrder;

  /// No description provided for @cancelOrderHelp.
  ///
  /// In en, this message translates to:
  /// **'A cancelled order stays cancelled. Points the farmer used go back to them.'**
  String get cancelOrderHelp;

  /// No description provided for @orderIsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order {number} is cancelled'**
  String orderIsCancelled(String number);

  /// No description provided for @writtenByName.
  ///
  /// In en, this message translates to:
  /// **'Written down by {name}'**
  String writtenByName(String name);

  /// No description provided for @recordPayment.
  ///
  /// In en, this message translates to:
  /// **'Write down a payment'**
  String get recordPayment;

  /// No description provided for @toCheck.
  ///
  /// In en, this message translates to:
  /// **'To check'**
  String get toCheck;

  /// No description provided for @receivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get receivedLabel;

  /// No description provided for @notReceivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Not received'**
  String get notReceivedLabel;

  /// No description provided for @howPaid.
  ///
  /// In en, this message translates to:
  /// **'How was it paid?'**
  String get howPaid;

  /// No description provided for @methodBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get methodBank;

  /// No description provided for @methodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get methodCash;

  /// No description provided for @methodOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get methodOnline;

  /// No description provided for @receiptPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of the receipt'**
  String get receiptPhoto;

  /// No description provided for @receiptPhotoHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional. It helps the office find the money.'**
  String get receiptPhotoHelp;

  /// No description provided for @paymentWritten.
  ///
  /// In en, this message translates to:
  /// **'Saved. The office checks it now.'**
  String get paymentWritten;

  /// No description provided for @didMoneyArrive.
  ///
  /// In en, this message translates to:
  /// **'Did this money arrive?'**
  String get didMoneyArrive;

  /// No description provided for @lookInBank.
  ///
  /// In en, this message translates to:
  /// **'Look for it in the bank statement before you answer.'**
  String get lookInBank;

  /// No description provided for @moneyArrived.
  ///
  /// In en, this message translates to:
  /// **'Yes, it arrived'**
  String get moneyArrived;

  /// No description provided for @moneyNotArrived.
  ///
  /// In en, this message translates to:
  /// **'No, not received'**
  String get moneyNotArrived;

  /// No description provided for @notYourOwn.
  ///
  /// In en, this message translates to:
  /// **'You wrote this down, so somebody else has to check it.'**
  String get notYourOwn;

  /// No description provided for @copyNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy the number'**
  String get copyNumber;

  /// No description provided for @numberCopied.
  ///
  /// In en, this message translates to:
  /// **'Number copied'**
  String get numberCopied;

  /// No description provided for @whyNotReceived.
  ///
  /// In en, this message translates to:
  /// **'Why not?'**
  String get whyNotReceived;

  /// No description provided for @whyNotReceivedHelp.
  ///
  /// In en, this message translates to:
  /// **'The payment is then not counted for the farmer.'**
  String get whyNotReceivedHelp;

  /// No description provided for @reasonNotInBank.
  ///
  /// In en, this message translates to:
  /// **'Not in the bank statement'**
  String get reasonNotInBank;

  /// No description provided for @reasonWrongAmount.
  ///
  /// In en, this message translates to:
  /// **'A different amount came'**
  String get reasonWrongAmount;

  /// No description provided for @reasonTwice.
  ///
  /// In en, this message translates to:
  /// **'Written down twice'**
  String get reasonTwice;

  /// No description provided for @markedNotReceived.
  ///
  /// In en, this message translates to:
  /// **'Marked as not received'**
  String get markedNotReceived;

  /// No description provided for @noPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet'**
  String get noPayments;

  /// No description provided for @noPaymentsHelp.
  ///
  /// In en, this message translates to:
  /// **'Money that farmers send shows here.'**
  String get noPaymentsHelp;

  /// No description provided for @enterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get enterAmount;

  /// No description provided for @receivedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Received this month'**
  String get receivedThisMonth;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add a product'**
  String get addProduct;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Name of the product'**
  String get productName;

  /// No description provided for @enterProductName.
  ///
  /// In en, this message translates to:
  /// **'Enter the name'**
  String get enterProductName;

  /// No description provided for @packInput.
  ///
  /// In en, this message translates to:
  /// **'Pack size, as printed on it'**
  String get packInput;

  /// No description provided for @packHint.
  ///
  /// In en, this message translates to:
  /// **'1 litre, 50 kg bag'**
  String get packHint;

  /// No description provided for @enterPack.
  ///
  /// In en, this message translates to:
  /// **'Enter the pack size'**
  String get enterPack;

  /// No description provided for @priceInput.
  ///
  /// In en, this message translates to:
  /// **'Price in rupees'**
  String get priceInput;

  /// No description provided for @inStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStock;

  /// No description provided for @inStockHelp.
  ///
  /// In en, this message translates to:
  /// **'Farmers can order it now'**
  String get inStockHelp;

  /// No description provided for @optionalField.
  ///
  /// In en, this message translates to:
  /// **'{label} (optional)'**
  String optionalField(String label);

  /// No description provided for @savedName.
  ///
  /// In en, this message translates to:
  /// **'{name} saved'**
  String savedName(String name);

  /// No description provided for @takeOutOfShop.
  ///
  /// In en, this message translates to:
  /// **'Take out of the shop'**
  String get takeOutOfShop;

  /// No description provided for @outOfShop.
  ///
  /// In en, this message translates to:
  /// **'{name} is out of the shop'**
  String outOfShop(String name);

  /// No description provided for @notSavedBecause.
  ///
  /// In en, this message translates to:
  /// **'Not saved. {reason}'**
  String notSavedBecause(String reason);

  /// No description provided for @buybackLabel.
  ///
  /// In en, this message translates to:
  /// **'Buyback'**
  String get buybackLabel;

  /// No description provided for @farmerEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get farmerEarned;

  /// No description provided for @farmerWasPaid.
  ///
  /// In en, this message translates to:
  /// **'Already paid'**
  String get farmerWasPaid;

  /// No description provided for @soldByFarmer.
  ///
  /// In en, this message translates to:
  /// **'What they sold'**
  String get soldByFarmer;

  /// No description provided for @paidToFarmer.
  ///
  /// In en, this message translates to:
  /// **'Paid to the farmer'**
  String get paidToFarmer;

  /// No description provided for @addSale.
  ///
  /// In en, this message translates to:
  /// **'Write down a sale'**
  String get addSale;

  /// No description provided for @saleSaved.
  ///
  /// In en, this message translates to:
  /// **'Sale saved'**
  String get saleSaved;

  /// No description provided for @noStaffSalesHelp.
  ///
  /// In en, this message translates to:
  /// **'Write down what the farmer sells to Shine Gold.'**
  String get noStaffSalesHelp;

  /// No description provided for @priceForKg.
  ///
  /// In en, this message translates to:
  /// **'Price for 1 kg'**
  String get priceForKg;

  /// No description provided for @priceForKgHelp.
  ///
  /// In en, this message translates to:
  /// **'For every sale written down from now on.'**
  String get priceForKgHelp;

  /// No description provided for @noPriceYet.
  ///
  /// In en, this message translates to:
  /// **'There is no price for a kg yet. The office sets it first.'**
  String get noPriceYet;

  /// No description provided for @payFarmer.
  ///
  /// In en, this message translates to:
  /// **'Pay the farmer'**
  String get payFarmer;

  /// No description provided for @chooseSales.
  ///
  /// In en, this message translates to:
  /// **'Choose the sales this money is for'**
  String get chooseSales;

  /// No description provided for @weightKg.
  ///
  /// In en, this message translates to:
  /// **'Weight, kg'**
  String get weightKg;

  /// No description provided for @shopAndMoney.
  ///
  /// In en, this message translates to:
  /// **'Shop and money'**
  String get shopAndMoney;

  /// No description provided for @paymentShort.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentShort;

  /// No description provided for @testReport.
  ///
  /// In en, this message translates to:
  /// **'Test report'**
  String get testReport;

  /// No description provided for @addReport.
  ///
  /// In en, this message translates to:
  /// **'Add a test report'**
  String get addReport;

  /// No description provided for @whatWasTested.
  ///
  /// In en, this message translates to:
  /// **'What was tested?'**
  String get whatWasTested;

  /// No description provided for @soil.
  ///
  /// In en, this message translates to:
  /// **'Soil'**
  String get soil;

  /// No description provided for @water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get water;

  /// No description provided for @dayOfTest.
  ///
  /// In en, this message translates to:
  /// **'Day of the test'**
  String get dayOfTest;

  /// No description provided for @reportNote.
  ///
  /// In en, this message translates to:
  /// **'What should the farmer do?'**
  String get reportNote;

  /// No description provided for @reportNoteHint.
  ///
  /// In en, this message translates to:
  /// **'In plain words. The farmer sees it in large letters.'**
  String get reportNoteHint;

  /// No description provided for @photosOfReport.
  ///
  /// In en, this message translates to:
  /// **'Photos of the report'**
  String get photosOfReport;

  /// No description provided for @reportNeeds.
  ///
  /// In en, this message translates to:
  /// **'Add a photo, or write what to do'**
  String get reportNeeds;

  /// No description provided for @sendReport.
  ///
  /// In en, this message translates to:
  /// **'Send to the farmer'**
  String get sendReport;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'The farmer can see it now'**
  String get reportSent;

  /// No description provided for @mediaLine.
  ///
  /// In en, this message translates to:
  /// **'What every farmer sees'**
  String get mediaLine;

  /// No description provided for @noMediaStaffHelp.
  ///
  /// In en, this message translates to:
  /// **'Show farmers a good farm, or how to do something.'**
  String get noMediaStaffHelp;

  /// No description provided for @addMedia.
  ///
  /// In en, this message translates to:
  /// **'Add a photo or video'**
  String get addMedia;

  /// No description provided for @youtubeVideo.
  ///
  /// In en, this message translates to:
  /// **'YouTube video'**
  String get youtubeVideo;

  /// No description provided for @videoLink.
  ///
  /// In en, this message translates to:
  /// **'YouTube address'**
  String get videoLink;

  /// No description provided for @enterVideoLink.
  ///
  /// In en, this message translates to:
  /// **'Paste the address of a YouTube video'**
  String get enterVideoLink;

  /// No description provided for @titleInput.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleInput;

  /// No description provided for @choosePhotoFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get choosePhotoFirst;

  /// No description provided for @showToFarmers.
  ///
  /// In en, this message translates to:
  /// **'Show to farmers'**
  String get showToFarmers;

  /// No description provided for @farmersSeeIt.
  ///
  /// In en, this message translates to:
  /// **'Farmers can see it now'**
  String get farmersSeeIt;

  /// No description provided for @takeAway.
  ///
  /// In en, this message translates to:
  /// **'Take it away'**
  String get takeAway;

  /// No description provided for @takeAwayHelp.
  ///
  /// In en, this message translates to:
  /// **'Farmers no longer see it. It cannot be brought back.'**
  String get takeAwayHelp;

  /// No description provided for @takenAway.
  ///
  /// In en, this message translates to:
  /// **'Farmers no longer see it'**
  String get takenAway;

  /// No description provided for @packsInOrder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 pack} other{{count} packs}}'**
  String packsInOrder(int count);

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @newThisWeek.
  ///
  /// In en, this message translates to:
  /// **'+{count} this week'**
  String newThisWeek(int count);

  /// No description provided for @recordingPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get recordingPaused;

  /// No description provided for @recordingPausedWhy.
  ///
  /// In en, this message translates to:
  /// **'The phone stopped it for a moment, such as for a call. Nothing is lost.'**
  String get recordingPausedWhy;

  /// No description provided for @continueRecording.
  ///
  /// In en, this message translates to:
  /// **'Continue recording'**
  String get continueRecording;

  /// No description provided for @locationIsOff.
  ///
  /// In en, this message translates to:
  /// **'Location is off on this phone.'**
  String get locationIsOff;

  /// No description provided for @locationNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'The app may not use your location.'**
  String get locationNotAllowed;

  /// No description provided for @locationNotFound.
  ///
  /// In en, this message translates to:
  /// **'The phone could not find where you are.'**
  String get locationNotFound;

  /// No description provided for @photoOf.
  ///
  /// In en, this message translates to:
  /// **'Photo of {name}'**
  String photoOf(String name);

  /// No description provided for @searchInFarms.
  ///
  /// In en, this message translates to:
  /// **'Search in farms'**
  String get searchInFarms;

  /// No description provided for @searchInTeam.
  ///
  /// In en, this message translates to:
  /// **'Search in team'**
  String get searchInTeam;

  /// No description provided for @searchInHarvests.
  ///
  /// In en, this message translates to:
  /// **'Search in harvests'**
  String get searchInHarvests;

  /// No description provided for @searchInVisits.
  ///
  /// In en, this message translates to:
  /// **'Search in visits'**
  String get searchInVisits;

  /// No description provided for @searchWholeAppFor.
  ///
  /// In en, this message translates to:
  /// **'Search the whole app for “{query}”'**
  String searchWholeAppFor(String query);

  /// No description provided for @searchEverythingHintNoTeam.
  ///
  /// In en, this message translates to:
  /// **'Farm, farmer, crop or phone'**
  String get searchEverythingHintNoTeam;

  /// No description provided for @farmSizeAcres.
  ///
  /// In en, this message translates to:
  /// **'Farm size in acres'**
  String get farmSizeAcres;

  /// No description provided for @anySize.
  ///
  /// In en, this message translates to:
  /// **'Any size'**
  String get anySize;

  /// No description provided for @acresUnder.
  ///
  /// In en, this message translates to:
  /// **'Under {acres}'**
  String acresUnder(int acres);

  /// No description provided for @acresOver.
  ///
  /// In en, this message translates to:
  /// **'Over {acres}'**
  String acresOver(int acres);

  /// No description provided for @distanceFromYou.
  ///
  /// In en, this message translates to:
  /// **'Distance from you'**
  String get distanceFromYou;

  /// No description provided for @anyDistance.
  ///
  /// In en, this message translates to:
  /// **'Any distance'**
  String get anyDistance;

  /// No description provided for @withinKm.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String withinKm(String km);

  /// No description provided for @showFarmsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No farm fits} =1{Show 1 farm} other{Show {count} farms}}'**
  String showFarmsCount(int count);

  /// No description provided for @filtersOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Filters, 1 on} other{Filters, {count} on}}'**
  String filtersOn(int count);

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @leadBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String leadBy(String name);

  /// No description provided for @leadByYou.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get leadByYou;

  /// No description provided for @leadWhoAdded.
  ///
  /// In en, this message translates to:
  /// **'Who added it'**
  String get leadWhoAdded;

  /// No description provided for @leadsOfEverybody.
  ///
  /// In en, this message translates to:
  /// **'Everybody'**
  String get leadsOfEverybody;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @leadsOfTeamLine.
  ///
  /// In en, this message translates to:
  /// **'Farmers your team has spoken to'**
  String get leadsOfTeamLine;

  /// No description provided for @leadsNotOn.
  ///
  /// In en, this message translates to:
  /// **'Leads for admins are not switched on yet'**
  String get leadsNotOn;

  /// No description provided for @addSomething.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addSomething;

  /// No description provided for @plusFarmLine.
  ///
  /// In en, this message translates to:
  /// **'Owner, land and place on the map'**
  String get plusFarmLine;

  /// No description provided for @plusExecutiveLine.
  ///
  /// In en, this message translates to:
  /// **'Name, ID and first password'**
  String get plusExecutiveLine;

  /// No description provided for @plusLeadLine.
  ///
  /// In en, this message translates to:
  /// **'A farmer you spoke to'**
  String get plusLeadLine;

  /// No description provided for @plusOrderLine.
  ///
  /// In en, this message translates to:
  /// **'Sell products to a farmer'**
  String get plusOrderLine;

  /// No description provided for @plusPickupLine.
  ///
  /// In en, this message translates to:
  /// **'Day, crates and truck'**
  String get plusPickupLine;

  /// No description provided for @plusVisitLine.
  ///
  /// In en, this message translates to:
  /// **'Choose the farm'**
  String get plusVisitLine;

  /// No description provided for @yourAccount.
  ///
  /// In en, this message translates to:
  /// **'Your account and more'**
  String get yourAccount;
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
      <String>['en', 'kn', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'kn':
      return AppLocalizationsKn();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
