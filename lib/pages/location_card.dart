import 'package:flutter/material.dart';
import '../services/location_service.dart';

class LocationCard extends StatefulWidget {
  const LocationCard({super.key});

  @override
  State<LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<LocationCard> {
  LocationInfo? _info;
  bool _loading = false;
  String? _error;

  Future<void> _locate() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final info = await LocationService.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _info = info;
        _loading = false;
      });
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString(); // 👈 affiche la vraie erreur
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.tertiary, scheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.location_on_rounded,
                color: Colors.white, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ma position',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                if (_info != null) ...[
                  Text(
                    _info!.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _info!.coordinates,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12),
                  ),
                ] else if (_error != null)
                  Text(
                    _error!,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 13),
                  )
                else
                  const Text(
                    'Touche pour te localiser',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Bouton de localisation / rafraîchissement
          _loading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : IconButton(
                  tooltip: _info == null ? 'Me localiser' : 'Actualiser',
                  onPressed: _locate,
                  icon: Icon(
                    _info == null
                        ? Icons.my_location_rounded
                        : Icons.refresh_rounded,
                    color: Colors.white,
                  ),
                ),
        ],
      ),
    );
  }
}