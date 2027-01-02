// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Shine Gold';

  @override
  String get language => 'Language';

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get changeLanguageLaterHint =>
      'You can change this later from your profile.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get changeLanguage => 'Change language';

  @override
  String get changeLanguageSubtitle => 'English, Telugu, or Kannada';

  @override
  String get english => 'English';

  @override
  String get telugu => 'తెలుగు';

  @override
  String get kannada => 'ಕನ್ನಡ';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get saving => 'Saving…';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get done => 'Done';

  @override
  String get ok => 'OK';

  @override
  String get retry => 'Retry';

  @override
  String get refresh => 'Refresh';

  @override
  String get loading => 'Loading…';

  @override
  String get search => 'Search';

  @override
  String get filter => 'Filter';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get submit => 'Submit';

  @override
  String get no => 'No';

  @override
  String get logout => 'Log out';

  @override
  String get logoutSubtitle => 'Sign out of Shine Gold';

  @override
  String get profile => 'Profile';

  @override
  String get settings => 'Settings';

  @override
  String get navHome => 'Home';

  @override
  String get navFarms => 'Farms';

  @override
  String get navVisits => 'Visits';

  @override
  String get navOnboard => 'Onboard';

  @override
  String get navProfile => 'Profile';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navTeam => 'Team';

  @override
  String get navHarvests => 'Harvests';

  @override
  String get navMore => 'More';

  @override
  String get signIn => 'Sign in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get useEmployeeCredentials =>
      'Use the employee ID your office gave you.';

  @override
  String get employeeId => 'Employee ID';

  @override
  String get employeeIdHint => 'EXEC001';

  @override
  String get enterEmployeeId => 'Enter your employee ID';

  @override
  String get password => 'Password';

  @override
  String get enterPassword => 'Enter your password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get invalidCredentials =>
      'This employee ID and password do not match. Check both and try again.';

  @override
  String get demoCredentials => 'Demo: EXEC001 or ADMIN001 · ChangeMe123!';

  @override
  String get forgotPasswordTitle => 'Forgot password';

  @override
  String get moreOptions => 'More';

  @override
  String get nearbyFarms => 'Farms near you';

  @override
  String get farmers => 'Farmers';

  @override
  String get farmersSubtitle => 'Everyone whose farm is with Shine Gold';

  @override
  String get passwordResets => 'New passwords';

  @override
  String get passwordResetsSubtitle => 'Executives who forgot their password';

  @override
  String get profileSubtitle => 'Your admin account details';

  @override
  String get fieldExecutive => 'Field executive';

  @override
  String get superAdmin => 'Super Admin';

  @override
  String get farmsVisited => 'Farms visited';

  @override
  String get onboarded => 'Farms onboarded';

  @override
  String get homeLocationUpdated => 'Home location saved';

  @override
  String get passwordUpdated => 'Password changed';

  @override
  String get mobile => 'Mobile';

  @override
  String get address => 'Address';

  @override
  String get usedForNearbyFarms => 'Used to find farms near you';

  @override
  String get notSetNearbyFarms => 'Not set. Needed to find farms near you.';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmNewPassword => 'New password again';

  @override
  String get updatePassword => 'Save password';

  @override
  String get refreshStatus => 'Check again';

  @override
  String get refreshing => 'Refreshing…';

  @override
  String get currentLocation => 'Current location';

  @override
  String get locating => 'Locating…';

  @override
  String get fetchCurrentLocation => 'Use where I am now';

  @override
  String get saveLocation => 'Save location';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get farms => 'Farms';

  @override
  String get team => 'Team';

  @override
  String get harvests => 'Harvests';

  @override
  String get executives => 'Executives';

  @override
  String get totalFarms => 'Total farms';

  @override
  String get totalAcres => 'Total acres';

  @override
  String withinKmRadius(String km) {
    return 'Within $km km';
  }

  @override
  String get noFarmsFound => 'No farms found';

  @override
  String get farmDetails => 'Farm details';

  @override
  String get farmer => 'Farmer';

  @override
  String get location => 'Location';

  @override
  String get acres => 'Acres';

  @override
  String get plants => 'Plants';

  @override
  String get plantCount => 'Plant count';

  @override
  String get aadhar => 'Aadhar';

  @override
  String get showAadhar => 'Show Aadhar number';

  @override
  String get hideAadhar => 'Hide Aadhar number';

  @override
  String get call => 'Call';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get startVisit => 'Start visit';

  @override
  String get visitReport => 'Visit report';

  @override
  String get sharePdf => 'Share PDF';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get status => 'Status';

  @override
  String distance(String km) {
    return '$km km';
  }

  @override
  String get sortNearby => 'Nearby first';

  @override
  String get sortName => 'Name A–Z';

  @override
  String get sortFarthest => 'Farthest first';

  @override
  String get myVisits => 'My visits';

  @override
  String get noVisitsYet => 'No visits yet';

  @override
  String get visitInProgress => 'In progress';

  @override
  String get visitCompleted => 'Completed';

  @override
  String harvestReminderScheduled(int count) {
    return '$count harvest reminder scheduled';
  }

  @override
  String harvestRemindersScheduled(int count) {
    return '$count harvest reminders scheduled';
  }

  @override
  String get onboardFarm => 'Onboard farm';

  @override
  String get farmerName => 'Farmer name';

  @override
  String get farmName => 'Farm name';

  @override
  String get state => 'State';

  @override
  String get pincode => 'PIN code';

  @override
  String get interactions => 'Leads';

  @override
  String get noInteractions => 'No leads yet';

  @override
  String get saveInteraction => 'Save lead';

  @override
  String get farmInvitations => 'Farm invitations';

  @override
  String get accept => 'Accept';

  @override
  String get passwordResetRequests => 'Password reset requests';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get approved => 'Approved';

  @override
  String get rejected => 'Rejected';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get photo => 'Photo';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get recordAudio => 'Record audio';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get notes => 'Notes';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get name => 'Name';

  @override
  String get phone => 'Phone';

  @override
  String get role => 'Role';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get details => 'Details';

  @override
  String get history => 'History';

  @override
  String get actions => 'Actions';

  @override
  String get offline => 'Offline';

  @override
  String get online => 'Online';

  @override
  String get syncNow => 'Sync now';

  @override
  String get pendingSync => 'Pending sync';

  @override
  String get updatedJustNow => 'Updated just now';

  @override
  String updatedMinutesAgo(int count) {
    return 'Updated $count min ago';
  }

  @override
  String updatedHoursAgo(int count) {
    return 'Updated $count h ago';
  }

  @override
  String updatedOn(String date) {
    return 'Updated $date';
  }

  @override
  String nextVisitInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Next visit in $count days',
      one: 'Next visit tomorrow',
    );
    return '$_temp0';
  }

  @override
  String get syncSynced => 'Synced';

  @override
  String get syncFailed => 'Not synced';

  @override
  String get healthHealthy => 'Healthy';

  @override
  String get healthNeedsWater => 'Needs water';

  @override
  String get healthNeedsAttention => 'Needs attention';

  @override
  String get healthCritical => 'Critical';

  @override
  String get healthUrgentVisit => 'Visit urgently';

  @override
  String get filterRecentlyVisited => 'Recently visited';

  @override
  String get interactionReady => 'Ready to onboard';

  @override
  String get interactionTakingTime => 'Needs time';

  @override
  String get interactionUncertain => 'Not sure yet';

  @override
  String get harvestUpcoming => 'Upcoming';

  @override
  String acresLabel(String value) {
    return '$value acres';
  }

  @override
  String kmAway(String km) {
    return '$km km away';
  }

  @override
  String get seeAll => 'See all';

  @override
  String get account => 'Account';

  @override
  String get notifications => 'Notifications';

  @override
  String get homeLocation => 'Home location';

  @override
  String get changePassword => 'Change password';

  @override
  String get passwordsDoNotMatch => 'The two passwords are not the same';

  @override
  String get passwordTooShort => 'Use at least 6 characters';

  @override
  String get nearbyFarmsWithinKm => 'Farms within 25 km while travelling';

  @override
  String get contactDetails => 'Your details';

  @override
  String get adminApprovesPassword => 'The admin approves it';

  @override
  String get waitingAdminApproval =>
      'Your request is sent. You can close the app and come back here once the admin has approved it.';

  @override
  String get sending => 'Sending…';

  @override
  String get requestPasswordReset => 'Ask for a new password';

  @override
  String get updateHomeLocation => 'Update home location';

  @override
  String get couldNotGetLocation =>
      'Could not find where you are. Turn on location, or search for the place.';

  @override
  String get syncHarvestReminders => 'Harvest reminders';

  @override
  String get syncing => 'Syncing…';

  @override
  String get couldNotSyncReminders =>
      'Could not get the reminders. Check your signal and try again.';

  @override
  String harvestRemindersScheduledTest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Test sent. $count reminders are set.',
      one: 'Test sent. 1 reminder is set.',
      zero: 'Test sent. No harvests in the next 90 days.',
    );
    return '$_temp0';
  }

  @override
  String get checkingSession => 'Opening your account…';

  @override
  String get stillConnecting => 'The signal is weak. This can take a minute.';

  @override
  String get forgotYourPassword =>
      'Whose password is it? Your admin has to approve the change.';

  @override
  String get change => 'Change';

  @override
  String get adminNotApprovedYet =>
      'Not approved yet. Call your admin if it is urgent.';

  @override
  String get requestPasswordResetButton => 'Ask the admin';

  @override
  String get passwordUpdatedSignIn =>
      'Password changed. Sign in with the new one.';

  @override
  String get operations => 'Operations';

  @override
  String get fieldTeam => 'Field team';

  @override
  String get createFarm => 'Create farm';

  @override
  String get addExecutive => 'Add executive';

  @override
  String get createExecutive => 'Create executive';

  @override
  String get fullName => 'Full name';

  @override
  String get fullNameRequired => 'Full name is required';

  @override
  String get mobileNumber => 'Mobile number';

  @override
  String get tenDigitMobile => '10-digit mobile';

  @override
  String get mobileNumberRequired => 'Mobile number is required';

  @override
  String get enterValidMobileNumber => 'Enter a valid 10-digit mobile number';

  @override
  String get addressRequired => 'Address is required';

  @override
  String get enterFullerAddress =>
      'Enter a fuller address (street / area / city)';

  @override
  String get includeLocalityCity => 'Include locality and city';

  @override
  String get pinCodeRequired => 'PIN code is required';

  @override
  String get enterValid6DigitPin => 'Enter a valid 6-digit PIN';

  @override
  String get enterValidIndianPin => 'Enter a valid Indian PIN code';

  @override
  String get atLeast6Characters => 'At least 6 characters';

  @override
  String get passwordRequired => 'Password is required';

  @override
  String get passwordMustBe6Chars => 'Password must be at least 6 characters';

  @override
  String get executiveCreated => 'Executive created successfully';

  @override
  String get searchByNameIdMobile => 'Search name, ID or mobile';

  @override
  String get noExecutives => 'No executives';

  @override
  String get noMatches => 'No matches';

  @override
  String get addFirstExecutive => 'Add your first field executive';

  @override
  String get tryDifferentSearch => 'Try a different search term';

  @override
  String get assignedFarms => 'Assigned farms';

  @override
  String get noFarmsAssigned => 'No farms assigned yet';

  @override
  String get visitHistory => 'Visit history';

  @override
  String get all => 'All';

  @override
  String get ongoing => 'Ongoing';

  @override
  String get completed => 'Completed';

  @override
  String get executiveHasNoVisits => 'This executive has no visit records';

  @override
  String get unblockExecutive => 'Unblock executive';

  @override
  String get blockExecutive => 'Block executive';

  @override
  String get total => 'Total';

  @override
  String get male => 'Male';

  @override
  String get female => 'Female';

  @override
  String get other => 'Other';

  @override
  String get notSet => 'Not set';

  @override
  String lastVisitDate(String date) {
    return 'Last visit: $date';
  }

  @override
  String get notVisitedYet => 'Not visited yet';

  @override
  String get searchFarmersFarms => 'Search farmers, farms, or location...';

  @override
  String get noFarmers => 'No farmers';

  @override
  String get onboardedFarmersAppear => 'Onboarded farmers will appear here';

  @override
  String get gender => 'Gender';

  @override
  String get age => 'Age';

  @override
  String get live => 'Live';

  @override
  String noFarmsWithinKmLocation(String km) {
    return 'No farms within $km km of your current location.';
  }

  @override
  String noFarmsClosestAway(String km, String closest) {
    return 'No farms within $km km. Closest farm is $closest km away.';
  }

  @override
  String get noFarmsNearbyTitle => 'No farms nearby';

  @override
  String get pending => 'Pending';

  @override
  String get noPendingRequests => 'No pending requests';

  @override
  String get approvePasswordResetQuestion => 'Approve password reset?';

  @override
  String superAdminId(String id) {
    return 'Super admin · $id';
  }

  @override
  String get saveMobileNumber => 'Save number';

  @override
  String get enterMobileNumber => 'Enter your mobile number';

  @override
  String get enterValidMobile => 'Enter a 10-digit mobile number';

  @override
  String get mobileNumberUpdated => 'Mobile number updated';

  @override
  String get saveAddress => 'Save address';

  @override
  String get officeAddress => 'Office address';

  @override
  String get enterYourAddress => 'Enter your address';

  @override
  String get officeAddressUpdated => 'Office address updated';

  @override
  String get chooseNewPassword => 'Choose your new password';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get recordConversations =>
      'Farmers who may join, and when to call them';

  @override
  String get farmsYouOnboarded => 'Farms you onboarded';

  @override
  String get harvest => 'Harvest';

  @override
  String assignedFarmsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count farms',
      one: '1 farm',
    );
    return '$_temp0';
  }

  @override
  String get nearbyUnassignedFarms => 'Nearby unassigned farms';

  @override
  String get filters => 'Filters';

  @override
  String get clearAll => 'Clear all';

  @override
  String get apply => 'Apply';

  @override
  String get searchFarmFarmerMobile => 'Search farm, farmer or mobile';

  @override
  String get tryAdjustingFilters => 'Try adjusting your search or filters';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String unassignedFarmsWithinKm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count farms within 70 km',
      one: '1 farm within 70 km',
    );
    return '$_temp0';
  }

  @override
  String get noNearbyInvitations => 'No farms waiting nearby';

  @override
  String get unassignedFarmsDescription =>
      'Unassigned farms within 70 km of your home location will appear here. Set your home location in Profile if needed.';

  @override
  String get acceptAssignment => 'Accept farm';

  @override
  String get setHarvestDate => 'Set harvest date';

  @override
  String get type => 'Type';

  @override
  String get updateHarvestDate => 'Update harvest date';

  @override
  String get mapLabel => 'Map';

  @override
  String get noVisitsRecordedYet => 'No visits recorded yet';

  @override
  String get continueVisit => 'Continue visit';

  @override
  String currentHarvestDate(String date) {
    return 'Current: $date';
  }

  @override
  String get currentNotSet => 'Current: Not set';

  @override
  String get tapToPickNewDate => 'Tap to pick a new date';

  @override
  String get reasonOptional => 'Reason (optional)';

  @override
  String get whyHarvestDateChanging => 'Why is the harvest date changing?';

  @override
  String get saveHarvestDate => 'Save harvest date';

  @override
  String get harvestDateUpdated => 'Harvest date updated';

  @override
  String get pickDifferentDateToSave =>
      'Pick a different date to save a change';

  @override
  String get farmNotFound => 'Farm not found.';

  @override
  String get noMobileNumber => 'No mobile number';

  @override
  String get assignExecutives => 'Assign executives';

  @override
  String get saveAssignment => 'Save';

  @override
  String approvedCanSetPassword(String id) {
    return 'Approved. $id can now set a new password.';
  }

  @override
  String whatsappGreeting(String name) {
    return 'Hello $name, this is Shine Gold.';
  }

  @override
  String get executivesLabel => 'Executives';

  @override
  String get farmVisit => 'Farm Visit';

  @override
  String get reportLabel => 'Report';

  @override
  String get offlineAnswersStayOnDevice =>
      'No signal. Everything is saved on this phone and goes later.';

  @override
  String get startVisitButton => 'Start visit';

  @override
  String get continueToMedia => 'Next: photos';

  @override
  String get photosAndVoice => 'Photos and voice';

  @override
  String get optionalPhotosVoice =>
      'Both are optional. Up to 5 photos and one voice note.';

  @override
  String get reviewAndSubmit => 'Next: check and send';

  @override
  String get reviewVisit => 'Check and send';

  @override
  String get voiceNote => 'Voice note';

  @override
  String get marked => 'Marked';

  @override
  String get skipped => 'Skipped';

  @override
  String get submitVisit => 'Send visit';

  @override
  String get voiceNoteAutoSaved =>
      'Voice note saved. It reached the 2:30 limit.';

  @override
  String get noInternetFarmNotCached =>
      'No signal, and this farm is not saved on the phone yet. Open the farm once when you have signal.';

  @override
  String get noInternetNoFormCached =>
      'No signal, and the visit form is not on this phone yet. Do one visit with signal first.';

  @override
  String get microphonePermissionRequired =>
      'Turn on the microphone for Shine Gold in Settings to record.';

  @override
  String get voiceSavedLocallyWillUpload =>
      'Voice note saved on this phone. It goes when you have signal.';

  @override
  String get visitSubmittedSuccessfully => 'Visit sent';

  @override
  String get visitSavedOfflineSyncLater =>
      'Visit saved on this phone. It goes when you have signal.';

  @override
  String get searchByFarmName => 'Search by farm name';

  @override
  String get ongoingLabel => 'Ongoing';

  @override
  String get completedLabel => 'Completed';

  @override
  String get yourFarmVisitsAppearHere =>
      'Open a farm and tap Start visit. Your visits are listed here.';

  @override
  String get stillOfflineSyncRetryLater =>
      'No signal yet. The visits stay on this phone and go later.';

  @override
  String get onboardAnother => 'Onboard another farm';

  @override
  String get nextFarmerDetails => 'Next: farmer';

  @override
  String get farmNameInput => 'Farm name';

  @override
  String get editFarmBoundary => 'Edit farm boundary';

  @override
  String get markFarmBoundaryOnMap => 'Mark the land on the map';

  @override
  String get locationAddressOptional => 'Address (optional)';

  @override
  String get locationAddressHint => 'Village, mandal, PIN code';

  @override
  String get cropInput => 'Crop';

  @override
  String get harvestTypeInput => 'Harvest type';

  @override
  String get harvestTypeBabyFruit => 'Baby fruit';

  @override
  String get harvestTypeVegetable => 'Vegetable';

  @override
  String get harvestTypeFruit => 'Fruit';

  @override
  String get harvestTypeVegetableAndFruit => 'Vegetable & Fruit';

  @override
  String get selectHarvestType => 'Choose the harvest type';

  @override
  String get harvestDateInput => 'Harvest date';

  @override
  String boundaryTooLarge(int km) {
    return 'The corners are more than $km km apart. Keep only the corners of this farm.';
  }

  @override
  String acresTooLarge(int max) {
    return 'Total acres cannot be more than $max. Check the number.';
  }

  @override
  String get selectHarvestDate => 'Choose the harvest date';

  @override
  String get totalAcresInput => 'Total acres';

  @override
  String get numberOfPlantsInput => 'Number of plants';

  @override
  String get aadharNumberInput => 'Aadhaar number';

  @override
  String get enterFarmName => 'Enter the farm name';

  @override
  String get pinFarmBoundaryMinimum3 => 'Mark at least 3 corners of the land';

  @override
  String get enterCropName => 'Enter the crop';

  @override
  String get enterNumberOfPlants => 'Enter the number of plants';

  @override
  String get enterFarmerName => 'Enter the farmer\'s name';

  @override
  String get enterValid12DigitAadhar =>
      'Enter all 12 digits of the Aadhaar number';

  @override
  String get pleaseSelectGender => 'Choose the gender';

  @override
  String get enterValidFarmerAge => 'Enter the farmer\'s age';

  @override
  String get farmCreatedSuccessfully => 'Farm added';

  @override
  String get youMustBeSignedInToOnboard =>
      'You must be signed in to onboard a farm.';

  @override
  String get recenterOnMyLocation => 'Go to where I am';

  @override
  String get searchVillageDistrict => 'Search village or town';

  @override
  String get tapMapAtEachCorner => 'Tap each corner of the land.';

  @override
  String get undoLabel => 'Undo';

  @override
  String get clearLabel => 'Clear';

  @override
  String get filterNoExecutive => 'No executive';

  @override
  String farmsUpToDate(int done, int total) {
    return '$done of $total farms visited on time';
  }

  @override
  String get seeFarmsToVisit => 'See farms to visit';

  @override
  String farmsWithoutExecutive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count farms have no executive',
      one: '1 farm has no executive',
    );
    return '$_temp0';
  }

  @override
  String get tapToAssign => 'Choose who looks after them';

  @override
  String passwordRequestsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people need a new password',
      one: '1 person needs a new password',
    );
    return '$_temp0';
  }

  @override
  String get waitingForApproval => 'Waiting for your approval';

  @override
  String get needsYou => 'Needs you';

  @override
  String get inNumbers => 'In numbers';

  @override
  String monthsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String get farmsRightNow => 'Farms right now';

  @override
  String get harvestsAhead => 'Harvests ahead';

  @override
  String get landByCrop => 'Land by crop';

  @override
  String get farmHealthNow => 'Farm health';

  @override
  String get notReported => 'Not reported';

  @override
  String get visitsEachWeek => 'Your visits each week';

  @override
  String get moneyEachMonth => 'Money each month';

  @override
  String get finishedVisits => 'Finished visits';

  @override
  String get farmsByState => 'Farms by state';

  @override
  String farmsByStateLabel(String places) {
    return 'Map of India. $places';
  }

  @override
  String get placeUnknown => 'Place not known';

  @override
  String get measuredFromHome => 'Measured from your home location';

  @override
  String get placeNotKnown => 'We do not know where you are';

  @override
  String get errorOffline =>
      'No connection to Shine Gold. Check your signal and try again.';

  @override
  String get errorSignInAgain => 'Log in again to continue.';

  @override
  String get errorServer =>
      'Shine Gold is not answering right now. Try again in a minute.';

  @override
  String get errorCheckDetails =>
      'Something in the form is not right. Check it and try again.';

  @override
  String get errorNotAllowed => 'Your account cannot do this. Ask your admin.';

  @override
  String get errorGone => 'This is no longer there. Pull down to refresh.';

  @override
  String get errorChangedMeanwhile =>
      'Someone changed this meanwhile. Pull down to refresh, then try again.';

  @override
  String get errorUnknown => 'That did not work. Try again.';

  @override
  String harvestReminderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Harvest in $count days',
      one: 'Harvest tomorrow',
      zero: 'Harvest today',
    );
    return '$_temp0';
  }

  @override
  String get reminderTestTitle => 'Harvest reminders work';

  @override
  String get reminderTestBody =>
      'A message like this comes 5 days before each harvest.';

  @override
  String get farmerNoName => 'Name not known';

  @override
  String get executivesUpdated => 'Executives updated';

  @override
  String executivesNotSaved(String reason) {
    return 'Executives not changed. $reason';
  }

  @override
  String executiveBlockedNow(String name) {
    return '$name is blocked and cannot use the app';
  }

  @override
  String executiveUnblockedNow(String name) {
    return '$name can use the app again';
  }

  @override
  String blockNotSaved(String name, String reason) {
    return 'Nothing changed for $name. $reason';
  }

  @override
  String get blockHint => 'They are signed out and cannot sign in again';

  @override
  String get unblockHint => 'They can sign in again';

  @override
  String executiveCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count executives',
      one: '1 executive',
    );
    return '$_temp0';
  }

  @override
  String farmerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count farmers',
      one: '1 farmer',
    );
    return '$_temp0';
  }

  @override
  String harvestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count harvests',
      one: '1 harvest',
    );
    return '$_temp0';
  }

  @override
  String get noHarvestThisMonth => 'No harvest this month';

  @override
  String get noHarvestThisDay => 'No harvest on this day';

  @override
  String nextHarvestOn(String date) {
    return 'Go to next harvest, $date';
  }

  @override
  String get noHarvestDatesYet => 'No harvest dates yet';

  @override
  String get harvestDatesHint =>
      'Open a farm and set its harvest date. It then shows here.';

  @override
  String get showWholeMonth => 'Show whole month';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String askedAt(String when) {
    return 'Asked: $when';
  }

  @override
  String approveResetWarning(String id, String name) {
    return 'After this, anyone who knows the ID $id can set a new password for $name. Call $name first to check that they asked.';
  }

  @override
  String resetNotApproved(String reason) {
    return 'Not approved. $reason';
  }

  @override
  String get earlierRequests => 'Earlier';

  @override
  String get passwordChangedTag => 'Password changed';

  @override
  String get noResetsHint =>
      'When an executive forgets their password and asks for a new one, it shows here.';

  @override
  String yearsOld(int count) {
    return '$count years old';
  }

  @override
  String get checkHomeOnMap =>
      'This is the place we found for that address. If it is right, tap the button again.';

  @override
  String get homeNotFound =>
      'This address was not found on the map. Choose a place from the list while typing, or add the village and district.';

  @override
  String shareIdAndPassword(String id) {
    return 'Give them the ID $id and the password you set.';
  }

  @override
  String get noFarmsYetAdmin =>
      'Create the first farm, or let an executive add one.';

  @override
  String get onboardedByThem => 'Onboarded';

  @override
  String leadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leads',
      one: '1 lead',
      zero: 'No leads',
    );
    return '$_temp0';
  }

  @override
  String get noLeadsFound => 'No leads found';

  @override
  String callPerson(String name) {
    return 'Call $name';
  }

  @override
  String get enterLandPlace => 'Enter the village or area';

  @override
  String get chooseOne => 'Choose one';

  @override
  String leadNotSaved(String reason) {
    return 'Lead not saved. $reason Your answers are kept.';
  }

  @override
  String get pageNotFound => 'This page does not exist';

  @override
  String get pageNotFoundHelp => 'The link may be old or typed wrong.';

  @override
  String get goHome => 'Go to home';

  @override
  String get shineGoldStaff => 'Shine Gold staff';

  @override
  String get farmerSignInHelp =>
      'Use the password you chose with your Shine Gold executive.';

  @override
  String get tooManyPinTries =>
      'Too many tries. Wait 15 minutes, then try again.';

  @override
  String get farmerLoginOff => 'This login is switched off. Call Shine Gold.';

  @override
  String get amountChanged =>
      'The amount you need to pay has changed. Check it and pay again.';

  @override
  String get navShop => 'Shop';

  @override
  String get navMoney => 'Money';

  @override
  String get navMyFarm => 'My farm';

  @override
  String get youNeedToPay => 'You need to pay';

  @override
  String get allPaid => 'All paid';

  @override
  String get nothingToPay => 'Nothing to pay now';

  @override
  String moneyBeingChecked(String amount) {
    return 'The office is checking $amount you sent';
  }

  @override
  String get payNow => 'Pay now';

  @override
  String paidOutOf(String paid, String total) {
    return '$paid paid out of $total';
  }

  @override
  String forKgSold(String kg) {
    return 'For $kg kg you sold';
  }

  @override
  String get yourExecutive => 'Your Shine Gold executive';

  @override
  String get shineGoldOffice => 'Shine Gold office';

  @override
  String get latestLabel => 'Latest';

  @override
  String get shopHelp => 'Order on WhatsApp. Your executive confirms it.';

  @override
  String get fertilizers => 'Fertilizers';

  @override
  String get bioPesticides => 'Bio-pesticides';

  @override
  String get otherProducts => 'Other products';

  @override
  String get notAvailableNow => 'Not available now';

  @override
  String pointsOffNextOrder(String amount) {
    return '$amount off your next order';
  }

  @override
  String get noProducts => 'No products yet';

  @override
  String get noProductsHelp => 'Products show here when Shine Gold adds them.';

  @override
  String get aboutProduct => 'What it does';

  @override
  String get howToUse => 'How to use it';

  @override
  String get howMany => 'How many?';

  @override
  String get oneLess => 'One less';

  @override
  String get oneMore => 'One more';

  @override
  String get orderOnWhatsApp => 'Order on WhatsApp';

  @override
  String get orderOnWhatsAppHelp =>
      'WhatsApp opens with your order typed. Press send, and your executive confirms it.';

  @override
  String orderMessage(
      String name, String mobile, String product, String pack, int count) {
    return 'Hello, I am $name, $mobile. I want to order $product ($pack). How many: $count.';
  }

  @override
  String get noNumberToOrder =>
      'There is no number to order on yet. Ask your executive when you meet.';

  @override
  String get ordersAndBills => 'Orders and bills';

  @override
  String get soldToShineGold => 'Sold to Shine Gold';

  @override
  String amountToCome(String amount) {
    return '$amount to come to you';
  }

  @override
  String get passbook => 'Passbook';

  @override
  String get youPaid => 'You paid';

  @override
  String get shineGoldPaidYou => 'Shine Gold paid you';

  @override
  String get paidOnline => 'Online';

  @override
  String get paidAtBank => 'Bank deposit';

  @override
  String get beingChecked => 'Being checked';

  @override
  String get notReceived => 'Not received';

  @override
  String get noPassbook => 'No payments yet';

  @override
  String get noPassbookHelp =>
      'What you pay and what Shine Gold pays you shows here.';

  @override
  String orderNumber(String number) {
    return 'Order $number';
  }

  @override
  String get noOrders => 'No orders yet';

  @override
  String get noOrdersHelp =>
      'Choose something in the shop. Your executive then adds the order.';

  @override
  String get openShop => 'Open the shop';

  @override
  String get orderPlaced => 'Ordered';

  @override
  String get orderDelivered => 'Delivered';

  @override
  String amountToPay(String amount) {
    return '$amount to pay';
  }

  @override
  String get paidLabel => 'Paid';

  @override
  String get whatYouOrdered => 'What you ordered';

  @override
  String get billLabel => 'Bill';

  @override
  String get priceOfItems => 'Price';

  @override
  String get discountLabel => 'Discount';

  @override
  String pointsUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points used',
      one: '1 point used',
    );
    return '$_temp0';
  }

  @override
  String get stillToPay => 'Still to pay';

  @override
  String get openBill => 'Open the bill';

  @override
  String get fileNotOpened =>
      'This did not open. Check your signal and try again.';

  @override
  String get notHereAnyMore => 'This is not here any more';

  @override
  String get payShineGold => 'Pay Shine Gold';

  @override
  String get howMuchToPay => 'How much do you want to pay?';

  @override
  String get payEverything => 'Everything';

  @override
  String get payAnotherAmount => 'Another amount';

  @override
  String get amountInRupees => 'Amount in rupees';

  @override
  String enterAmountAtLeast(String amount) {
    return 'Enter $amount or more';
  }

  @override
  String enterAmountAtMost(String amount) {
    return 'You only need to pay $amount. Enter that or less.';
  }

  @override
  String payAmount(String amount) {
    return 'Pay $amount';
  }

  @override
  String get payPageHelp =>
      'The Razorpay page opens. Pay there, then come back here.';

  @override
  String get waitingForPayment => 'Waiting for your payment';

  @override
  String get waitingForPaymentHelp =>
      'If you have paid, wait here a little. Do not pay again.';

  @override
  String get openPaymentPage => 'Open the payment page';

  @override
  String get paymentReceived => 'Payment received';

  @override
  String get paymentCheckedHelp =>
      'The office is checking it. Do not pay again.';

  @override
  String get paymentNotReceived => 'Payment not received';

  @override
  String get paymentNotReceivedHelp =>
      'If money left your bank, call Shine Gold before you pay again.';

  @override
  String referenceNumber(String number) {
    return 'Reference $number';
  }

  @override
  String get soldSoFar => 'Sold';

  @override
  String get youEarned => 'You earned';

  @override
  String get paidToYou => 'Paid to you';

  @override
  String get stillToCome => 'Still to come';

  @override
  String rateToday(String amount) {
    return 'Today’s rate: $amount for 1 kg';
  }

  @override
  String kgAt(String kg, String amount) {
    return '$kg kg at $amount';
  }

  @override
  String kgAmount(String kg) {
    return '$kg kg';
  }

  @override
  String get whatYouSold => 'What you sold';

  @override
  String get noSales => 'Nothing sold yet';

  @override
  String get noSalesHelp =>
      'When Shine Gold buys your crop, the weight and the money show here.';

  @override
  String get pointsLabel => 'Points';

  @override
  String pointsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String get referralHelp =>
      'Tell another farmer about Shine Gold. When they join with your mobile number, points come to you.';

  @override
  String farmerJoined(String name) {
    return '$name joined';
  }

  @override
  String get aFarmerJoined => 'A farmer joined';

  @override
  String get usedOnOrder => 'Used on an order';

  @override
  String get changedByOffice => 'Changed by the office';

  @override
  String get soilReport => 'Soil report';

  @override
  String get waterReport => 'Water report';

  @override
  String get soilAndWaterReports => 'Soil and water reports';

  @override
  String get noReports => 'No reports yet';

  @override
  String get noReportsHelp =>
      'Your executive adds soil and water test results here.';

  @override
  String get whatItMeans => 'What it means';

  @override
  String get openReport => 'Open the report';

  @override
  String get harvestDateNotSet => 'Harvest date not set yet';

  @override
  String get noFarmHere => 'Your farm is not here yet';

  @override
  String get noFarmHereHelp => 'Ask your executive to add it.';

  @override
  String get photosAndVideos => 'Photos and videos';

  @override
  String get photosAndVideosHelp => 'Other farms, and how to do things';

  @override
  String get playVideo => 'Play video';

  @override
  String get videosLabel => 'Videos';

  @override
  String get noMedia => 'No photos or videos yet';

  @override
  String get noMediaHelp => 'Shine Gold adds farm photos and videos here.';

  @override
  String get farmerAppLogin => 'Farmer app login';

  @override
  String farmerAppLoginHelp(String mobile) {
    return 'Choose a password with the farmer. They sign in with $mobile and this password.';
  }

  @override
  String get farmerAppLoginLine => 'Give a login, or set a new password';

  @override
  String farmerCanSignIn(String name) {
    return '$name can sign in now';
  }

  @override
  String get languageLabel => 'Language';

  @override
  String get appSettings => 'App';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get testRemindersHelp => 'Send a test to this phone';

  @override
  String get choosePlaceFromList =>
      'Search for the place and choose it from the list';

  @override
  String get logoutQuestion => 'Log out of this phone?';

  @override
  String get logoutNeedsSignal =>
      'To sign in again you need signal and your password.';

  @override
  String visitsOnlyOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count visits are only on this phone and not sent yet. Get signal and let them send before you log out.',
      one:
          '1 visit is only on this phone and not sent yet. Get signal and let it send before you log out.',
    );
    return '$_temp0';
  }

  @override
  String get landStep => 'Land';

  @override
  String get nextCrop => 'Next: crop';

  @override
  String get saveFarm => 'Save farm';

  @override
  String cornersMarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corners marked',
      one: '1 corner marked',
    );
    return '$_temp0';
  }

  @override
  String markMoreCorners(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mark $count more corners',
      one: 'Mark 1 more corner',
    );
    return '$_temp0';
  }

  @override
  String cornerNumber(int number) {
    return 'Corner $number';
  }

  @override
  String get dragCornerToMove => 'Drag a corner to move it.';

  @override
  String get addressFromMap =>
      'Filled in from the map. Change it if it is wrong.';

  @override
  String get keptYourAnswers => 'We kept what you filled in earlier.';

  @override
  String get startAgain => 'Start again';

  @override
  String get formCleared => 'Form cleared';

  @override
  String farmNotSaved(String reason) {
    return 'The farm is not saved yet. $reason';
  }

  @override
  String farmAdded(String farm) {
    return '$farm is added';
  }

  @override
  String get couldNotFindYou =>
      'We could not find where you are. Search for the village, or move the map to the farm.';

  @override
  String get noPlaceFound =>
      'No place found. Check the spelling, or move the map to the farm.';

  @override
  String hoursCount(int count) {
    return '$count h';
  }

  @override
  String visitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
    );
    return '$_temp0';
  }

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String visitsSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits sent',
      one: '1 visit sent',
    );
    return '$_temp0';
  }

  @override
  String get sendNow => 'Send now';

  @override
  String get noVisitsFound => 'No visits found';

  @override
  String get startedLabel => 'Started';

  @override
  String get finishedLabel => 'Finished';

  @override
  String get timeSpentLabel => 'Time spent';

  @override
  String get pdfNotMade => 'The PDF was not made. Try again.';

  @override
  String get playVoiceNote => 'Play voice note';

  @override
  String get pauseVoiceNote => 'Pause voice note';

  @override
  String get recordingNow => 'Recording';

  @override
  String voiceSavedLength(String length) {
    return 'Saved, $length. Tap to record again.';
  }

  @override
  String visitStartedAt(String time) {
    return 'Started $time';
  }

  @override
  String get noPhotos => 'No photos';

  @override
  String get noVoiceNote => 'No voice note';

  @override
  String get notAnswered => 'Not answered';

  @override
  String get answerThisQuestion => 'Answer this question';

  @override
  String get optionalQuestion => 'Optional';

  @override
  String stepOf(int step, int total, String name) {
    return 'Step $step of $total · $name';
  }

  @override
  String get startingVisit => 'Starting the visit…';

  @override
  String get earlierAnswersBack => 'Your earlier answers are back.';

  @override
  String get photoRemoved => 'Photo removed';

  @override
  String get visitDeleted => 'Visit deleted';

  @override
  String get directions => 'Directions';

  @override
  String harvestInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String harvestDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: 'Yesterday',
    );
    return '$_temp0';
  }

  @override
  String plantsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plants',
      one: '1 plant',
    );
    return '$_temp0';
  }

  @override
  String minutesCount(int count) {
    return '$count min';
  }

  @override
  String hoursMinutesCount(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String photoNumber(int number, int total) {
    return 'Photo $number of $total';
  }

  @override
  String farmerGreeting(String name) {
    return 'Hello $name, this is Shine Gold.';
  }

  @override
  String harvestDateNotSaved(String reason) {
    return 'Harvest date not changed. $reason';
  }

  @override
  String get turnOnLabel => 'Turn on';

  @override
  String get filterToVisit => 'To visit';

  @override
  String kmShort(String km) {
    return '$km km';
  }

  @override
  String get turnOnLocationForNearest =>
      'Turn on location to see the nearest farms first.';

  @override
  String farmNotAccepted(String farm, String reason) {
    return '$farm was not accepted. $reason';
  }

  @override
  String farmsToVisitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count farms to visit',
      one: '1 farm to visit',
    );
    return '$_temp0';
  }

  @override
  String visitedTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visited today',
      one: '1 visited today',
    );
    return '$_temp0';
  }

  @override
  String nextFarmIs(String farm) {
    return 'Next: $farm';
  }

  @override
  String dayRingLabel(int done, int total) {
    return '$done of $total farms visited today';
  }

  @override
  String get allFarmsVisited => 'No farm needs a visit now';

  @override
  String get noFarmsAssignedYet => 'No farms yet';

  @override
  String get noFarmsAssignedHint =>
      'Add your first farm, or ask your admin to assign one.';

  @override
  String get farmsToVisit => 'Farms to visit';

  @override
  String get harvestNextTwoWeeks => 'Harvest in the next 14 days';

  @override
  String visitsWaitingToSend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits waiting to be sent',
      one: '1 visit waiting to be sent',
    );
    return '$_temp0';
  }

  @override
  String get visitsWaitingHint =>
      'Saved on this phone. They go when you have signal.';

  @override
  String showAllCount(int count) {
    return 'Show all $count';
  }

  @override
  String farmsAndAcres(int count, String acres) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count farms',
      one: '1 farm',
    );
    return '$_temp0 · $acres acres';
  }

  @override
  String get photosBlocked =>
      'Photos are off for Shine Gold. Turn them on in Settings.';

  @override
  String get photoNotAdded => 'The photo was not added. Try again.';

  @override
  String get cameraBlocked =>
      'Camera is off for Shine Gold. Turn it on in Settings.';

  @override
  String get cameraNeeded =>
      'Allow the camera to take a photo, or choose one from the gallery.';

  @override
  String get addPhotoTitle => 'Add a photo';

  @override
  String answersStillNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count answers still needed',
      one: '1 answer still needed',
    );
    return '$_temp0';
  }

  @override
  String recordingNotStarted(String reason) {
    return 'Recording did not start: $reason';
  }

  @override
  String recordingNotStopped(String reason) {
    return 'Recording did not stop: $reason';
  }

  @override
  String voiceNotUploaded(String reason) {
    return 'Voice note not sent: $reason';
  }

  @override
  String farmAddedToYours(String farm) {
    return '$farm is now one of your farms';
  }

  @override
  String phoneAppNotOpened(String number) {
    return 'The phone app did not open. Call $number yourself.';
  }

  @override
  String get whatsAppNotOpened =>
      'WhatsApp did not open. Check that it is installed.';

  @override
  String get searchEverything => 'Universal search';

  @override
  String get searchEverythingHint => 'Farm, farmer, team, crop or phone';

  @override
  String get actionsLabel => 'Actions';

  @override
  String get openLabel => 'Open';

  @override
  String nothingMatches(String query) {
    return 'Nothing matches “$query”';
  }

  @override
  String get nothingMatchesHint =>
      'Check the spelling, or try the phone number.';

  @override
  String get farmsNotLoaded =>
      'Farms could not load. Check your signal and try again.';

  @override
  String get confirmBoundaryButton => 'Save boundary';

  @override
  String get farmBoundaryMustBeInIndia => 'The land must be inside India.';

  @override
  String get yourGpsOutsideIndiaSearch =>
      'Your location is outside India. Search for the village instead.';

  @override
  String get recordInteractionButton => 'Add a lead';

  @override
  String get editInteractionTitle => 'Edit lead';

  @override
  String get captureProspectFarmerDetails => 'A farmer who may join';

  @override
  String get landLocationInput => 'Where is the land?';

  @override
  String get landLocationHint => 'Village, mandal';

  @override
  String get currentCropInput => 'Current crop';

  @override
  String get specifyCrop => 'Which crop?';

  @override
  String get planningToTake => 'When do they want to start?';

  @override
  String get onboardingStatusLabel => 'How ready are they?';

  @override
  String get notesOptionalInput => 'Notes (optional)';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get enterTheCropName => 'Enter the crop name';

  @override
  String get interactionUpdated => 'Lead saved';

  @override
  String get interactionSaved => 'Lead saved';

  @override
  String get selectACrop => 'Select a crop';

  @override
  String get searchNamePhoneLocation => 'Name, phone or village';

  @override
  String get logConversationsWithFarmers =>
      'Met a farmer who may join? Add them here so you remember to call.';

  @override
  String get pdfLabel => 'PDF';

  @override
  String get preparingPdf => 'Making the PDF…';

  @override
  String get noStructuredReportAnswers =>
      'No answers were saved for this visit.';

  @override
  String get additionalNotesLabel => 'Additional notes';

  @override
  String get voiceNoteRecordedButNotAvailable =>
      'A voice note was recorded, but the sound file is missing.';

  @override
  String photosCountLabel(int count) {
    return 'Photos ($count)';
  }

  @override
  String get harvestSoon => 'Harvest soon';

  @override
  String get viewFarmDetails => 'View farm';

  @override
  String farmsCount(int count) {
    return '$count farms';
  }

  @override
  String get photosLabel => 'Photos';

  @override
  String tapToRecordMax(String max) {
    return 'Tap to record (max $max)';
  }

  @override
  String get cropCotton => 'Cotton';

  @override
  String get cropPaddy => 'Paddy';

  @override
  String get cropWheat => 'Wheat';

  @override
  String get cropMaize => 'Maize';

  @override
  String get cropGroundnut => 'Groundnut';

  @override
  String get cropSugarcane => 'Sugarcane';

  @override
  String get cropChilli => 'Chilli';

  @override
  String get cropTurmeric => 'Turmeric';

  @override
  String get cropVegetables => 'Vegetables';

  @override
  String get cropMillets => 'Millets';

  @override
  String get harvestedLabel => 'Harvested';

  @override
  String get blockedLabel => 'Blocked';

  @override
  String get cancelledLabel => 'Cancelled';

  @override
  String get visitedBy => 'Visited by';

  @override
  String get visitReportNotFound => 'This visit report was not found.';

  @override
  String onboardedBy(String name) {
    return 'Onboarded by $name';
  }

  @override
  String harvestDateOnly(String date) {
    return 'Harvest $date';
  }

  @override
  String aadharLabel(String number) {
    return 'Aadhar: $number';
  }

  @override
  String get findingAddress => 'Finding address…';

  @override
  String get locationSearchFailed =>
      'Search needs signal. You can still move the map to the farm by hand.';

  @override
  String get openInGoogleMaps => 'Open in Google Maps';

  @override
  String get couldNotOpenGoogleMaps =>
      'Could not open Google Maps. Install Maps or a browser.';

  @override
  String get noMatchingPlaces =>
      'No matching places found. Try area + city names.';

  @override
  String get couldNotLoadSuggestions =>
      'Could not load address suggestions. Check connection and try again.';

  @override
  String get pleaseFixHighlightedFields =>
      'Please fix the highlighted fields above';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get profilePhotoUpdated => 'Profile photo updated';

  @override
  String get mayTakeAFewMinutes => 'This may take a few minutes…';

  @override
  String get offlineTapPlayToRetry =>
      'No signal. Tap play again when you have signal.';

  @override
  String get couldNotLoadVoiceNote =>
      'This voice note did not load. Tap play to try again.';

  @override
  String get tapPlayToListen => 'Tap play to listen';

  @override
  String get selectAtLeastOneOption => 'Select at least one option';

  @override
  String get pleaseCompleteAllRows => 'Please complete all rows';

  @override
  String get enterYourResponse => 'Enter your response';

  @override
  String get timelineOneWeek => '1 week';

  @override
  String get timelineTwoWeeks => '2 weeks';

  @override
  String get timelineThreeWeeks => '3 weeks';

  @override
  String get timelineFourWeeks => '4 weeks';

  @override
  String get timelineTwoMonths => '2 months';

  @override
  String get timelineFourPlusMonths => '4+ months';

  @override
  String planningTimelineLabel(String timeline, String date) {
    return 'Start in $timeline · Added $date';
  }

  @override
  String get enterTotalAcres => 'Enter the acres';

  @override
  String get mobileOrFarmerId => 'Mobile number or farmer ID';

  @override
  String get farmerId => 'Farmer ID';

  @override
  String get enterMobileOrFarmerId =>
      'Enter your 10-digit mobile number, or your farmer ID';

  @override
  String get wrongFarmerLogin =>
      'This number and password do not match. Check both and try again.';

  @override
  String get forgotPasswordFarmerHelp =>
      'Ask your Shine Gold executive for a new password. They set it on their own phone, with you.';

  @override
  String get passwordNow => 'The password you use now';

  @override
  String get passwordHelp =>
      'At least 6 letters or numbers that only you know.';

  @override
  String get passwordTooEasy =>
      'This password is easy to guess. Choose another one.';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get wrongPasswordNow =>
      'The password you use now is not right. Type it again.';

  @override
  String get logoutNeedsPassword =>
      'To sign in again you need signal and your password.';

  @override
  String get savePassword => 'Save password';

  @override
  String get statusTitle => 'App status';

  @override
  String get statusRow => 'Connection, updates and help';

  @override
  String get statusGood => 'Everything is working';

  @override
  String get statusGoodHelp => 'Your phone and Shine Gold are talking.';

  @override
  String get statusOffline => 'No signal right now';

  @override
  String get statusOfflineHelp =>
      'You can go on working. Your work stays on this phone and goes when you have signal.';

  @override
  String get statusServer => 'Shine Gold is not answering';

  @override
  String get statusServerHelp =>
      'Your phone is fine; the problem is ours. The app keeps trying by itself.';

  @override
  String get statusSlow => 'Waking up Shine Gold. This can take a minute.';

  @override
  String get statusBack => 'Connected again';

  @override
  String get maintenanceTitle => 'We are working on Shine Gold';

  @override
  String get maintenanceHelp =>
      'It opens again soon. Nothing you saved is lost.';

  @override
  String maintenanceUntil(String time) {
    return 'Open again around $time';
  }

  @override
  String get updateTitle => 'A new Shine Gold app is ready';

  @override
  String get updateHelp =>
      'This one is too old to go on. The update is free and keeps your work.';

  @override
  String get updateNow => 'Get the new app';

  @override
  String get updateAskOffice => 'Ask your Shine Gold office for the new app.';

  @override
  String get statusSignal => 'Phone signal';

  @override
  String get statusSignalOn => 'Connected';

  @override
  String get statusSignalOff => 'Not connected';

  @override
  String get statusAnswers => 'Shine Gold server';

  @override
  String statusAnsweredIn(String seconds) {
    return 'Answers in $seconds seconds';
  }

  @override
  String get statusNotAsked => 'Not checked yet';

  @override
  String get statusWaiting => 'Waiting on this phone';

  @override
  String get statusNothingWaiting => 'Nothing. Everything has been sent.';

  @override
  String get statusVersion => 'App version';

  @override
  String statusLatest(String version) {
    return '$version, the newest';
  }

  @override
  String statusOld(String version) {
    return '$version. A newer one is ready.';
  }

  @override
  String get recentProblems => 'Recent problems';

  @override
  String get noProblems => 'No problems on this phone';

  @override
  String get problemServer => 'Shine Gold did not answer';

  @override
  String get problemApp => 'A part of the app stopped';

  @override
  String get sendToOffice => 'Send to the office';

  @override
  String get sendToOfficeHelp =>
      'Sends the version and these problems. No names, numbers or photos.';

  @override
  String get partBroken => 'This part did not open. Go back and try again.';

  @override
  String statusLastAnswer(String time) {
    return 'Last answer at $time';
  }

  @override
  String get procurement => 'Procurement';

  @override
  String get procurementLine => 'Plan, weigh and pay for the crop';

  @override
  String get stagePlanned => 'Planned';

  @override
  String get stageWeighed => 'Weighed';

  @override
  String get stageReceived => 'At store';

  @override
  String get stagePaid => 'Paid';

  @override
  String get toWeigh => 'To weigh';

  @override
  String get toStore => 'To the store';

  @override
  String get toPay => 'To pay';

  @override
  String pickupsToWeigh(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pickups to weigh',
      one: '1 pickup to weigh',
      zero: 'Nothing to weigh',
    );
    return '$_temp0';
  }

  @override
  String pickupsToPay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count farmers to pay',
      one: '1 farmer to pay',
      zero: 'Everybody is paid',
    );
    return '$_temp0';
  }

  @override
  String get planPickup => 'Plan a pickup';

  @override
  String get noPickups => 'No pickups yet';

  @override
  String get noPickupsHelp =>
      'Plan one when a farm is ready to harvest. Weighing, grade and payment follow from it.';

  @override
  String get noPickupsHere => 'Nothing here right now';

  @override
  String get procurementNotOn => 'Procurement is not switched on yet';

  @override
  String get notOnYetHelp =>
      'The app is ready. It starts working when the Shine Gold server is updated.';

  @override
  String aboutKg(String kg) {
    return 'About $kg kg';
  }

  @override
  String get moneyToPay => 'Money to pay';

  @override
  String get boughtThisMonth => 'Bought in 30 days';

  @override
  String get boughtEachWeek => 'Bought each week, kg';

  @override
  String get byGrade => 'By grade, kg';

  @override
  String get byCrop => 'By crop, kg';

  @override
  String gradeName(String letter) {
    return 'Grade $letter';
  }

  @override
  String get ratesTitle => 'Rates for a kg';

  @override
  String get ratesLine => 'What Shine Gold pays for each crop';

  @override
  String get noRates => 'No rates set yet';

  @override
  String get noRatesHelp =>
      'Until there is a rate, a slip shows the weight and the price comes later.';

  @override
  String get addCropRate => 'Add a crop';

  @override
  String get saveRate => 'Save rate';

  @override
  String rateSaved(String crop) {
    return 'Rate for $crop saved';
  }

  @override
  String get rateHelp =>
      'In rupees for 1 kg. It counts for everything weighed from now on.';

  @override
  String get enterRate => 'Enter a price';

  @override
  String get rateOrder => 'A better grade cannot cost less';

  @override
  String get whichFarm => 'Which farm?';

  @override
  String get whichDay => 'Which day?';

  @override
  String get howMuchCrop => 'About how much?';

  @override
  String get expectedKgLabel => 'Expected weight, kg';

  @override
  String get enterWeight => 'Enter a weight in kg';

  @override
  String get pickupNoteHint => 'For the driver: gate, road, who to ask';

  @override
  String pickupPlanned(String day) {
    return 'Pickup planned for $day';
  }

  @override
  String get otherDay => 'Other day';

  @override
  String get stepWeigh => 'Weigh the crates';

  @override
  String get stepGrade => 'Grade and price';

  @override
  String get stepSign => 'Farmer checks and signs';

  @override
  String get withCrop => 'With crop, kg';

  @override
  String get emptyCrate => 'Empty crate, kg';

  @override
  String get emptyCrates => 'Empty crates';

  @override
  String get addCrate => 'Add crate';

  @override
  String crateNumber(int number) {
    return 'Crate $number';
  }

  @override
  String get crateRemoved => 'Crate removed';

  @override
  String removeCrate(int number) {
    return 'Remove crate $number';
  }

  @override
  String cratesOnTruck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count crates',
      one: '1 crate',
      zero: 'No crates yet',
    );
    return '$_temp0';
  }

  @override
  String cratesOnScale(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count crates with crop',
      one: '1 crate with crop',
    );
    return '$_temp0';
  }

  @override
  String get onTheScale => 'on the scale';

  @override
  String get cropSoFar => 'crop so far';

  @override
  String get crateTooLight =>
      'The crate with crop must weigh more than the empty one';

  @override
  String get weighFirst => 'Weigh at least one crate';

  @override
  String get whichGrade => 'How good is the crop?';

  @override
  String get chooseGrade => 'Choose a grade';

  @override
  String get gradeBest => 'Best';

  @override
  String get gradeGood => 'Good';

  @override
  String get gradeFair => 'Fair';

  @override
  String get cutQuestion => 'Take weight off?';

  @override
  String get cutHelp =>
      'Only for what cannot be sold. The farmer sees the reason on the slip.';

  @override
  String get takeMoreOff => 'Take off more';

  @override
  String get takeLessOff => 'Take off less';

  @override
  String get whyCut => 'Why?';

  @override
  String get chooseReason => 'Choose a reason';

  @override
  String get cutWet => 'Wet';

  @override
  String get cutDamaged => 'Damaged';

  @override
  String get cutDirt => 'Soil or stones';

  @override
  String get cutUnripe => 'Unripe';

  @override
  String get cutOther => 'Taken off';

  @override
  String get weightPaid => 'Weight paid for';

  @override
  String perKg(String amount) {
    return '$amount for 1 kg';
  }

  @override
  String get priceToCome => 'Price to come';

  @override
  String get toPayFarmer => 'Farmer gets';

  @override
  String get weighingSlip => 'Weighing slip';

  @override
  String signHere(String name) {
    return '$name signs here';
  }

  @override
  String get signAgain => 'Sign again';

  @override
  String signedBy(String name) {
    return 'Signed by $name';
  }

  @override
  String get saveWeighing => 'Save the weighing';

  @override
  String get weighingSaved => 'Weighing saved';

  @override
  String get weighingKept =>
      'Saved on this phone. It goes when you have signal.';

  @override
  String get notSentYet => 'Not sent yet';

  @override
  String get startWeighing => 'Start weighing';

  @override
  String get arrivedAtStore => 'Arrived at the store';

  @override
  String get weightAtStore => 'Weight at the store, kg';

  @override
  String storeHelp(String kg) {
    return 'It was $kg kg at the farm. Weigh the load again.';
  }

  @override
  String storeLess(String kg) {
    return '$kg kg less than at the farm';
  }

  @override
  String storeMore(String kg) {
    return '$kg kg more than at the farm';
  }

  @override
  String get storeSame => 'The same as at the farm';

  @override
  String get markPaid => 'Mark as paid';

  @override
  String markPaidHelp(String amount, String name) {
    return 'Send $amount to $name from the bank first. Then type the number the bank gave.';
  }

  @override
  String get bankReference => 'Bank or UPI number';

  @override
  String get enterReference => 'Type the number';

  @override
  String farmerPaid(String name) {
    return '$name is paid';
  }

  @override
  String get cancelPickup => 'Cancel this pickup';

  @override
  String get cancelPickupHelp =>
      'The farmer no longer sees it. Say why, for the office.';

  @override
  String get pickupCancelled => 'Pickup cancelled';

  @override
  String get cancelRain => 'Rain';

  @override
  String get cancelNotReady => 'Crop is not ready';

  @override
  String get cancelSoldElsewhere => 'Sold to somebody else';

  @override
  String get cancelNoTruck => 'No truck';

  @override
  String get sendSlip => 'Send slip';

  @override
  String slipMessage(String number, String farmer, String crop, String kg,
      String grade, String rate, String amount) {
    return 'Shine Gold weighing slip $number\n$farmer, $crop\nWeight paid for: $kg kg\nGrade $grade, $rate for 1 kg\nYou get: $amount';
  }

  @override
  String get pickupNotFound => 'This pickup is not here any more';

  @override
  String get onItsWay => 'On its way to the store';

  @override
  String get waitingForMoney => 'At the store, waiting for payment';

  @override
  String pickupOnDay(String day) {
    return 'Pickup: $day';
  }

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get weCollect => 'We collect your crop';

  @override
  String get weighingSlips => 'Weighing slips';

  @override
  String get youGet => 'You get';

  @override
  String weighingRefused(String reason) {
    return 'The server did not take this weighing: $reason The crates are kept. Check them and send again.';
  }

  @override
  String get weighingRefusedTag => 'Not accepted';

  @override
  String get shineGoldWillPayYou => 'Coming to you';

  @override
  String get storeTitle => 'Orders and payments';

  @override
  String get storeLine => 'Sell to farmers, check their money';

  @override
  String get storeNotOn => 'Orders are not switched on yet';

  @override
  String ordersToDeliver(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders to deliver',
      one: '1 order to deliver',
      zero: 'Everything is delivered',
    );
    return '$_temp0';
  }

  @override
  String paymentsToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments to check',
      one: '1 payment to check',
      zero: 'No payments to check',
    );
    return '$_temp0';
  }

  @override
  String get newOrder => 'New order';

  @override
  String get farmersOwe => 'Farmers still owe';

  @override
  String get soldThisMonth => 'Sold this month';

  @override
  String get toDeliver => 'To deliver';

  @override
  String get soldEachWeek => 'Sold each week';

  @override
  String get mostSold => 'What sells most';

  @override
  String get productsAndPrices => 'Products and prices';

  @override
  String get productsLine => 'What farmers can buy';

  @override
  String get paymentsTitle => 'Payments';

  @override
  String get paymentsLine => 'Money that came in from farmers';

  @override
  String get noStaffOrdersHelp =>
      'Write down what a farmer wants. The bill adds itself up.';

  @override
  String get whatTheyNeed => 'What do they need?';

  @override
  String get discountInput => 'Discount in rupees (optional)';

  @override
  String get discountTooBig => 'The discount is more than the order';

  @override
  String usePoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Use $count points',
      one: 'Use 1 point',
    );
    return '$_temp0';
  }

  @override
  String amountOff(String amount) {
    return '$amount off this order';
  }

  @override
  String stillOwes(String name, String amount) {
    return '$name still owes $amount';
  }

  @override
  String get placeOrder => 'Place the order';

  @override
  String get addProductsFirst => 'Add at least one product';

  @override
  String orderSaved(String number) {
    return 'Order $number is placed';
  }

  @override
  String get officeAddsProducts => 'The office adds the products first.';

  @override
  String get markDelivered => 'It is delivered';

  @override
  String orderIsDelivered(String number) {
    return 'Order $number is delivered';
  }

  @override
  String get cancelOrder => 'Cancel this order';

  @override
  String get cancelOrderHelp =>
      'A cancelled order stays cancelled. Points the farmer used go back to them.';

  @override
  String orderIsCancelled(String number) {
    return 'Order $number is cancelled';
  }

  @override
  String writtenByName(String name) {
    return 'Written down by $name';
  }

  @override
  String get recordPayment => 'Write down a payment';

  @override
  String get toCheck => 'To check';

  @override
  String get receivedLabel => 'Received';

  @override
  String get notReceivedLabel => 'Not received';

  @override
  String get howPaid => 'How was it paid?';

  @override
  String get methodBank => 'Bank';

  @override
  String get methodCash => 'Cash';

  @override
  String get methodOnline => 'Online';

  @override
  String get receiptPhoto => 'Photo of the receipt';

  @override
  String get receiptPhotoHelp =>
      'Optional. It helps the office find the money.';

  @override
  String get paymentWritten => 'Saved. The office checks it now.';

  @override
  String get didMoneyArrive => 'Did this money arrive?';

  @override
  String get lookInBank =>
      'Look for it in the bank statement before you answer.';

  @override
  String get moneyArrived => 'Yes, it arrived';

  @override
  String get moneyNotArrived => 'No, not received';

  @override
  String get notYourOwn =>
      'You wrote this down, so somebody else has to check it.';

  @override
  String get copyNumber => 'Copy the number';

  @override
  String get numberCopied => 'Number copied';

  @override
  String get whyNotReceived => 'Why not?';

  @override
  String get whyNotReceivedHelp =>
      'The payment is then not counted for the farmer.';

  @override
  String get reasonNotInBank => 'Not in the bank statement';

  @override
  String get reasonWrongAmount => 'A different amount came';

  @override
  String get reasonTwice => 'Written down twice';

  @override
  String get markedNotReceived => 'Marked as not received';

  @override
  String get noPayments => 'No payments yet';

  @override
  String get noPaymentsHelp => 'Money that farmers send shows here.';

  @override
  String get enterAmount => 'Enter an amount';

  @override
  String get receivedThisMonth => 'Received this month';

  @override
  String get addProduct => 'Add a product';

  @override
  String get productName => 'Name of the product';

  @override
  String get enterProductName => 'Enter the name';

  @override
  String get packInput => 'Pack size, as printed on it';

  @override
  String get packHint => '1 litre, 50 kg bag';

  @override
  String get enterPack => 'Enter the pack size';

  @override
  String get priceInput => 'Price in rupees';

  @override
  String get inStock => 'In stock';

  @override
  String get inStockHelp => 'Farmers can order it now';

  @override
  String optionalField(String label) {
    return '$label (optional)';
  }

  @override
  String savedName(String name) {
    return '$name saved';
  }

  @override
  String get takeOutOfShop => 'Take out of the shop';

  @override
  String outOfShop(String name) {
    return '$name is out of the shop';
  }

  @override
  String notSavedBecause(String reason) {
    return 'Not saved. $reason';
  }

  @override
  String get buybackLabel => 'Buyback';

  @override
  String get farmerEarned => 'Earned';

  @override
  String get farmerWasPaid => 'Already paid';

  @override
  String get soldByFarmer => 'What they sold';

  @override
  String get paidToFarmer => 'Paid to the farmer';

  @override
  String get addSale => 'Write down a sale';

  @override
  String get saleSaved => 'Sale saved';

  @override
  String get noStaffSalesHelp =>
      'Write down what the farmer sells to Shine Gold.';

  @override
  String get priceForKg => 'Price for 1 kg';

  @override
  String get priceForKgHelp => 'For every sale written down from now on.';

  @override
  String get noPriceYet =>
      'There is no price for a kg yet. The office sets it first.';

  @override
  String get payFarmer => 'Pay the farmer';

  @override
  String get chooseSales => 'Choose the sales this money is for';

  @override
  String get weightKg => 'Weight, kg';

  @override
  String get shopAndMoney => 'Shop and money';

  @override
  String get paymentShort => 'Payment';

  @override
  String get testReport => 'Test report';

  @override
  String get addReport => 'Add a test report';

  @override
  String get whatWasTested => 'What was tested?';

  @override
  String get soil => 'Soil';

  @override
  String get water => 'Water';

  @override
  String get dayOfTest => 'Day of the test';

  @override
  String get reportNote => 'What should the farmer do?';

  @override
  String get reportNoteHint =>
      'In plain words. The farmer sees it in large letters.';

  @override
  String get photosOfReport => 'Photos of the report';

  @override
  String get reportNeeds => 'Add a photo, or write what to do';

  @override
  String get sendReport => 'Send to the farmer';

  @override
  String get reportSent => 'The farmer can see it now';

  @override
  String get mediaLine => 'What every farmer sees';

  @override
  String get noMediaStaffHelp =>
      'Show farmers a good farm, or how to do something.';

  @override
  String get addMedia => 'Add a photo or video';

  @override
  String get youtubeVideo => 'YouTube video';

  @override
  String get videoLink => 'YouTube address';

  @override
  String get enterVideoLink => 'Paste the address of a YouTube video';

  @override
  String get titleInput => 'Title';

  @override
  String get choosePhotoFirst => 'Choose a photo';

  @override
  String get showToFarmers => 'Show to farmers';

  @override
  String get farmersSeeIt => 'Farmers can see it now';

  @override
  String get takeAway => 'Take it away';

  @override
  String get takeAwayHelp =>
      'Farmers no longer see it. It cannot be brought back.';

  @override
  String get takenAway => 'Farmers no longer see it';

  @override
  String packsInOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count packs',
      one: '1 pack',
    );
    return '$_temp0';
  }

  @override
  String get welcome => 'Welcome';

  @override
  String newThisWeek(int count) {
    return '+$count this week';
  }

  @override
  String get recordingPaused => 'Paused';

  @override
  String get recordingPausedWhy =>
      'The phone stopped it for a moment, such as for a call. Nothing is lost.';

  @override
  String get continueRecording => 'Continue recording';

  @override
  String get locationIsOff => 'Location is off on this phone.';

  @override
  String get locationNotAllowed => 'The app may not use your location.';

  @override
  String get locationNotFound => 'The phone could not find where you are.';

  @override
  String photoOf(String name) {
    return 'Photo of $name';
  }

  @override
  String get searchInFarms => 'Search in farms';

  @override
  String get searchInTeam => 'Search in team';

  @override
  String get searchInHarvests => 'Search in harvests';

  @override
  String get searchInVisits => 'Search in visits';

  @override
  String searchWholeAppFor(String query) {
    return 'Search the whole app for “$query”';
  }

  @override
  String get searchEverythingHintNoTeam => 'Farm, farmer, crop or phone';

  @override
  String get farmSizeAcres => 'Farm size in acres';

  @override
  String get anySize => 'Any size';

  @override
  String acresUnder(int acres) {
    return 'Under $acres';
  }

  @override
  String acresOver(int acres) {
    return 'Over $acres';
  }

  @override
  String get distanceFromYou => 'Distance from you';

  @override
  String get anyDistance => 'Any distance';

  @override
  String withinKm(String km) {
    return 'Within $km km';
  }

  @override
  String showFarmsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count farms',
      one: 'Show 1 farm',
      zero: 'No farm fits',
    );
    return '$_temp0';
  }

  @override
  String filtersOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filters, $count on',
      one: 'Filters, 1 on',
    );
    return '$_temp0';
  }

  @override
  String get sortBy => 'Sort by';

  @override
  String leadBy(String name) {
    return 'Added by $name';
  }

  @override
  String get leadByYou => 'Added by you';

  @override
  String get leadWhoAdded => 'Who added it';

  @override
  String get leadsOfEverybody => 'Everybody';

  @override
  String get you => 'You';

  @override
  String get leadsOfTeamLine => 'Farmers your team has spoken to';

  @override
  String get leadsNotOn => 'Leads for admins are not switched on yet';

  @override
  String get addSomething => 'Add';

  @override
  String get plusFarmLine => 'Owner, land and place on the map';

  @override
  String get plusExecutiveLine => 'Name, ID and first password';

  @override
  String get plusLeadLine => 'A farmer you spoke to';

  @override
  String get plusOrderLine => 'Sell products to a farmer';

  @override
  String get plusPickupLine => 'Day, crates and truck';

  @override
  String get plusVisitLine => 'Choose the farm';

  @override
  String get yourAccount => 'Your account and more';
}
