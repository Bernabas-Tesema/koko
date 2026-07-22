import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/driver_provider.dart';
import '../../core/navigation/app_transitions.dart';
import 'driver_live_track_screen.dart';

class DriverHomeScreen extends StatelessWidget {
  const DriverHomeScreen({super.key});

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            _buildHeader(driver),
            const SizedBox(height: 18),
            _OnlineToggleCard(
              isOnline: driver.isOnline,
              onChanged: driver.setOnline,
            ),
            if (driver.isOnline) ...[
              const SizedBox(height: 12),
              _GpsStatusChip(
                location: driver.currentLocation,
                lastUpdate: driver.lastGpsUpdate,
              ),
              const SizedBox(height: 18),
              _MiniMapPreview(
                current: driver.currentLocation,
                active: driver.activeDelivery,
              ),
            ],
            if (driver.activeDelivery != null) ...[
              const SizedBox(height: 20),
              Text(
                'Active Delivery',
                style: GoogleFonts.plusJakartaSans(
                  color: _textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _ActiveDeliveryCard(job: driver.activeDelivery!),
            ],
            if (driver.isOnline) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    'Incoming Requests',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${driver.incomingRequests.length}',
                      style: GoogleFonts.plusJakartaSans(
                        color: _orange,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (driver.incomingRequests.isEmpty || !driver.availableForJobs)
                _EmptyHint(
                  icon: Icons.inbox_outlined,
                  message: !driver.availableForJobs
                      ? 'You are marked unavailable. Enable availability in Profile.'
                      : driver.activeDelivery != null
                          ? 'Finish your active delivery to get new requests.'
                          : 'No requests nearby right now.',
                )
              else
                ...driver.incomingRequests.map(
                  (job) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _IncomingRequestCard(job: job),
                  ),
                ),
            ] else ...[
              const SizedBox(height: 28),
              _EmptyHint(
                icon: Icons.power_settings_new_rounded,
                message: 'Go online to receive delivery requests around Arba Minch.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(DriverProvider driver) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${driver.driverName.split(' ').first}',
                style: GoogleFonts.plusJakartaSans(
                  color: _textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ready to deliver in Arba Minch',
                style: GoogleFonts.plusJakartaSans(
                  color: _textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: driver.isOnline
                ? const Color(0xFF22C55E).withValues(alpha: 0.12)
                : const Color(0xFF9E9E9E).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: driver.isOnline
                      ? const Color(0xFF22C55E)
                      : const Color(0xFF9E9E9E),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                driver.isOnline ? 'Online' : 'Offline',
                style: GoogleFonts.plusJakartaSans(
                  color: driver.isOnline
                      ? const Color(0xFF16A34A)
                      : _textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OnlineToggleCard extends StatelessWidget {
  const _OnlineToggleCard({
    required this.isOnline,
    required this.onChanged,
  });

  final bool isOnline;
  final ValueChanged<bool> onChanged;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _accent = Color(0xFFFF6B00);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOnline
              ? [_orange, _accent]
              : [const Color(0xFFE8E8E8), const Color(0xFFD4D4D4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isOnline ? _orange : Colors.black).withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              isOnline ? Icons.delivery_dining_rounded : Icons.motorcycle_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOnline ? 'You are Online' : 'You are Offline',
                  style: GoogleFonts.plusJakartaSans(
                    color: isOnline ? Colors.white : _textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isOnline
                      ? 'Accept nearby delivery jobs'
                      : 'Toggle on to start receiving jobs',
                  style: GoogleFonts.plusJakartaSans(
                    color: isOnline
                        ? Colors.white.withValues(alpha: 0.9)
                        : _textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isOnline,
            activeThumbColor: Colors.white,
            activeTrackColor: Colors.white.withValues(alpha: 0.45),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _GpsStatusChip extends StatelessWidget {
  const _GpsStatusChip({
    required this.location,
    required this.lastUpdate,
  });

  final LatLng location;
  final DateTime? lastUpdate;

  @override
  Widget build(BuildContext context) {
    final time = lastUpdate == null
        ? '—'
        : DateFormat('HH:mm:ss').format(lastUpdate!);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.my_location_rounded, size: 18, color: Color(0xFFF59E0B)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'GPS ${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF222222),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            'Updated $time',
            style: GoogleFonts.plusJakartaSans(
              color: const Color(0xFF666666),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMapPreview extends StatelessWidget {
  const _MiniMapPreview({
    required this.current,
    required this.active,
  });

  final LatLng current;
  final DeliveryJob? active;

  static const Color _orange = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      Marker(
        point: current,
        width: 44,
        height: 44,
        child: const _MapPin(
          icon: Icons.delivery_dining_rounded,
          color: _orange,
        ),
      ),
    ];

    if (active != null) {
      markers.addAll([
        Marker(
          point: active!.pickup,
          width: 40,
          height: 40,
          child: const _MapPin(
            icon: Icons.storefront_rounded,
            color: Color(0xFF222222),
          ),
        ),
        Marker(
          point: active!.dropoff,
          width: 40,
          height: 40,
          child: const _MapPin(
            icon: Icons.home_rounded,
            color: Color(0xFF22C55E),
          ),
        ),
      ]);
    }

    return Container(
      height: 168,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: current,
          initialZoom: 13.8,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.none,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.kokodelivery.koko_delivery',
          ),
          if (active != null)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [active!.pickup, current, active!.dropoff],
                  color: _orange.withValues(alpha: 0.75),
                  strokeWidth: 3.5,
                ),
              ],
            ),
          MarkerLayer(markers: markers),
        ],
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 18),
    );
  }
}

class _IncomingRequestCard extends StatelessWidget {
  const _IncomingRequestCard({required this.job});

  final DeliveryJob job;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final driver = context.read<DriverProvider>();
    final busy = driver.activeDelivery != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _orange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_rounded, color: _orange),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.restaurantName,
                      style: GoogleFonts.plusJakartaSans(
                        color: _textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      job.pickupAddress,
                      style: GoogleFonts.plusJakartaSans(
                        color: _textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'ETB ${job.feeEtb.toStringAsFixed(0)}',
                style: GoogleFonts.plusJakartaSans(
                  color: _orange,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.place_outlined, size: 16, color: _textSecondary),
              const SizedBox(width: 4),
              Text(
                'Dropoff: ${job.dropoffArea}',
                style: GoogleFonts.plusJakartaSans(
                  color: _textSecondary,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              const Icon(Icons.route_rounded, size: 16, color: _textSecondary),
              const SizedBox(width: 4),
              Text(
                '${job.distanceKm.toStringAsFixed(1)} km',
                style: GoogleFonts.plusJakartaSans(
                  color: _textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => driver.reject(job.id),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFEF4444),
                    side: const BorderSide(color: Color(0xFFEF4444)),
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Reject',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: busy
                      ? null
                      : () => driver.accept(job.id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _orange.withValues(alpha: 0.4),
                    elevation: 0,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Accept',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActiveDeliveryCard extends StatelessWidget {
  const _ActiveDeliveryCard({required this.job});

  final DeliveryJob job;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _accent = Color(0xFFFF6B00);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  Future<void> _callCustomer() async {
    final uri = Uri(scheme: 'tel', path: job.customerPhone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _navigate(BuildContext context) async {
    final target = job.status == DeliveryStatus.assigned ? job.pickup : job.dropoff;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${target.latitude},${target.longitude}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Navigate to ${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)}',
            style: GoogleFonts.plusJakartaSans(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = context.read<DriverProvider>();
    // Assigned → Picked Up → On the Way → Delivered
    final allSteps = [
      DeliveryStatus.assigned,
      DeliveryStatus.pickedUp,
      DeliveryStatus.onTheWay,
      DeliveryStatus.delivered,
    ];
    final currentIndex = allSteps.indexOf(job.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _orange.withValues(alpha: 0.35)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job.restaurantName,
                  style: GoogleFonts.plusJakartaSans(
                    color: _textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  job.status.label,
                  style: GoogleFonts.plusJakartaSans(
                    color: _accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${job.pickupAddress} → ${job.dropoffArea}',
            style: GoogleFonts.plusJakartaSans(
              color: _textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(allSteps.length, (i) {
              final done = i <= currentIndex;
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i < allSteps.length - 1 ? 4 : 0),
                      decoration: BoxDecoration(
                        color: done ? _orange : const Color(0xFFE8E8E8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      allSteps[i].label,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        color: done ? _textPrimary : _textSecondary,
                        fontSize: 9,
                        fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionChipBtn(
                icon: Icons.map_rounded,
                label: 'Live track',
                filled: true,
                onTap: () => context.pushFadeSlide(const DriverLiveTrackScreen()),
              ),
              _ActionChipBtn(
                icon: Icons.navigation_rounded,
                label: 'Navigate',
                onTap: () => _navigate(context),
              ),
              if (job.status == DeliveryStatus.assigned)
                _ActionChipBtn(
                  icon: Icons.shopping_bag_rounded,
                  label: 'Mark Picked Up',
                  onTap: driver.markPickedUp,
                ),
              if (job.status == DeliveryStatus.pickedUp)
                _ActionChipBtn(
                  icon: Icons.directions_bike_rounded,
                  label: 'On the Way',
                  onTap: driver.markOnTheWay,
                ),
              if (job.status == DeliveryStatus.onTheWay)
                _ActionChipBtn(
                  icon: Icons.check_circle_rounded,
                  label: 'Mark Delivered',
                  onTap: driver.markDelivered,
                ),
              _ActionChipBtn(
                icon: Icons.phone_rounded,
                label: 'Call customer',
                onTap: _callCustomer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionChipBtn extends StatelessWidget {
  const _ActionChipBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  static const Color _orange = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? _orange : _orange.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: filled ? Colors.white : _orange),
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  color: filled ? Colors.white : _orange,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: const Color(0xFF9E9E9E)),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: const Color(0xFF666666),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
