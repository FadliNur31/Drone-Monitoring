import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../models/drone.dart';
import '../widgets/drone_card.dart';
import '../widgets/add_drone_sheet.dart';
import '../services/drone_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'history_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Drone> _drones = [];
  bool _isLoading = true;
  bool _isError = false;

  int _notificationCount = 0;
  List<String> _notifications = [];
  RealtimeChannel? _droneChannel;

  @override
  void initState() {
    super.initState();
    _fetchDrones();
    _subscribeToMonitor();
  }

  @override
  void dispose() {
    if (_droneChannel != null) {
      Supabase.instance.client.removeChannel(_droneChannel!);
    }
    super.dispose();
  }

  Future<void> _fetchDrones() async {
    setState(() {
      _isLoading = true;
      _isError = false;
    });

    final result = await DroneService.getActiveDrones();

    setState(() {
      _isLoading = false;
      _drones = result.map((json) => Drone.fromJson(json)).toList();
    });
  }

  void _subscribeToMonitor() {
    _droneChannel = Supabase.instance.client
        .channel('drone-status')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'drones',
          callback: (payload) {
            print("===== REALTIME =====");
            print("Event : ${payload.eventType}");
            print("New   : ${payload.newRecord}");
            print("Old   : ${payload.oldRecord}");

            if (!mounted) return;

            final data = payload.newRecord;

            final int? droneDbId = data['id'];
            final bool isOnline = data['is_active'] == true;

            final index = _drones.indexWhere((d) => d.dbId == droneDbId);

            if (index == -1) return;

            final oldDrone = _drones[index];

            // Hanya kirim notifikasi jika status berubah
            if (oldDrone.isActive != isOnline) {
              _notificationCount++;

              _notifications.insert(
                0,
                "${oldDrone.name} ${isOnline ? 'ONLINE' : 'OFFLINE'}",
              );
            }

            // Update data drone
            setState(() {
              _drones[index] = Drone(
                dbId: oldDrone.dbId,
                id: oldDrone.id,
                name: oldDrone.name,
                type: oldDrone.type,
                isActive: isOnline,
                latitude: oldDrone.latitude,
                longitude: oldDrone.longitude,
                location: oldDrone.location,
              );
            });
          },
        )
        .subscribe((status, error) {
          print("STATUS : $status");
          print("ERROR  : $error");
        });
  }

  Future<void> _deleteDrone(Drone drone) async {
    if (drone.isActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak bisa menghapus drone yang masih aktif!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Validasi dbId ada
    if (drone.dbId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID drone tidak valid!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final result = await DroneService.deleteDrone(drone.dbId!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message']),
        backgroundColor: result['success']
            ? AppColors.primary
            : Colors.red.shade600,
      ),
    );

    if (result['success']) {
      _fetchDrones(); // refresh list
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Icon(Icons.track_changes, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Text(
              'TACTICALOBSERVER',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        actions: [
          // NOTIFIKASI
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: Colors.black87,
                ),
                onPressed: () {
                  setState(() {
                    _notificationCount = 0;
                  });

                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text("Notifikasi"),
                      content: SizedBox(
                        width: double.maxFinite,
                        child: _notifications.isEmpty
                            ? const Text("Belum ada notifikasi.")
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: _notifications.length,
                                itemBuilder: (_, index) {
                                  return ListTile(
                                    leading: const Icon(Icons.notifications),
                                    title: Text(_notifications[index]),
                                  );
                                },
                              ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Tutup"),
                        ),
                      ],
                    ),
                  );
                },
              ),

              if (_notificationCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _notificationCount > 99 ? "99+" : "$_notificationCount",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // LOGOUT
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.red),
            tooltip: "Logout",
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Logout"),
                  content: const Text("Apakah Anda yakin ingin logout?"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text("Batal"),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        "Logout",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              );

              if (confirm != true) return;

              await Supabase.instance.client.auth.signOut();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),

          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, Hotman!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Welcome',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),

                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const HistoryScreen()),
                    );
                  },
                  icon: const Icon(
                    Icons.history,
                    color: Color.fromARGB(255, 138, 139, 143),
                    size: 30,
                  ),
                  tooltip: "History",
                ),
              ],
            ),

            const SizedBox(height: 24),
            // Konten utama
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => const AddDroneSheet(),
          );
          // Refresh list setelah bottom sheet ditutup
          _fetchDrones();
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildBody() {
    // State: loading
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    // State: list kosong
    if (_drones.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.flight_land,
              size: 48,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum ada drone terdaftar',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchDrones,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text(
                'Coba Lagi',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    // State: data tersedia
    return RefreshIndicator(
      onRefresh: _fetchDrones, // pull to refresh
      color: AppColors.primary,
      child: ListView.builder(
        itemCount: _drones.length,
        itemBuilder: (context, index) {
          return DroneCard(
            drone: _drones[index],
            onDelete: () => _deleteDrone(_drones[index]),
          );
        },
      ),
    );
  }
}
