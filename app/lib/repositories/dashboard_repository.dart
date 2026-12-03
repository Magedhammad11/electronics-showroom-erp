import '../models/dashboard.dart';
import '../network/api_client.dart';

class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<ManagerDashboard> manager() async =>
      ManagerDashboard.fromJson((await _api.get('/dashboard/manager')).dataMap);

  Future<RoleDashboard> technician() async =>
      RoleDashboard.fromJson((await _api.get('/dashboard/technician')).dataMap);

  Future<RoleDashboard> delivery() async =>
      RoleDashboard.fromJson((await _api.get('/dashboard/delivery')).dataMap);
}
