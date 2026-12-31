import 'enums.dart';
import '../../shared/utils/land_shape.dart';
import 'visit_form.dart';

class Farmer {
  const Farmer({
    required this.id,
    required this.name,
    required this.mobile,
    this.gender,
    this.age,
    this.aadharNumber,
    this.photoUrl,
    this.farmsCount = 0,
  });

  final String id;
  final String name;
  final String mobile;
  final Gender? gender;
  final int? age;
  final String? aadharNumber;
  final String? photoUrl;
  final int farmsCount;

  String get displayName =>
      name.trim().isNotEmpty ? name.trim() : 'Unnamed farmer';

  factory Farmer.fromJson(Map<String, dynamic> json) => Farmer(
        id: json['id']?.toString() ?? '',
        name: json['name'] as String? ?? '',
        mobile:
            json['mobile'] as String? ?? json['mobile_number'] as String? ?? '',
        gender: _parseGender(json['gender']),
        age: json['age'] as int?,
        aadharNumber: json['aadhar_number'] as String? ??
            json['aadhaar_number'] as String?,
        photoUrl: json['photo_url'] as String?,
        farmsCount: json['farms_count'] as int? ?? 0,
      );

  static Gender? _parseGender(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      return Gender.values.byName(raw);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'name': name,
        'mobile_number': mobile,
        if (gender != null) 'gender': gender!.name,
        if (age != null) 'age': age,
        if (aadharNumber != null && aadharNumber!.isNotEmpty)
          'aadhar_number': aadharNumber,
        if (photoUrl != null) 'photo_url': photoUrl,
      };
}

class VisitLog {
  const VisitLog({
    required this.id,
    required this.farmId,
    required this.date,
    required this.durationMinutes,
    required this.visitedBy,
    this.report,
    this.photoUrls = const [],
    this.voiceNoteUrl,
  });

  final String id;
  final String farmId;
  final DateTime date;
  final int durationMinutes;
  final String visitedBy;
  final String? report;
  final List<String> photoUrls;
  final String? voiceNoteUrl;

  factory VisitLog.fromJson(Map<String, dynamic> json) {
    final visitedByRaw = json['visited_by'];
    final visitedBy = visitedByRaw is Map
        ? visitedByRaw['name'] as String? ?? ''
        : visitedByRaw as String? ?? '';

    final durationSeconds = json['duration_seconds'] as int?;
    final durationMinutes = json['duration_minutes'] as int? ??
        (durationSeconds != null ? (durationSeconds / 60).round() : 0);

    return VisitLog(
      id: json['id']?.toString() ?? json['visit_id']?.toString() ?? '',
      farmId: json['farm_id']?.toString() ?? '',
      date: DateTime.parse(
        (json['date'] ?? json['checkin_time']) as String,
      ),
      durationMinutes: durationMinutes,
      visitedBy: visitedBy,
      report: json['report'] as String?,
      photoUrls: (json['photos'] as List<dynamic>?)
              ?.map((e) {
                if (e is String) return e;
                if (e is Map) {
                  return e['photo_url']?.toString() ??
                      e['url']?.toString() ??
                      '';
                }
                return '';
              })
              .where((e) => e.isNotEmpty)
              .toList() ??
          (json['photo_urls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      voiceNoteUrl:
          json['voice_note'] as String? ?? json['voice_note_url'] as String?,
    );
  }
}

class Farm {
  const Farm({
    required this.id,
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.crop,
    required this.harvestDate,
    required this.harvestType,
    required this.totalAcres,
    required this.assignedExecutiveId,
    required this.assignedExecutiveName,
    required this.farmer,
    required this.status,
    this.onboardedById,
    this.onboardedByName,
    this.plantCount,
    this.assignedExecutives = const [],
    this.healthStatus,
    this.lastVisited,
    this.visitCooldownDays = 30,
    this.nextVisitAvailableAt,
    this.harvestStatus = HarvestStatus.upcoming,
    this.visitLogs = const [],
    this.distanceKm,
    this.photoUrls = const [],
    this.boundary = const [],
  });

  final String id;
  final String name;
  final String location;
  final double latitude;
  final double longitude;
  final String crop;
  final DateTime harvestDate;
  final String harvestType;
  final double totalAcres;
  final int? plantCount;
  final String assignedExecutiveId;
  final String assignedExecutiveName;
  final List<AssignedExecutive> assignedExecutives;
  final String? onboardedById;
  final String? onboardedByName;
  final Farmer farmer;
  final FarmVisitStatus status;

  /// Null when nobody has reported it. Never assume healthy.
  final FarmHealthStatus? healthStatus;
  final DateTime? lastVisited;
  final int visitCooldownDays;
  final DateTime? nextVisitAvailableAt;
  final HarvestStatus harvestStatus;
  final List<VisitLog> visitLogs;
  final double? distanceKm;
  final List<String> photoUrls;

  /// Land corners as (latitude, longitude). Empty when not drawn or not sent.
  final List<(double, double)> boundary;

  static final DateTime unsetHarvestDate =
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  bool get hasHarvestDate =>
      harvestDate.toUtc().millisecondsSinceEpoch !=
      unsetHarvestDate.millisecondsSinceEpoch;

  bool get isInVisitCooldown {
    if (status != FarmVisitStatus.visited) return false;
    final next = nextVisitAvailableAt;
    if (next == null) return false;
    return next.isAfter(DateTime.now());
  }

  bool get hasNoExecutive => team.isEmpty;

  /// Everyone who looks after the farm. Some replies only name one person.
  List<AssignedExecutive> get team => assignedExecutives.isNotEmpty
      ? assignedExecutives
      : [
          if (assignedExecutiveId.isNotEmpty)
            AssignedExecutive(
              id: assignedExecutiveId,
              name: assignedExecutiveName,
            ),
        ];

  /// Open for a visit now: never visited, one already started, or the wait
  /// since the last visit is over.
  bool get needsVisit => switch (status) {
        FarmVisitStatus.pending || FarmVisitStatus.ongoing => true,
        FarmVisitStatus.visited => !(nextVisitAvailableAt ??
                lastVisited?.add(Duration(days: visitCooldownDays)) ??
                DateTime(0))
            .isAfter(DateTime.now()),
        FarmVisitStatus.harvested || FarmVisitStatus.blocked => false,
      };

  int? get daysUntilNextVisit {
    final next = nextVisitAvailableAt;
    if (next == null) return null;
    final remaining = next.difference(DateTime.now());
    if (!remaining.isNegative &&
        remaining.inDays == 0 &&
        remaining.inHours > 0) {
      return 1;
    }
    if (remaining.isNegative) return null;
    return remaining.inDays;
  }

  factory Farm.fromUpcomingHarvest(Map<String, dynamic> json) {
    final harvestDate = _parseApiDate(json['harvest_date']);
    final harvestLabel = harvestDate != null
        ? 'Harvest: ${harvestDate.toIso8601String().split('T').first}'
        : '';
    return Farm(
      id: json['farm_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['farm_name'] as String? ?? json['name'] as String? ?? '',
      location: harvestLabel,
      latitude: 0,
      longitude: 0,
      crop: json['crop'] as String? ?? '',
      harvestDate: harvestDate ?? unsetHarvestDate,
      harvestType: json['harvest_type'] as String? ?? '',
      totalAcres: 0,
      assignedExecutiveId: '',
      assignedExecutiveName: '',
      farmer: const Farmer(id: '', name: '—', mobile: ''),
      status: FarmVisitStatus.pending,
    );
  }

  factory Farm.fromSummaryJson(Map<String, dynamic> json) => Farm(
        id: json['farm_id']?.toString() ?? json['id']?.toString() ?? '',
        name: json['farm_name'] as String? ?? json['name'] as String? ?? '',
        location: '',
        latitude: 0,
        longitude: 0,
        crop: json['crop'] as String? ?? '',
        harvestDate: _parseApiDate(json['harvest_date']) ?? unsetHarvestDate,
        harvestType: json['harvest_type'] as String? ?? '',
        totalAcres: 0,
        assignedExecutiveId: '',
        assignedExecutiveName: '',
        farmer: const Farmer(id: '', name: '—', mobile: ''),
        status: json['status'] is String
            ? _parseFarmVisitStatus(json['status'] as String)
            : FarmVisitStatus.pending,
        lastVisited: json['last_visited'] != null
            ? DateTime.parse(json['last_visited'] as String)
            : null,
        visitCooldownDays: json['visit_cooldown_days'] as int? ?? 30,
        nextVisitAvailableAt: json['next_visit_available_at'] != null
            ? DateTime.parse(json['next_visit_available_at'] as String)
            : null,
      );

  factory Farm.fromJson(Map<String, dynamic> json) {
    final locationObj = json['location'];
    double latitude = 0;
    double longitude = 0;
    String locationAddress = '';

    if (locationObj is Map) {
      final loc = Map<String, dynamic>.from(locationObj);
      latitude = (loc['lat'] as num?)?.toDouble() ?? 0;
      longitude = (loc['lng'] as num?)?.toDouble() ?? 0;
      locationAddress = loc['address'] as String? ?? '';
    } else if (locationObj is String) {
      locationAddress = locationObj;
    }

    // Always fall back to top-level API fields (location_lat / location_lng).
    if (latitude == 0 && longitude == 0) {
      latitude = (json['latitude'] as num?)?.toDouble() ??
          (json['location_lat'] as num?)?.toDouble() ??
          0;
      longitude = (json['longitude'] as num?)?.toDouble() ??
          (json['location_lng'] as num?)?.toDouble() ??
          0;
    }
    if (locationAddress.isEmpty) {
      locationAddress = json['location_address'] as String? ?? '';
    }

    final assignedExecutive = json['assigned_executive'];
    final assignedExecutivesRaw = json['assigned_executives'] as List<dynamic>?;
    final assignedExecutives = assignedExecutivesRaw
            ?.map((e) => AssignedExecutive.fromJson(e as Map<String, dynamic>))
            .toList() ??
        (assignedExecutive is Map
            ? [
                AssignedExecutive.fromJson(
                  assignedExecutive as Map<String, dynamic>,
                ),
              ]
            : <AssignedExecutive>[]);

    final assignedExecutiveId = json['assigned_executive_id']?.toString() ??
        assignedExecutives.firstOrNull?.id ??
        (assignedExecutive is Map
            ? assignedExecutive['id']?.toString()
            : null) ??
        '';
    final assignedExecutiveName = json['assigned_executive_name'] as String? ??
        assignedExecutives.firstOrNull?.name ??
        (assignedExecutive is Map
            ? assignedExecutive['name'] as String?
            : null) ??
        '';

    final onboardedBy = json['onboarded_by'];
    final onboardedById = onboardedBy is Map
        ? onboardedBy['id']?.toString()
        : json['onboarded_by_id']?.toString();
    final onboardedByName = onboardedBy is Map
        ? onboardedBy['name'] as String?
        : json['onboarded_by_name'] as String?;

    final farmerJson = json['farmer'];
    final farmer = farmerJson is Map<String, dynamic>
        ? Farmer.fromJson(farmerJson)
        : const Farmer(id: '', name: '—', mobile: '');

    return Farm(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      location: locationAddress,
      latitude: latitude,
      longitude: longitude,
      crop: json['crop'] as String? ?? '',
      harvestDate: _parseApiDate(json['harvest_date']) ?? unsetHarvestDate,
      harvestType: json['harvest_type'] as String? ?? '',
      totalAcres: (json['total_acres'] as num?)?.toDouble() ?? 0,
      plantCount: json['plant_count'] as int?,
      assignedExecutiveId: assignedExecutiveId,
      assignedExecutiveName: assignedExecutiveName,
      assignedExecutives: assignedExecutives,
      onboardedById: onboardedById,
      onboardedByName: onboardedByName,
      farmer: farmer,
      status: json['status'] is String
          ? _parseFarmVisitStatus(json['status'] as String)
          : FarmVisitStatus.pending,
      healthStatus: json['health_status'] is String
          ? FarmHealthStatus.values.byName(json['health_status'] as String)
          : null,
      lastVisited: json['last_visited'] != null
          ? DateTime.parse(json['last_visited'] as String)
          : null,
      visitCooldownDays: json['visit_cooldown_days'] as int? ?? 30,
      nextVisitAvailableAt: json['next_visit_available_at'] != null
          ? DateTime.parse(json['next_visit_available_at'] as String)
          : null,
      harvestStatus: HarvestStatus.upcoming,
      visitLogs: (json['visit_logs'] as List<dynamic>?)
              ?.map((e) => VisitLog.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      photoUrls: (json['photos'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          (json['photo_urls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      boundary: boundaryFromGeoJson(json['boundary_geojson']),
    );
  }

  /// Parses API date / datetime values without inventing "today".
  static DateTime? _parseApiDate(dynamic value) {
    if (value == null) return null;
    final raw = value.toString().trim();
    if (raw.isEmpty || raw == 'null') return null;
    try {
      if (raw.length == 10) {
        return DateTime.parse('${raw}T00:00:00');
      }
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  static FarmVisitStatus _parseFarmVisitStatus(String value) {
    switch (value) {
      case 'pending_visit':
      case 'pending':
        return FarmVisitStatus.pending;
      case 'ongoing':
      case 'in_progress':
        return FarmVisitStatus.ongoing;
      case 'visited':
        return FarmVisitStatus.visited;
      case 'harvested':
        return FarmVisitStatus.harvested;
      case 'blocked':
        return FarmVisitStatus.blocked;
      default:
        return FarmVisitStatus.pending;
    }
  }

  Farm copyWith({
    FarmVisitStatus? status,
    DateTime? lastVisited,
    int? visitCooldownDays,
    DateTime? nextVisitAvailableAt,
    DateTime? harvestDate,
    List<VisitLog>? visitLogs,
    double? distanceKm,
    HarvestStatus? harvestStatus,
    FarmHealthStatus? healthStatus,
    List<AssignedExecutive>? assignedExecutives,
  }) =>
      Farm(
        id: id,
        name: name,
        location: location,
        latitude: latitude,
        longitude: longitude,
        crop: crop,
        harvestDate: harvestDate ?? this.harvestDate,
        harvestType: harvestType,
        totalAcres: totalAcres,
        plantCount: plantCount,
        assignedExecutiveId: assignedExecutives == null
            ? assignedExecutiveId
            : assignedExecutives.firstOrNull?.id ?? '',
        assignedExecutiveName: assignedExecutives == null
            ? assignedExecutiveName
            : assignedExecutives.firstOrNull?.name ?? '',
        assignedExecutives: assignedExecutives ?? this.assignedExecutives,
        onboardedById: onboardedById,
        onboardedByName: onboardedByName,
        farmer: farmer,
        status: status ?? this.status,
        healthStatus: healthStatus ?? this.healthStatus,
        lastVisited: lastVisited ?? this.lastVisited,
        visitCooldownDays: visitCooldownDays ?? this.visitCooldownDays,
        nextVisitAvailableAt: nextVisitAvailableAt ?? this.nextVisitAvailableAt,
        harvestStatus: harvestStatus ?? this.harvestStatus,
        visitLogs: visitLogs ?? this.visitLogs,
        distanceKm: distanceKm ?? this.distanceKm,
        photoUrls: photoUrls,
        boundary: boundary,
      );
}

class FarmFilter {
  const FarmFilter({
    this.search = '',
    this.sortOrder = SortOrder.nearbyToFarthest,
    this.assignedExecutiveId,
    this.status,
    this.page = 1,
    this.pageSize = 50,
  });

  final String search;
  final SortOrder sortOrder;
  final String? assignedExecutiveId;
  final FarmVisitStatus? status;
  final int page;
  final int pageSize;

  FarmFilter copyWith({
    String? search,
    SortOrder? sortOrder,
    String? assignedExecutiveId,
    FarmVisitStatus? status,
    bool clearStatus = false,
    int? page,
    int? pageSize,
  }) =>
      FarmFilter(
        search: search ?? this.search,
        sortOrder: sortOrder ?? this.sortOrder,
        assignedExecutiveId: assignedExecutiveId ?? this.assignedExecutiveId,
        status: clearStatus ? null : (status ?? this.status),
        page: page ?? this.page,
        pageSize: pageSize ?? this.pageSize,
      );
}

class OnboardFarmRequest {
  const OnboardFarmRequest({
    required this.farmName,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.crop,
    required this.harvestDate,
    required this.harvestType,
    required this.totalAcres,
    required this.plantCount,
    required this.farmerName,
    required this.farmerMobile,
    required this.farmerGender,
    required this.farmerAge,
    required this.farmerAadhar,
    this.boundaryGeojson,
    this.photoPaths = const [],
  });

  final String farmName;
  final String location;
  final double latitude;
  final double longitude;
  final String crop;
  final DateTime harvestDate;
  final String harvestType;
  final double totalAcres;
  final int plantCount;
  final String farmerName;
  final String farmerMobile;
  final Gender farmerGender;
  final int farmerAge;
  final String farmerAadhar;
  final Map<String, dynamic>? boundaryGeojson;
  final List<String> photoPaths;

  Map<String, dynamic> toJson({List<String>? uploadedPhotos}) => {
        'name': farmName,
        'location_lat': latitude,
        'location_lng': longitude,
        'location_address': location,
        'crop': crop,
        'harvest_date': harvestDate.toIso8601String().split('T').first,
        'harvest_type': harvestType,
        'total_acres': totalAcres,
        'plant_count': plantCount,
        if (boundaryGeojson != null) 'boundary_geojson': boundaryGeojson,
        if (uploadedPhotos != null && uploadedPhotos.isNotEmpty)
          'photos': uploadedPhotos,
        'farmer': {
          'name': farmerName,
          'mobile_number': farmerMobile,
          'gender': farmerGender.name,
          'age': farmerAge,
          'aadhar_number': farmerAadhar,
        },
      };
}
