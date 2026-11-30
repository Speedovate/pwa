import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pwa/constants/api.dart';
import 'package:pwa/constants/strings.dart';
import 'package:pwa/models/coordinates.model.dart';
import 'package:pwa/services/geocoder.service.dart';
import 'package:rx_shared_preferences/rx_shared_preferences.dart';

const _backrideForward = 'https://backrideph.online/api/geocoder/forward';
const _backrideSearch = 'https://backrideph.online/api/geocoder/reserve';
const _localReverse = '${Api.baseUrl}${Api.geoCoordinates}';
const _localSearch = '${Api.baseUrl}${Api.geoAddresses}';
final _coordinates = Coordinates(9.7392, 118.7322);

Map<String, Object?> _response(String name, {String? source}) => {
      if (source != null) 'source': source,
      'data': [
        {
          'formatted_address': name,
          'geometry': {
            'location': {'lat': 9.7392, 'lng': 118.7322},
          },
        },
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  late GeocoderService service;
  late List<RequestOptions> calls;

  void configure(
    bool useExt,
    Map<String, ({int status, Object data})> responses,
  ) {
    AppStrings.appSettingsObject = {
      'strings': {'enableFatchByLocation': useExt},
    };
    service.dio = Dio(BaseOptions(validateStatus: (_) => true));
    service.dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        calls.add(options);
        final result = responses[options.uri.toString().split('?').first];
        if (result == null) {
          handler.reject(DioException(requestOptions: options));
          return;
        }
        handler.resolve(Response(
          requestOptions: options,
          statusCode: result.status,
          data: result.data,
        ));
      },
    ));
  }

  List<String> calledUrls() =>
      calls.map((call) => call.uri.toString().split('?').first).toList();

  setUp(() {
    service = GeocoderService();
    calls = [];
  });

  tearDown(() {
    AppStrings.appSettingsObject = null;
    service.dio.close(force: true);
  });

  test('useExt true selects Backride before the local backend', () async {
    configure(true, {
      _backrideForward: (status: 200, data: _response('Backride address')),
    });

    final result = await service.findAddressesFromCoordinates(_coordinates);

    expect(result.single.addressLine, 'Backride address');
    expect(calledUrls(), [_backrideForward]);
    expect(calls.single.headers.containsKey('authorization'), isFalse);
  });

  test('useExt false keeps a real local address without calling Backride',
      () async {
    configure(false, {
      _localReverse: (status: 200, data: _response('Local address')),
    });

    final result = await service.findAddressesFromCoordinates(_coordinates);

    expect(result.single.addressLine, 'Local address');
    expect(calledUrls(), [_localReverse]);
  });

  test('a local map pin gives Backride a chance to resolve the address',
      () async {
    configure(false, {
      _localReverse: (
        status: 200,
        data: _response('Map pin in Puerto Princesa', source: 'local-pin'),
      ),
      _backrideForward: (status: 200, data: _response('Backride address')),
    });

    final result = await service.findAddressesFromCoordinates(_coordinates);

    expect(result.single.addressLine, 'Backride address');
    expect(calledUrls(), [_localReverse, _backrideForward]);
  });

  test('the pin stays usable if Backride is unavailable', () async {
    configure(true, {
      _backrideForward: (status: 403, data: {'message': 'Unavailable'}),
      _localReverse: (
        status: 200,
        data: _response('Map pin in Puerto Princesa', source: 'local-pin'),
      ),
    });

    final result = await service.findAddressesFromCoordinates(_coordinates);

    expect(result.single.addressLine, 'Map pin in Puerto Princesa');
    expect(calledUrls(), [_backrideForward, _localReverse]);
  });

  test('empty address search results fall back to Backride', () async {
    configure(false, {
      _localSearch: (status: 200, data: {'data': []}),
      _backrideSearch: (status: 200, data: _response('Backride landmark')),
    });

    final result = await service.findAddressesFromQuery('City Hall');

    expect(result.single.addressLine, 'Backride landmark');
    expect(calledUrls(), [_localSearch, _backrideSearch]);
    expect(calls.last.headers.containsKey('authorization'), isFalse);
  });
}
