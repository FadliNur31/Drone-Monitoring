import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/flood_report.dart';

class DroneService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static Future<Map<String, dynamic>> registerDrone({
    required String droneId,
    required String name,
    required String type,
    required String location,
  }) async {
    try {
      await _supabase.from('drones').insert({
        'drone_id': droneId,
        'name': name,
        'type': type,
        'location': location,
        'is_active': false,
        'latitude': 0,
        'longitude': 0,
      });

      return {'success': true, 'message': 'Drone berhasil didaftarkan'};
    } on PostgrestException catch (e) {
      return {'success': false, 'message': e.message};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  static Future<List<Map<String, dynamic>>> getActiveDrones() async {
    try {
      final data = await _supabase.from('drones').select().order('id');

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print(e);
      return [];
    }
  }

  static Future<List<FloodReport>> getFloodReports() async {
    try {
      final data = await _supabase
          .from('flood_reports')
          .select()
          .order('waktu', ascending: false);

      return data.map<FloodReport>((e) => FloodReport.fromJson(e)).toList();
    } catch (e) {
      print(e);
      return [];
    }
  }

  static Future<Map<String, dynamic>> deleteDrone(int id) async {
    try {
      await _supabase.from('drones').delete().eq('id', id);

      return {'success': true, 'message': 'Drone berhasil dihapus'};
    } on PostgrestException catch (e) {
      return {'success': false, 'message': e.message};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }
}
