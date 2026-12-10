import "package:flutter/foundation.dart";
import "package:pwa/constants/strings.dart";
import "package:pwa/utils/data.dart";
import "package:pwa/utils/functions.dart";

String _reviewDeviceForUserModel() {
  if (kIsWeb) {
    return "huawei";
  }
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      return "ios";
    case TargetPlatform.android:
      return "android";
    default:
      return "huawei";
  }
}

bool _shouldMaskProviderRoleForReviewMode() {
  final reviewVersionKey = switch (_reviewDeviceForUserModel()) {
    "ios" => "disable_ibn",
    "huawei" => "disable_hbn",
    "android" => "disable_gbn",
    _ => null,
  };
  if (reviewVersionKey == null || AppStrings.homeSettingsObject == null) {
    return false;
  }
  return "${AppStrings.homeSettingsObject?[reviewVersionKey]}" == versionCode;
}

class User {
  int? id;
  int? branchID;
  int? prevBranchID;
  int? actualBranchID;
  int? versionCodeInstalled;
  String? devicePlatform;
  String? code;
  String? licenseNumber;
  String? franchiseNumber;
  String? name;
  String? partnerName;
  String? email;
  String? phone;
  String? rawPhone;
  String? countryCode;
  DateTime? createdAt;
  String? photo;
  List<String>? bookingServices;
  String? branchName;
  String? prevBranchName;
  String? walletAddress;
  String? cPhoto;
  String? idUrl;
  int? cancelCount;
  double? lat;
  double? lng;
  double? partnerLat;
  double? partnerLng;
  double? rating;
  bool? isTest;
  bool? isProvider;
  bool? rawIsProvider;
  int? maxCancelCount;
  bool? isVerified;
  bool isSuspended;
  bool isActive;
  bool isOnline;

  User({
    this.id,
    this.branchID,
    this.prevBranchID,
    this.actualBranchID,
    this.versionCodeInstalled = 0,
    this.devicePlatform,
    this.code,
    this.licenseNumber,
    this.franchiseNumber,
    this.name,
    this.partnerName,
    this.email,
    this.phone,
    this.rawPhone,
    this.countryCode,
    this.createdAt,
    this.photo,
    this.bookingServices,
    this.branchName,
    this.prevBranchName,
    this.walletAddress,
    this.cPhoto,
    this.idUrl,
    this.cancelCount,
    this.lat,
    this.lng,
    this.partnerLat,
    this.partnerLng,
    this.rating,
    this.isTest,
    this.isProvider,
    this.rawIsProvider,
    this.maxCancelCount,
    this.isVerified,
    this.isSuspended = false,
    this.isActive = true,
    this.isOnline = false,
  });

  factory User.fromJson(Map<String, dynamic>? json) {
    try {
      if (showParseText) {}
      final parsedIsProvider = parseBool(
        json?["is_provider"] ?? json?["is_prv"],
        "is_provider",
      );
      return User(
        id: parseInt(
          json?["id"],
          "id",
        ),
        branchID: parseInt(
          json?["branch_id"] ?? json?["curr_area_id"],
          "curr_area_id",
        ),
        prevBranchID: parseInt(
          json?["prev_branch_id"] ?? json?["last_area_id"],
          "last_area_id",
        ),
        actualBranchID: parseInt(
          json?["actual_branch_id"] ?? json?["real_area_id"],
          "real_area_id",
        ),
        versionCodeInstalled: parseInt(
              json?["version_code_installed"],
              "version_code_installed",
            ) ??
            0,
        devicePlatform: parseString(
          json?["device_platform"],
          "device_platform",
        ),
        code: parseString(
          json?["code"] ?? json?["referral_code"],
          "referral_code",
        ),
        licenseNumber: parseString(
          json?["license_number"] ?? json?["d_license_number"],
          "d_license_number",
        ),
        franchiseNumber: parseString(
          json?["franchise_number"],
          "franchise_number",
        ),
        name: parseString(
          json?["name"],
          "name",
        ),
        partnerName: parseString(json?["partner_name"], "partner_name"),
        email: parseString(
          json?["email"],
          "email",
        ),
        phone: parseString(
          json?["phone"] ?? json?["plus_phone"],
          "plus_phone",
        ),
        rawPhone: parseString(
          json?["raw_phone"] ?? json?["zero_phone"],
          "zero_phone",
        ),
        walletAddress: parseString(
          json?["wallet_address"] ?? json?["load_address"],
          "load_address",
        ),
        countryCode: parseString(
          json?["country_code"] ?? json?["area_code"],
          "area_code",
        ),
        createdAt: parseDateTime(
          json?["created_at"],
          "created_at",
        ),
        photo: parseString(
          json?["photo"] ?? json?["real_photo"],
          "real_photo",
        ),
        bookingServices: parseList<String>(
          json?["booking_services"] ?? json?["features"],
          "features",
          transform: (x) => x.toString(),
        ),
        branchName: parseString(
          json?["branch_name"] ?? json?["curr_area_name"],
          "curr_area_name",
        ),
        prevBranchName: parseString(
          json?["prev_branch_name"] ?? json?["last_area_name"],
          "last_area_name",
        ),
        cPhoto: parseString(
          json?["customizable_photo"] ?? json?["custom_photo"],
          "custom_photo",
        ),
        idUrl: parseString(
          json?["id_url"] ?? json?["id_photo"],
          "id_photo",
        ),
        cancelCount: parseInt(
          json?["cancel_count"] ?? json?["cancellations"],
          "cancellations",
        ),
        lat: parseDouble(
          json?["lat"],
          "lat",
        ),
        lng: parseDouble(
          json?["lng"],
          "lng",
        ),
        partnerLat: double.tryParse(json?["partner_lat"]?.toString() ?? ""),
        partnerLng: double.tryParse(json?["partner_lng"]?.toString() ?? ""),
        rating: parseDouble(
          json?["rating"],
          "rating",
        ),
        isTest: parseBool(
          json?["is_test"] ?? json?["is_dev"],
          "is_dev",
        ),
        isProvider:
            _shouldMaskProviderRoleForReviewMode() ? false : parsedIsProvider,
        rawIsProvider: parsedIsProvider,
        maxCancelCount: parseInt(
          json?["max_cancel_count"] ?? json?["cancellation_limit"],
          "cancellation_limit",
        ),
        isVerified: parseBool(
          json?["is_verified"] ?? json?["is_kyc"],
          "is_kyc",
        ),
        isSuspended: parseBool(
          json?["is_suspended"] ?? json?["is_sus"],
          "is_sus",
        ),
        isActive: parseBool(
          json?["is_active"] ?? json?["is_act"],
          "is_act",
        ),
        isOnline: parseBool(
          json?["is_online"] ?? json?["is_onl"],
          "is_onl",
        ),
      );
    } catch (e) {
      if (showParseText) {}
      return User();
    }
  }

  Map<String, dynamic> toJson() => {
        "id": id,
        "branch_id": branchID,
        "curr_area_id": branchID,
        "last_area_id": prevBranchID,
        "real_area_id": actualBranchID,
        "prev_branch_id": prevBranchID,
        "actual_branch_id": actualBranchID,
        "version_code_installed": versionCodeInstalled ?? 0,
        "device_platform": devicePlatform,
        "code": code,
        "referral_code": code,
        "license_number": licenseNumber,
        "d_license_number": licenseNumber,
        "franchise_number": franchiseNumber,
        "name": name,
        "partner_name": partnerName,
        "email": email,
        "phone": phone,
        "plus_phone": phone,
        "raw_phone": rawPhone,
        "zero_phone": rawPhone,
        "area_code": countryCode,
        "country_code": countryCode,
        "created_at": createdAt?.toIso8601String(),
        "photo": photo,
        "real_photo": photo,
        "features": bookingServices,
        "booking_services": bookingServices,
        "branch_name": branchName,
        "curr_area_name": branchName,
        "last_area_name": prevBranchName,
        "prev_branch_name": prevBranchName,
        "load_address": walletAddress,
        "wallet_address": walletAddress,
        "custom_photo": cPhoto,
        "customizable_photo": cPhoto,
        "id_url": idUrl,
        "id_photo": idUrl,
        "cancel_count": cancelCount,
        "cancellations": cancelCount,
        "lat": lat,
        "lng": lng,
        "partner_lat": partnerLat,
        "partner_lng": partnerLng,
        "rating": rating,
        "is_dev": isBool(isTest),
        "is_test": isBool(isTest),
        "is_provider": isBool(rawIsProvider ?? isProvider),
        "is_prv": isBool(rawIsProvider ?? isProvider),
        "max_cancel_count": maxCancelCount,
        "cancellation_limit": maxCancelCount,
        "is_kyc": isBool(isVerified),
        "is_verified": isBool(isVerified),
        "is_sus": isBool(isSuspended),
        "is_suspended": isBool(isSuspended),
        "is_act": isBool(isActive),
        "is_active": isBool(isActive),
        "is_onl": isBool(isOnline),
        "is_online": isBool(isOnline),
      };
}
