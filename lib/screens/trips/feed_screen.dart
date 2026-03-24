import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';
import '../../widgets/trip/trip_card.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<Trip> _trips = [];
  bool _loading = true;
  int _page = 1;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
      _hasMore = true;
    }
    try {
      final trips = await TripService.getFeed(page: _page);
      if (mounted) {
        setState(() {
          if (refresh) {
            _trips = trips;
          } else {
            _trips.addAll(trips);
          }
          _hasMore = trips.length == 20;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trajets disponibles'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.go('/search'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => _loadTrips(refresh: true),
              child: _trips.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_car_outlined,
                              size: 64, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('Aucun trajet disponible'),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _trips.length + (_hasMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == _trips.length) {
                          return Center(
                            child: TextButton(
                              onPressed: () {
                                _page++;
                                _loadTrips();
                              },
                              child: const Text('Charger plus'),
                            ),
                          );
                        }
                        return TripCard(
                          trip: _trips[i],
                          onTap: () => context.go('/trips/${_trips[i].id}'),
                        );
                      },
                    ),
            ),
    );
  }
}
