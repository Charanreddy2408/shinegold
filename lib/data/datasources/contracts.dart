import '../../core/network/json_helpers.dart';
import '../models/enums.dart';
import '../models/executive.dart';
import '../models/farm.dart';
import '../models/farmer_app.dart';
import '../models/harvest_date_change.dart';
import '../models/interaction.dart';
import '../models/pickup.dart';
import '../models/store.dart';
import '../models/password_reset_request.dart';
import '../models/user.dart';
import '../models/visit.dart';
import '../models/visit_form.dart';

abstract class AuthDataSource {
  Future<AuthSession> login(String employeeId, String password);

  /// Farmers sign in with ten digits of a mobile number, or a farmer ID such
  /// as `SG104233`.
  Future<AuthSession> loginFarmer(String login, String password);
  Future<void> changeFarmerPassword({
    required String current,
    required String next,
  });
  Future<void> logout({String? refreshToken});
  Future<AuthSession> refreshSession(String refreshToken);
  Future<User> getMe();
  Future<User> setupHomeLocation({
    required double homeLat,
    required double homeLng,
    String? address,
  });
  Future<void> requestPasswordReset(String employeeId);
  Future<PasswordResetStatusInfo> checkPasswordResetStatus(String employeeId);
  Future<PaginatedResult<PasswordResetRequestItem>> listPasswordResetRequests({
    String? status,
    int page = 1,
    int pageSize = 20,
  });
  Future<void> approvePasswordReset({
    required String requestId,
  });
  Future<void> setNewPassword({
    required String employeeId,
    required String newPassword,
    required String confirmPassword,
  });
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  });
  Future<void> changeAdminPassword({
    required String newPassword,
    required String confirmPassword,
  });
  Future<User> updateProfile({
    String? name,
    String? address,
    String? mobileNumber,
    String? profilePhotoUrl,
    double? homeLat,
    double? homeLng,
  });
}

abstract class FarmDataSource {
  Future<List<Farm>> getFarms(
    FarmFilter filter, {
    double? userLat,
    double? userLng,
  });

  Future<Farm?> getFarmById(String id);

  Future<Farm> onboardFarm(
    OnboardFarmRequest request,
    String executiveId,
    String executiveName, {
    List<String>? uploadedPhotoUrls,
    String? actionKey,
  });

  Future<List<FarmInvitation>> getFarmInvitations({
    double? lat,
    double? lng,
    int page = 1,
    int pageSize = 50,
  });

  Future<void> acceptFarmInvitation(String farmId);

  Future<Farm> createFarmAsAdmin(
    OnboardFarmRequest request, {
    List<String> executiveIds = const [],
    List<String>? uploadedPhotoUrls,
    String? actionKey,
  });

  Future<List<String>> assignFarmExecutives(
    String farmId, {
    required List<String> executiveIds,
    String mode = 'replace',
  });

  /// Creates the login of the farm's farmer, or replaces their password.
  Future<void> setFarmerPassword(String farmId, String password);

  Future<HarvestDateChange> updateHarvestDate(
    String farmId, {
    required DateTime harvestDate,
    String? reason,
  });

  Future<List<HarvestDateChange>> getHarvestDateHistory(String farmId);
}

abstract class VisitDataSource {
  Future<Visit> startVisit({
    required String farmId,
    required String farmName,
    required String executiveId,
    required String executiveName,
    required double latitude,
    required double longitude,
    String? actionKey,
  });

  Future<Visit> submitVisit({
    required String visitId,
    required List<String> photos,
    required double checkoutLat,
    required double checkoutLng,
    String? voiceNotePath,
    String? textNote,
    Map<String, String>? mcqAnswers,
    List<FormAnswerEntry>? formAnswers,
    FarmHealthStatus? condition,
  });

  Future<void> saveVisitForm({
    required String visitId,
    List<FormAnswerEntry>? formAnswers,
    List<String>? photoPaths,
    String? voiceNotePath,
    int? voiceNoteDurationSeconds,
    double? capturedLat,
    double? capturedLng,
  });

  Future<Visit?> getVisitById(String visitId);

  Future<VisitFormContext> getVisitFormContext(String visitId);

  Future<List<Visit>> getMyVisits(String executiveId, VisitFilter filter);

  Future<List<Visit>> getExecutiveVisits(
    String userId,
    VisitFilter filter,
  );

  Future<Visit?> getOngoingVisit(String executiveId);

  Future<void> cancelVisit(String visitId);
}

abstract class ExecutiveDataSource {
  Future<List<Executive>> list();
  Future<Executive> getById(String id);
  Future<Executive> create(CreateExecutiveRequest request);
  Future<void> setBlocked(String id, {required bool blocked});
}

abstract class FarmerDataSource {
  Future<List<FarmerWithFarms>> list();
  Future<FarmerWithFarms?> getById(String id);
}

/// Everything the signed-in farmer sees. View only, except paying.
abstract class FarmerAppDataSource {
  Future<FarmerAccount> getAccount();
  Future<FarmerBalance> getBalance();
  Future<List<Product>> listProducts();
  Future<List<FarmerOrder>> listOrders();
  Future<List<FarmerPayment>> listPayments();
  Future<FarmerPayment> getPayment(String id);

  /// Asks for a payment page for [amount] paise.
  Future<FarmerPayment> startPayment(int amount, {required String actionKey});
  Future<Buyback> getBuyback();
  Future<PointsWallet> getPoints();
  Future<List<FarmReport>> listReports();
  Future<List<MediaItem>> listMedia();
}

abstract class InteractionDataSource {
  /// Of everybody, for an admin.
  Future<List<FarmerInteraction>> listAll();

  Future<List<FarmerInteraction>> listMine({
    String? search,
    InteractionStatus? status,
  });

  Future<FarmerInteraction> create(
    CreateInteractionRequest request, {
    String? actionKey,
  });

  Future<FarmerInteraction> update(
    String id,
    UpdateInteractionRequest request,
  );

  Future<FarmerInteraction?> getById(String id);
}

abstract class DashboardDataSource {
  /// Counts for the whole company, or only what was added on the days from
  /// [from] to [to].
  Future<DashboardStats> getStats({DateTime? from, DateTime? to});
  Future<ExecutiveDashboard> getExecutiveDashboard();
}

/// Buying the crop: a pickup is planned, weighed at the farm, received at the
/// store and paid. Described in `docs/API_NEEDED.md`.
abstract class ProcurementDataSource {
  /// An executive gets their own farms' pickups, an admin all of them.
  Future<List<Pickup>> list();
  Future<List<CropRate>> rates();
  Future<Pickup> plan({
    required String farmId,
    required String crop,
    required DateTime day,
    required double expectedKg,
    String note,
    required String actionKey,
  });
  Future<void> weigh(String id, Weighing weighing, {required String actionKey});
  Future<void> receive(String id, double kg);
  Future<void> cancel(String id, String reason);
  Future<void> pay(String id, String reference, {required String actionKey});
  Future<void> setRate(CropRate rate);

  /// The signed-in farmer's own.
  Future<List<Pickup>> listForFarmer();
}

/// Products and orders, for staff. Described in the backend's
/// `docs/FARMER_APP_API.md`, part B.
abstract class StoreDataSource {
  Future<List<Product>> products();
  Future<Product> addProduct(ProductDraft draft, {required String actionKey});
  Future<void> changeProduct(String id, Map<String, dynamic> fields);

  /// An executive gets their own farms' orders, an admin all of them.
  Future<List<StaffOrder>> orders();
  Future<StaffOrder> placeOrder({
    required String farmId,
    required OrderDraft draft,
    required String actionKey,
  });
  Future<void> setOrderStatus(String id, OrderStatus status);
}

/// Money from farmers and to farmers, for staff.
abstract class MoneyDataSource {
  /// Admin only.
  Future<List<StaffPayment>> payments();
  Future<void> recordPayment(
    String farmId, {
    required int amount,
    required PaymentMethod method,
    String? reference,
    String? proofUrl,
    required String actionKey,
  });
  Future<void> approve(String paymentId);
  Future<void> reject(String paymentId, String reason);

  Future<FarmerStanding> standing(String farmId);
  Future<Buyback> buyback(String farmId);
  Future<void> recordSale(
    String farmId, {
    required DateTime day,
    required String crop,
    required double kg,
    required String actionKey,
  });
  Future<void> payOut(
    String farmId, {
    required List<String> saleIds,
    required String reference,
    required String actionKey,
  });
  Future<void> setBuybackRate(int paise);
}

/// What staff put in front of farmers: test reports, photos and videos.
abstract class PostDataSource {
  Future<void> addReport(
    String farmId, {
    required ReportKind kind,
    required DateTime day,
    String? note,
    required List<String> photoUrls,
    required String actionKey,
  });
  Future<void> addMedia({
    required bool isVideo,
    required String url,
    String? title,
    required String actionKey,
  });
  Future<void> removeMedia(String id);
}
