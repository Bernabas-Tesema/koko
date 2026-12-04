import '../core/api/api_client.dart';
import '../core/api/api_config.dart';
import '../models/driver_models.dart';
import 'package:latlong2/latlong.dart';

class DriverRepository {
  DriverRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<DeliveryJob>> fetchAvailableOffers() async {
    if (!ApiConfig.useRemoteApi) throw UnsupportedError('Remote API disabled');
    final data = await _client.get('/drivers/offers/');
    final list = data is List ? data : <dynamic>[];
    return list.map((e) => _jobFromJson(Map<String, dynamic>.from(e as Map), offer: true)).toList();
  }

  Future<DeliveryJob> claimOffer(String orderId) async {
    if (!ApiConfig.useRemoteApi) throw UnsupportedError('Remote API disabled');
    final data = await _client.post('/drivers/claim/$orderId/');
    return _jobFromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<DeliveryJob> acceptAssigned(String orderId) async {
    if (!ApiConfig.useRemoteApi) throw UnsupportedError('Remote API disabled');
    final data = await _client.post('/drivers/accept/$orderId/');
    return _jobFromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> declineOffer(String orderId, {String reason = ''}) async {
    if (!ApiConfig.useRemoteApi) throw UnsupportedError('Remote API disabled');
    await _client.post('/drivers/reject/$orderId/', body: {'reason': reason});
  }

  Future<DeliveryJob?> fetchCurrent() async {
    if (!ApiConfig.useRemoteApi) throw UnsupportedError('Remote API disabled');
    final data = await _client.get('/drivers/current/');
    if (data == null) return null;
    return _jobFromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<DeliveryJob> updateStatus(
    String orderId,
    DeliveryStatus status, {
    String note = '',
    String? deliveryPin,
  }) async {
    if (!ApiConfig.useRemoteApi) throw UnsupportedError('Remote API disabled');
    final body = <String, dynamic>{
      'status': status.apiCode,
      'note': note,
    };
    if (deliveryPin != null) body['delivery_pin'] = deliveryPin;
    final data = await _client.post('/drivers/orders/$orderId/status/', body: body);
    return _jobFromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> sendGps({
    required double lat,
    required double lng,
    String? orderId,
  }) async {
    if (!ApiConfig.useRemoteApi) return;
    await _client.post('/drivers/gps/', body: {
      'lat': lat,
      'lng': lng,
      if (orderId != null) 'order_id': orderId,
    });
  }

  Future<void> setAvailability(bool online) async {
    if (!ApiConfig.useRemoteApi) return;
    await _client.post('/drivers/availability/', body: {
      'status': online ? 'online' : 'offline',
    });
  }

  DeliveryJob _jobFromJson(Map<String, dynamic> m, {bool offer = false}) {
    final restaurant = m['restaurant'] is Map ? Map<String, dynamic>.from(m['restaurant'] as Map) : null;
    final itemsRaw = (m['items'] as List?) ?? const [];
    final items = itemsRaw
        .map((e) {
          final i = Map<String, dynamic>.from(e as Map);
          return DeliveryLineItem(
            name: '${i['food_name'] ?? i['name'] ?? 'Item'}',
            quantity: asInt(i['quantity']) ?? 1,
          );
        })
        .toList();

    double lat(dynamic v, double fallback) => asDouble(v) ?? fallback;
    final pickupLat = lat(restaurant?['latitude'] ?? m['restaurant_latitude'], 6.0267);
    final pickupLng = lat(restaurant?['longitude'] ?? m['restaurant_longitude'], 37.5565);
    final dropLat = lat(m['delivery_latitude'], 6.0368);
    final dropLng = lat(m['delivery_longitude'], 37.5482);

    final status = DeliveryStatus.fromApi('${m['status'] ?? (offer ? 'ready' : 'driver_assigned')}');
    final phone = offer ? '' : '${m['customer_phone'] ?? ''}';

    return DeliveryJob(
      id: '${m['id']}',
      orderNumber: '${m['order_number'] ?? ''}',
      restaurantName: '${m['restaurant_name'] ?? restaurant?['name'] ?? 'Restaurant'}',
      pickupAddress: '${m['restaurant_address'] ?? restaurant?['address'] ?? ''}',
      dropoffArea: '${m['delivery_area'] ?? m['dropoff_area'] ?? 'Arba Minch'}',
      dropoffAddress: offer
          ? '${m['delivery_area'] ?? 'Delivery area'}'
          : '${m['delivery_address'] ?? ''}',
      feeEtb: asDouble(m['driver_compensation']) ??
          asDouble(m['delivery_fee']) ??
          25,
      distanceKm: asDouble(m['estimated_distance_km']) ?? 2.5,
      etaMinutes: asInt(m['estimated_minutes']) ?? 25,
      pickup: LatLng(pickupLat, pickupLng),
      dropoff: LatLng(dropLat, dropLng),
      customerName: offer ? '' : '${m['customer_name'] ?? ''}',
      customerPhone: phone,
      restaurantPhone: '${m['restaurant_phone'] ?? ''}',
      notes: '${m['notes'] ?? ''}',
      pickupNotes: '${m['pickup_notes'] ?? ''}',
      status: status,
      requiresPod: m['requires_delivery_pin'] == true ||
          (m['delivery_pin'] != null && '${m['delivery_pin']}'.isNotEmpty),
      items: items,
      cashToCollect: asDouble(m['cash_to_collect']) ??
          (const {'cash', 'cod'}.contains('${m['payment_method'] ?? ''}'.toLowerCase())
              ? (asDouble(m['total_amount']) ??
                  asDouble(m['total']) ??
                  0)
              : 0),
    );
  }
}
