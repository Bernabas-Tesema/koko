import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import 'package:provider/provider.dart';

import '../../core/utils/phone_launch.dart';
import '../../providers/business_provider.dart';
import '../../widgets/live_track_map.dart';
import '../shell/main_nav_shell.dart';

enum OrderStatus { preparing, pickedUp, onTheWay, delivered }

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({
    super.key,
    this.orderId,
    this.restaurantName = 'Lake View Kitchen',
    this.orderSummary = '2 items · Tibs Special, Doro Wat',
    this.initialStatus = OrderStatus.preparing,
  });

  /// When set, the map follows the real order shared with the restaurant and driver.
  final String? orderId;
  final String restaurantName;
  final String orderSummary;
  final OrderStatus initialStatus;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  static const _restaurant = LatLng(6.0267, 37.5565);
  static const _customer = LatLng(6.0368, 37.5482);
  static final _driverStart = LatLng(6.0288, 37.5540);

  late LatLng _driver;
  late OrderStatus _status;
  Timer? _statusTimer;
  Timer? _driverTimer;
  late int _etaMinutes;

  @override
  void initState() {
    super.initState();
    _driver = _driverStart;
    _status = widget.initialStatus;
    _etaMinutes = switch (widget.initialStatus) {
      OrderStatus.preparing => 28,
      OrderStatus.pickedUp => 18,
      OrderStatus.onTheWay => 12,
      OrderStatus.delivered => 0,
    };
    if (widget.orderId != null || _status == OrderStatus.delivered) return;
    _statusTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      setState(() {
        if (_status == OrderStatus.preparing) {
          _status = OrderStatus.pickedUp;
          _etaMinutes = 22;
        } else if (_status == OrderStatus.pickedUp) {
          _status = OrderStatus.onTheWay;
          _etaMinutes = 14;
        } else if (_status == OrderStatus.onTheWay) {
          _status = OrderStatus.delivered;
          _etaMinutes = 0;
          _driverTimer?.cancel();
          _statusTimer?.cancel();
        }
      });
    });

    _driverTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
      if (!mounted || _status == OrderStatus.preparing || _status == OrderStatus.delivered) {
        return;
      }
      setState(() {
        _driver = LatLng(
          _driver.latitude + (_customer.latitude - _driver.latitude) * 0.08,
          _driver.longitude + (_customer.longitude - _driver.longitude) * 0.08,
        );
        if (_etaMinutes > 1) _etaMinutes -= 1;
      });
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _driverTimer?.cancel();
    super.dispose();
  }

  Future<void> _callDriver() async {
    await openPhoneCall('+251911234567');
  }

  int _indexFor(OrderStatus status) {
    switch (status) {
      case OrderStatus.preparing:
        return 0;
      case OrderStatus.pickedUp:
        return 1;
      case OrderStatus.onTheWay:
        return 2;
      case OrderStatus.delivered:
        return 3;
    }
  }

  BusinessOrder? _liveOrder(BuildContext context) {
    final id = widget.orderId;
    if (id == null) return null;
    for (final order in context.watch<BusinessProvider>().orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  OrderStatus _statusFor(BusinessOrder order) {
    switch (order.status) {
      case BusinessOrderStatus.pickedUp:
        final driver = (order.driverStatus ?? '').toLowerCase();
        if (driver.contains('way') || driver.contains('customer')) {
          return OrderStatus.onTheWay;
        }
        return OrderStatus.pickedUp;
      case BusinessOrderStatus.completed:
        return OrderStatus.delivered;
      case BusinessOrderStatus.neu:
      case BusinessOrderStatus.accepted:
      case BusinessOrderStatus.preparing:
      case BusinessOrderStatus.ready:
      case BusinessOrderStatus.cancelled:
      case BusinessOrderStatus.rejected:
        return OrderStatus.preparing;
    }
  }

  int _etaFor(BusinessOrder order) {
    switch (order.status) {
      case BusinessOrderStatus.neu:
      case BusinessOrderStatus.accepted:
        return 32;
      case BusinessOrderStatus.preparing:
        return 24;
      case BusinessOrderStatus.ready:
        return 18;
      case BusinessOrderStatus.pickedUp:
        return 12;
      case BusinessOrderStatus.completed:
      case BusinessOrderStatus.cancelled:
      case BusinessOrderStatus.rejected:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = _liveOrder(context);
    final status = live == null ? _status : _statusFor(live);
    final eta = live == null ? _etaMinutes : _etaFor(live);
    final restaurantName = live?.restaurantLabel ?? widget.restaurantName;
    final summary = live?.itemsSummary ?? widget.orderSummary;
    final stage = live?.status.label ?? (eta == 0 ? 'Delivered' : 'ETA $eta min');
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: LiveTrackMap(
              restaurant: live?.restaurantLatLng ?? _restaurant,
              customer: live?.customerLatLng ?? _customer,
              driver: live?.driverLatLng ?? (live == null ? _driver : null),
              showLegend: false,
              cameraPadding: EdgeInsets.fromLTRB(
                36,
                96,
                36,
                MediaQuery.sizeOf(context).height * 0.24,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  _RoundBtn(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      stage,
                      style: GoogleFonts.plusJakartaSans(
                        color: _textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.2,
            minChildSize: 0.16,
            maxChildSize: 0.72,
            builder: (context, scrollController) {
              return Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 24,
                    offset: Offset(0, -8),
                  ),
                ],
              ),
              child: ListView(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + MediaQuery.paddingOf(context).bottom),
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E0E0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Track delivery',
                          style: GoogleFonts.plusJakartaSans(
                            color: _orange,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          restaurantName,
                          style: GoogleFonts.plusJakartaSans(
                            color: _textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          summary,
                          style: GoogleFonts.plusJakartaSans(
                            color: _textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _StatusTimeline(activeIndex: _indexFor(status)),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _background,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=200&h=200&fit=crop',
                            width: 58,
                            height: 58,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 58,
                              height: 58,
                              color: const Color(0xFFFFF3E0),
                              child: const Icon(Icons.person, color: _orange),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dawit Mekonnen',
                                style: GoogleFonts.plusJakartaSans(
                                  color: _textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '+251 91 123 4567',
                                style: GoogleFonts.plusJakartaSans(
                                  color: _textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Vehicle: Bajaj · AAM-4521',
                                style: GoogleFonts.plusJakartaSans(
                                  color: _textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            Text(
                              'ETA',
                              style: GoogleFonts.plusJakartaSans(
                                color: _textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              eta == 0 ? 'Now' : '$eta min',
                              style: GoogleFonts.plusJakartaSans(
                                color: _orange,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _callDriver,
                      icon: const Icon(Icons.phone_rounded),
                      label: Text(
                        'Call Driver',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _orange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  if (status == OrderStatus.delivered) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute<void>(builder: (_) => const MainNavShell()),
                          (route) => false,
                        );
                      },
                      child: Text(
                        'Back Home',
                        style: GoogleFonts.plusJakartaSans(
                          color: _orange,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
            },
          ),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF222222)),
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.activeIndex});

  final int activeIndex;

  static const _labels = ['Preparing', 'Picked Up', 'On the Way', 'Delivered'];
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(_labels.length * 2 - 1, (index) {
        if (index.isOdd) {
          final lineIndex = index ~/ 2;
          final done = lineIndex < activeIndex;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                height: 3,
                color: done ? _orange : const Color(0xFFE5E5E5),
              ),
            ),
          );
        }
        final step = index ~/ 2;
        final active = step <= activeIndex;
        return SizedBox(
          width: 62,
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: active ? _orange : const Color(0xFFE5E5E5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  active ? Icons.check_rounded : Icons.circle,
                  size: active ? 16 : 8,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _labels[step],
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  color: active ? _orange : _textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
