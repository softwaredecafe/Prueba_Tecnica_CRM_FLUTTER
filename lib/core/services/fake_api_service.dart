class FakeApiService {
  Future<void> pushChange(Map<String, dynamic> change) async {
    await Future.delayed(Duration(milliseconds: 500));
    
    if (DateTime.now().millisecond % 10 == 0) {
      throw Exception('Simulated network error');
    }
    
    print('Pushed change: $change');
  }

  Future<List<Map<String, dynamic>>> pullChanges(DateTime lastSync) async {
    await Future.delayed(Duration(milliseconds: 800));
    
    if (DateTime.now().millisecond % 20 == 0) {
      throw Exception('Simulated network error');
    }
    
    return [];
  }
}