import '../core/api/api_client.dart';
import '../core/api/api_config.dart';
import '../models/business_models.dart';

/// BUSINESS_OWNER scoped repository — talks to Django when [ApiConfig.useRemoteApi].
class BusinessRepository {
  BusinessRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  Future<List<BusinessOrder>> fetchOrders({String? status}) async {
    if (!ApiConfig.useRemoteApi) {
      throw UnsupportedError('Remote API disabled');
    }
    final query = <String, String>{'page_size': '50'};
    if (status != null) query['status'] = status;
    final data = await _client.get('/orders/', query: query);
    final list = data is Map && data['results'] is List
        ? data['results'] as List
        : data is List
            ? data
            : <dynamic>[];
    return list.map((e) => _orderFromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<BusinessOrder> updateOrderStatus(
    String orderId,
    BusinessOrderStatus status, {
    String note = '',
  }) async {
    if (!ApiConfig.useRemoteApi) {
      throw UnsupportedError('Remote API disabled');
    }
    final data = await _client.post(
      '/orders/$orderId/status/',
      body: {'status': status.apiCode, 'note': note},
    );
    return _orderFromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Map<String, dynamic>> fetchSales({required String period}) async {
    if (!ApiConfig.useRemoteApi) {
      throw UnsupportedError('Remote API disabled');
    }
    return Map<String, dynamic>.from(
      await _client.get('/analytics/sales/$period/') as Map,
    );
  }

  Future<List<Map<String, dynamic>>> fetchTopFoods({String period = 'monthly'}) async {
    if (!ApiConfig.useRemoteApi) {
      throw UnsupportedError('Remote API disabled');
    }
    final data = await _client.get('/analytics/top/foods/', query: {'period': period});
    return (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<List<BusinessNotification>> fetchNotifications() async {
    if (!ApiConfig.useRemoteApi) {
      throw UnsupportedError('Remote API disabled');
    }
    final data = await _client.get('/notifications/');
    final list = data is Map && data['results'] is List
        ? data['results'] as List
        : data is List
            ? data
            : <dynamic>[];
    return list.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return BusinessNotification(
        id: '${m['id']}',
        title: '${m['title'] ?? ''}',
        body: '${m['body'] ?? ''}',
        type: '${m['data']?['type'] ?? m['type'] ?? 'general'}',
        createdAt: DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
        read: m['is_read'] == true,
        orderId: m['data']?['order_id']?.toString(),
      );
    }).toList();
  }

  /// The owner's restaurant (first one), or null when none exists yet.
  Future<Map<String, dynamic>?> fetchMyRestaurant() async {
    if (!ApiConfig.useRemoteApi) return null;
    final data = await _client.get('/restaurants/mine/');
    final list = data is Map && data['results'] is List ? data['results'] as List : (data is List ? data : const []);
    return list.isEmpty ? null : Map<String, dynamic>.from(list.first as Map);
  }

  Future<void> setRestaurantOpen(String restaurantId, bool open) async {
    if (!ApiConfig.useRemoteApi) return;
    await _client.post(
      open ? '/restaurants/$restaurantId/open/' : '/restaurants/$restaurantId/close/',
    );
  }

  BusinessOrder _orderFromJson(Map<String, dynamic> m) {
    final itemsRaw = (m['items'] as List?) ?? const [];
    final items = itemsRaw.map((raw) {
      final i = Map<String, dynamic>.from(raw as Map);
      final customs = i['customizations'];
      return BusinessOrderLineItem(
        name: '${i['food_name'] ?? i['name'] ?? 'Item'}',
        quantity: asInt(i['quantity']) ?? 1,
        unitPrice: asDouble(i['unit_price']) ?? 0,
        customizations: customs is Map
            ? customs.entries.map((e) => '${e.key}: ${e.value}').join(', ')
            : '$customs',
      );
    }).toList();

    final payment = m['payment'] is Map ? Map<String, dynamic>.from(m['payment'] as Map) : null;
    final history = (m['status_history'] as List?) ?? const [];
    final timeline = history
        .map((h) {
          final row = Map<String, dynamic>.from(h as Map);
          return '${row['status']}${row['note'] != null && '${row['note']}'.isNotEmpty ? ' · ${row['note']}' : ''}';
        })
        .toList();

    return BusinessOrder(
      id: '${m['id']}',
      orderNumber: '${m['order_number'] ?? ''}',
      customerName: '${m['customer_name'] ?? 'Customer'}',
      customerPhone: '${m['customer_phone'] ?? ''}',
      deliveryAddress: '${m['delivery_address'] ?? ''}',
      items: items.isEmpty
          ? [
              BusinessOrderLineItem(
                name: 'Order items',
                quantity: asInt(m['item_count']) ?? 1,
                unitPrice: asDouble(m['subtotal']) ??
                    asDouble(m['total_amount']) ??
                    0,
              ),
            ]
          : items,
      subtotal: asDouble(m['subtotal']) ?? 0,
      deliveryFee: asDouble(m['delivery_fee']) ?? 0,
      discount: asDouble(m['discount_amount']) ?? 0,
      tax: asDouble(m['tax_amount']) ?? 0,
      serviceFee: asDouble(m['service_fee']) ?? 0,
      total: asDouble(m['total_amount']) ?? asDouble(m['total']) ?? 0,
      placedAt: DateTime.tryParse('${m['created_at']}') ?? DateTime.now(),
      status: BusinessOrderStatus.fromApi('${m['status']}'),
      notes: '${m['notes'] ?? ''}',
      paymentMethod: '${payment?['method'] ?? '—'}',
      paymentStatus: '${payment?['status'] ?? '—'}',
      rejectionReason: m['cancellation_reason']?.toString(),
      timeline: timeline,
    );
  }
}
