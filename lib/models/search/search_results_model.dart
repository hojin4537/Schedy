class SearchResultsModel {
  final List<Map<String, dynamic>> todos;
  final List<Map<String, dynamic>> plans;

  const SearchResultsModel({required this.todos, required this.plans});

  bool get isEmpty => todos.isEmpty && plans.isEmpty;
}
