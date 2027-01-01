/// Shine Gold API v1 paths (relative to [AppConfig.baseUrl]).
class ApiEndpoints {
  ApiEndpoints._();

  static const _v1 = '/api/v1';

  // Auth
  static const login = '$_v1/auth/login';
  static const farmerLogin = '$_v1/auth/login/farmer';
  static const farmerPin = '$_v1/auth/farmer/pin';
  static const logout = '$_v1/auth/logout';
  static const refresh = '$_v1/auth/refresh';
  static const authMe = '$_v1/auth/me';
  static const changePassword = '$_v1/auth/change-password';
  static const adminChangePassword = '$_v1/auth/admin/change-password';
  static const setPasswordAfterReset = '$_v1/auth/set-password-after-reset';
  static const forgotPassword = '$_v1/auth/forgot-password';
  static const passwordResetRequests = '$_v1/auth/password-reset-requests';
  static const passwordResetStatus = '$_v1/auth/password-reset-requests/status';
  static String approvePasswordReset(String id) =>
      '$_v1/auth/password-reset-requests/$id/approve';

  // Uploads
  static const uploadPresign = '$_v1/uploads/presign';
  static const uploadResolve = '$_v1/uploads/resolve';

  // Dashboard
  static const dashboardExecutive = '$_v1/dashboard/executive';
  static const dashboardAdmin = '$_v1/dashboard/admin';

  // Config
  static const appConfig = '$_v1/config';

  // Users
  static const users = '$_v1/users';
  static const usersMe = '$_v1/users/me';
  static const usersMeSetupLocation = '$_v1/users/me/setup-location';
  static String userById(String id) => '$_v1/users/$id';
  static String userVisits(String id) => '$_v1/users/$id/visits';
  static String blockUser(String id) => '$_v1/users/$id/block';

  // Farms
  static const farms = '$_v1/farms';
  static const farmsAdmin = '$_v1/farms/admin';
  static const farmInvitations = '$_v1/farms/invitations';
  static String farmById(String id) => '$_v1/farms/$id';
  static String assignFarm(String id) => '$_v1/farms/$id/assign';
  static String acceptFarm(String id) => '$_v1/farms/$id/accept';
  static String farmerLoginFor(String id) => '$_v1/farms/$id/farmer-login';
  static String farmHarvestDate(String id) => '$_v1/farms/$id/harvest-date';
  static String farmHarvestDateHistory(String id) =>
      '$_v1/farms/$id/harvest-date-history';

  // Visits
  static const visitCheckin = '$_v1/visits/checkin';
  static const myVisits = '$_v1/visits/mine';
  static String visitById(String id) => '$_v1/visits/$id';
  static String visitForm(String id) => '$_v1/visits/$id/form';
  static String visitSubmit(String id) => '$_v1/visits/$id/submit';
  static String visitCancel(String id) => '$_v1/visits/$id/cancel';

  // Visit forms
  static const visitFormsActive = '$_v1/visit-forms/active';
  static String visitFormContext(String visitId) =>
      '$_v1/visit-forms/visits/$visitId/context';
  static const visitFormTemplates = '$_v1/visit-forms/templates';

  // Farmers
  static const farmers = '$_v1/farmers';

  // The signed-in farmer
  static const farmerAccount = '$_v1/farmer/account';
  static const farmerBalance = '$_v1/farmer/balance';
  static const farmerProducts = '$_v1/farmer/products';
  static const farmerOrders = '$_v1/farmer/orders';
  static const farmerPayments = '$_v1/farmer/payments';
  static String farmerPaymentById(String id) => '$_v1/farmer/payments/$id';
  static const farmerBuyback = '$_v1/farmer/buyback';
  static const farmerPoints = '$_v1/farmer/points';
  static const farmerReports = '$_v1/farmer/reports';
  static const media = '$_v1/media';

  static String farmerById(String id) => '$_v1/farmers/$id';

  // Interactions (prospect / acquisition logs)
  static const interactions = '$_v1/interactions';
  static const myInteractions = '$_v1/interactions/mine';
  static String interactionById(String id) => '$_v1/interactions/$id';

  // Harvests
  static const harvestsCalendar = '$_v1/harvests/calendar';
  static const harvestsReminders = '$_v1/harvests/reminders';

  // Geo (Nominatim proxy — works when device cannot reach public internet)
  static const geoSearch = '$_v1/geo/search';

  static const procurement = '$_v1/procurement';
  static const procurementRates = '$_v1/procurement/rates';
  static String procurementStep(String id, String step) =>
      '$_v1/procurement/$id/$step';
  static const farmerPickups = '$_v1/farmer/procurement';

  // The shop and the money, for staff
  static const products = '$_v1/products';
  static String productById(String id) => '$_v1/products/$id';
  static const orders = '$_v1/orders';
  static String orderById(String id) => '$_v1/orders/$id';
  static const payments = '$_v1/payments';
  static String paymentStep(String id, String step) =>
      '$_v1/payments/$id/$step';
  static String farmPayments(String id) => '$_v1/farms/$id/payments';
  static String farmBuyback(String id) => '$_v1/farms/$id/buyback';
  static String farmPayouts(String id) => '$_v1/farms/$id/buyback/payouts';
  static String farmStanding(String id) => '$_v1/farms/$id/farmer-balance';
  static String farmReports(String id) => '$_v1/farms/$id/reports';
  static const buybackRate = '$_v1/buyback/rate';
  static String mediaById(String id) => '$_v1/media/$id';

  static const health = '/health';
}
