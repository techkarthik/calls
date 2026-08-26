import 'package:flutter/material.dart';
import '../models/attachment_model.dart';
import '../models/call_update_model.dart';
import '../models/client_call_model.dart';
import '../services/call_service.dart';

class CallProvider extends ChangeNotifier {
  final CallService _callService;

  List<ClientCallModel> _activeCalls = [];
  List<ClientCallModel> _completedCalls = [];
  ClientCallModel? _selectedCall;
  List<CallUpdateModel> _selectedCallUpdates = [];
  Map<String, int> _callStats = {
    'active': 0,
    'completed': 0,
    'pending': 0,
    'need_info': 0,
    'cancelled': 0,
    'high_priority': 0,
  };

  bool _isLoading = false;
  bool _isDetailLoading = false;
  String? _errorMessage;

  // Search & Filter State
  String _searchQuery = '';
  String? _selectedPriorityFilter; // 'High', 'Medium', 'Low'
  String? _selectedStatusFilter; // 'Pending', 'Need More Info', 'Cancelled'
  bool _onlyMyAssigned = false;

  CallProvider(this._callService);

  List<ClientCallModel> get activeCalls => _activeCalls;
  List<ClientCallModel> get completedCalls => _completedCalls;
  ClientCallModel? get selectedCall => _selectedCall;
  List<CallUpdateModel> get selectedCallUpdates => _selectedCallUpdates;
  Map<String, int> get callStats => _callStats;
  bool get isLoading => _isLoading;
  bool get isDetailLoading => _isDetailLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  String? get selectedPriorityFilter => _selectedPriorityFilter;
  String? get selectedStatusFilter => _selectedStatusFilter;
  bool get onlyMyAssigned => _onlyMyAssigned;

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setPriorityFilter(String? priority) {
    _selectedPriorityFilter = priority;
    notifyListeners();
  }

  void setStatusFilter(String? status) {
    _selectedStatusFilter = status;
    notifyListeners();
  }

  void toggleOnlyMyAssigned() {
    _onlyMyAssigned = !_onlyMyAssigned;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedPriorityFilter = null;
    _selectedStatusFilter = null;
    _onlyMyAssigned = false;
    notifyListeners();
  }

  /// Returns the filtered active calls list based on search and active filter chips.
  List<ClientCallModel> getFilteredActiveCalls(String? currentUsername) {
    return _activeCalls.where((call) {
      // 1. Search Query filter (matches client name, requirement, or assigned user)
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase().trim();
        final matchesClient = call.clientName.toLowerCase().contains(q);
        final matchesReq = call.requirement.toLowerCase().contains(q);
        final matchesUser = call.assignedUser.toLowerCase().contains(q);
        if (!matchesClient && !matchesReq && !matchesUser) {
          return false;
        }
      }

      // 2. Priority filter
      if (_selectedPriorityFilter != null &&
          call.priority.toLowerCase() != _selectedPriorityFilter!.toLowerCase()) {
        return false;
      }

      // 3. Status filter
      if (_selectedStatusFilter != null &&
          call.status.toLowerCase() != _selectedStatusFilter!.toLowerCase()) {
        return false;
      }

      // 4. Assigned to me filter
      if (_onlyMyAssigned && currentUsername != null) {
        if (call.assignedUser.toLowerCase() != currentUsername.toLowerCase()) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  /// Returns the filtered completed calls list.
  List<ClientCallModel> getFilteredCompletedCalls(String query) {
    if (query.trim().isEmpty) return _completedCalls;
    final q = query.toLowerCase().trim();
    return _completedCalls.where((call) {
      return call.clientName.toLowerCase().contains(q) ||
          call.requirement.toLowerCase().contains(q) ||
          call.assignedUser.toLowerCase().contains(q);
    }).toList();
  }

  /// Fetches all active calls from Turso SQLite.
  Future<void> fetchActiveCalls() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _activeCalls = await _callService.getActiveCalls();
      await fetchStats();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
    }
  }

  /// Fetches all completed calls from Turso SQLite.
  Future<void> fetchCompletedCalls() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _completedCalls = await _callService.getCompletedCalls();
      await fetchStats();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
    }
  }

  /// Fetches details and activity timeline for a specific call.
  Future<void> fetchCallDetail(String callId) async {
    _isDetailLoading = true;
    notifyListeners();

    try {
      final call = await _callService.getCallById(callId);
      final updates = await _callService.getCallUpdates(callId);
      _selectedCall = call;
      _selectedCallUpdates = updates;
    } catch (e) {
      debugPrint('Error fetching call detail: $e');
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  /// Fetches database counts and metrics.
  Future<void> fetchStats() async {
    try {
      _callStats = await _callService.getCallStats();
    } catch (e) {
      debugPrint('Error fetching stats: $e');
    }
  }

  /// Creates a new call and refreshes active calls.
  Future<bool> createCall({
    required String clientName,
    required String requirement,
    required String assignedUser,
    required String priority,
    String status = 'Pending',
    List<AttachmentModel> attachments = const [],
    required String createdByUsername,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _callService.createCall(
        clientName: clientName,
        requirement: requirement,
        assignedUser: assignedUser,
        priority: priority,
        status: status,
        attachments: attachments,
        createdByUsername: createdByUsername,
      );

      await fetchActiveCalls();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Updates a call's status. When updated to 'Completed', it automatically moves
  /// out of active calls and into completed archive.
  Future<bool> updateCallStatus({
    required String callId,
    required String newStatus,
    required String senderUsername,
    String? note,
  }) async {
    try {
      await _callService.updateCallStatus(
        callId: callId,
        newStatus: newStatus,
        senderUsername: senderUsername,
        note: note,
      );

      // Refresh active and completed lists
      await fetchActiveCalls();
      await fetchCompletedCalls();

      // If currently viewing this call in detail screen, refresh details
      if (_selectedCall?.id == callId) {
        await fetchCallDetail(callId);
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Adds a follow-up message / update / document to a call thread.
  Future<bool> addCallMessage({
    required String callId,
    required String senderUsername,
    required String message,
    List<AttachmentModel> attachments = const [],
  }) async {
    try {
      final update = await _callService.addCallMessage(
        callId: callId,
        senderUsername: senderUsername,
        message: message,
        attachments: attachments,
      );

      _selectedCallUpdates.add(update);
      // Touch the updated_at time in active list
      final index = _activeCalls.indexWhere((c) => c.id == callId);
      if (index != -1) {
        _activeCalls[index] = _activeCalls[index].copyWith(updatedAt: DateTime.now());
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Reopens a completed call.
  Future<bool> reopenCall({
    required String callId,
    required String senderUsername,
  }) async {
    try {
      await _callService.reopenCall(
        callId: callId,
        senderUsername: senderUsername,
      );

      await fetchActiveCalls();
      await fetchCompletedCalls();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Deletes a call.
  Future<bool> deleteCall(String callId) async {
    try {
      await _callService.deleteCall(callId);
      await fetchActiveCalls();
      await fetchCompletedCalls();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('TursoException: ', '');
      notifyListeners();
      return false;
    }
  }
}
