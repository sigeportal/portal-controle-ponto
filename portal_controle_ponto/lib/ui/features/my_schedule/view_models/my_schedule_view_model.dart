import 'package:flutter/foundation.dart';
import '../../../../data/repositories/employee_portal_repository.dart';
import '../../../../domain/models/schedule_assignment.dart';

class MyScheduleViewModel extends ChangeNotifier {
  MyScheduleViewModel({required EmployeePortalRepository repository})
      : _repository = repository;

  final EmployeePortalRepository _repository;

  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime get currentMonth => _currentMonth;

  DateTime? _selectedDay;
  DateTime? get selectedDay => _selectedDay;

  List<MyScheduleDay> _days = [];
  List<MyScheduleDay> get days => _days;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  String get monthKey =>
      '${_currentMonth.year}-${_currentMonth.month.toString().padLeft(2, '0')}';

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _days = await _repository.fetchMySchedule(monthKey);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectDay(DateTime day) {
    _selectedDay = day;
    notifyListeners();
  }

  Future<void> goToday() async {
    final now = DateTime.now();
    _currentMonth = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
    await load();
  }

  Future<void> previousMonth() async {
    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    _selectedDay = null;
    await load();
  }

  Future<void> nextMonth() async {
    _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    _selectedDay = null;
    await load();
  }

  MyScheduleDay? get selectedDayInfo {
    if (_selectedDay == null) return null;
    final key =
        '${_selectedDay!.year}-${_selectedDay!.month.toString().padLeft(2, '0')}-${_selectedDay!.day.toString().padLeft(2, '0')}';
    for (final d in _days) {
      if (d.date == key) return d;
    }
    return null;
  }
}
