import 'dart:math';
import 'dart:convert';
import 'package:pwa/utils/data.dart';
import 'package:pwa/constants/api.dart';
import 'package:singleton/singleton.dart';
import 'package:pwa/utils/functions.dart';
import 'package:pwa/constants/strings.dart';
import 'package:pwa/models/address.model.dart';
import 'package:pwa/services/http.service.dart';
import 'package:pwa/models/coordinates.model.dart';
import 'package:pwa/models/api_response.model.dart';
import 'package:pwa/services/connection_banner.service.dart';
import 'package:pwa/utils/map_types.dart' as gmaps;

class GeocoderService extends HttpService {
  factory GeocoderService() => Singleton.lazy(() => GeocoderService._());

  GeocoderService._();

  static const _backrideApi = "https://backrideph.online/api";

  bool get _prefersBackride {
    final configured = AppStrings.appSettingsObject?["strings"][useExt];
    if (configured != null) return isBool(configured);

    return !Api.isLocalBackend && !ConnectionBannerService.isServerBannerVisible;
  }

  Future<T?> _resolve<T>({
    required String localEndpoint,
    required String backrideEndpoint,
    required Map<String, dynamic> queryParameters,
    required T? Function(ApiResponse response, bool backride) readResult,
  }) async {
    final backrideFirst = _prefersBackride;
    for (final backride in [backrideFirst, !backrideFirst]) {
      try {
        final response = await get(
          backride ? backrideEndpoint : localEndpoint,
          queryParameters: queryParameters,
          includeHeaders: !backride,
        );
        final parsed = ApiResponse.fromResponse(response);
        if (parsed.allGood) {
          final result = readResult(parsed, backride);
          if (result != null) return result;
        }
      } catch (_) {
        // Try the other provider if the request or its payload is unusable.
      }
    }
    return null;
  }

  List<Address> _readAddresses(ApiResponse response) {
    final addresses = <Address>[];
    for (final row in response.data.whereType<Map<String, dynamic>>()) {
      try {
        final address = Address.fromServerMap(row);
        if (!isReadableAddress(address.addressLine)) continue;

        final placeId = row["place_id"];
        if (placeId is String && placeId.isNotEmpty) {
          address.gMapPlaceId = placeId;
        }
        addresses.add(address);
      } catch (_) {
        // Ignore individual malformed results.
      }
    }
    return addresses;
  }

  Future<List<Address>> findAddressesFromCoordinates(
    Coordinates coordinates,
  ) async {
    var localPins = <Address>[];
    final addresses = await _resolve<List<Address>>(
      localEndpoint: Api.geoCoordinates,
      backrideEndpoint: "$_backrideApi/geocoder/forward",
      queryParameters: {
        "lat": coordinates.latitude,
        "lng": coordinates.longitude,
      },
      readResult: (response, backride) {
        final results = _readAddresses(response);
        if (results.isEmpty) return null;

        final body = response.body;
        if (!backride && body is Map && body["source"] == "local-pin") {
          localPins = results;
          return null;
        }
        return results;
      },
    );
    return addresses ?? localPins;
  }

  bool isReadableAddress(String? address) {
    if (address == null || address.trim().isEmpty) return false;
    final plusCodePattern = RegExp(
        r'^[23456789CFGHJMPQRVWX]{4,}\+?[23456789CFGHJMPQRVWX]{2,}',
        caseSensitive: false);
    final coordinatePattern = RegExp(r'^-?\d+(\.\d+)?,\s*-?\d+(\.\d+)?$');
    if (plusCodePattern.hasMatch(address.trim().split(',').first)) return false;
    if (coordinatePattern.hasMatch(address.trim())) return false;
    return true;
  }

  Future<List<Address>> findAddressesFromQuery(String keyword) async {
    final location = initLatLng;
    final results = await _resolve<List<Address>>(
      localEndpoint: Api.geoAddresses,
      backrideEndpoint: "$_backrideApi/geocoder/reserve",
      queryParameters: {
        "keyword": keyword,
        if (location != null) "location": "${location.lat},${location.lng}",
      },
      readResult: (response, _) {
        final addresses = _readAddresses(response);
        return addresses.isEmpty ? null : addresses;
      },
    );
    return results ?? [];
  }

  Future<Address> fetchPlaceDetails(Address address) async {
    final placeId = address.gMapPlaceId;
    if (placeId == null || placeId.isEmpty) return address;

    final details = await _resolve<Address>(
      localEndpoint: Api.geoPlaceDetails,
      backrideEndpoint: "$_backrideApi/geocoder/reserve",
      queryParameters: {"place_id": placeId},
      readResult: (response, _) {
        final body = response.body;
        if (body is! Map<String, dynamic>) return null;

        final result = Address.fromServerMap(body);
        return isReadableAddress(result.addressLine) ? result : null;
      },
    );
    return details ?? address;
  }

  Future<List<List<double>>> getPolyline(
    gmaps.LatLng pointA,
    gmaps.LatLng pointB,
    String purpose,
  ) async {
    final points = await _resolve<List<List<double>>>(
      localEndpoint: Api.geoPolylines,
      backrideEndpoint: "$_backrideApi/polylines",
      queryParameters: {
        "purpose": purpose,
        "origin": "${pointA.lat},${pointA.lng}",
        "destination": "${pointB.lat},${pointB.lng}",
      },
      readResult: (response, _) {
        final body = response.body;
        if (body is! Map) return null;

        final encoded = body["data"];
        if (encoded is! String || encoded.isEmpty) return null;
        final decoded = decodeEncodedPolyline(encoded);
        return decoded.isEmpty ? null : decoded;
      },
    );
    return points ?? [];
  }

  List<List<double>> decodeEncodedPolyline(String encoded) {
    try {
      encoded = jsonDecode('"$encoded"');
    } catch (_) {}
    try {
      encoded = Uri.decodeFull(encoded);
    } catch (_) {}
    List<List<double>> poly = [];
    int index = 0;
    final int len = encoded.length;
    double lat = 0.0;
    double lng = 0.0;
    while (index < len) {
      double result = 0.0;
      int shift = 0;
      int b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result += (b & 0x1F) * pow(2, shift);
        shift += 5;
      } while (b >= 0x20);
      double dlat =
          (result % 2 != 0) ? -(result / 2 + 1).floorToDouble() : (result / 2);
      lat += dlat;
      result = 0.0;
      shift = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result += (b & 0x1F) * pow(2, shift);
        shift += 5;
      } while (b >= 0x20);
      double dlng =
          (result % 2 != 0) ? -(result / 2 + 1).floorToDouble() : (result / 2);
      lng += dlng;
      poly.add([lat, lng]);
    }
    if (poly.isEmpty) return [];
    final isPolyline6 = poly.any(
      (p) => p[0].abs() > 9e6 || p[1].abs() > 18e6,
    );
    final precision = isPolyline6 ? 1e6 : 1e5;
    return poly.map((p) => [p[0] / precision, p[1] / precision]).toList();
  }
}
