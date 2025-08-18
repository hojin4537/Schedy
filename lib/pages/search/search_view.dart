import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_svg/flutter_svg.dart';
import '../../services/search_service.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  Future<SearchResults>? _future;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
              ),
              child: SafeArea(
                child: Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Schedy',
                        style: TextStyle(
                          fontFamily: 'FiraSans',
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                          fontSize: 18,
                          letterSpacing: 1.5,
                        ),
                      ),
                      SvgPicture.asset(
                        'assets/icons/more_horiz_icon.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          Colors.black,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildSearchField(),
            const SizedBox(height: 16),
            Expanded(
              child: _future == null
                  ? const _SearchEmptyState()
                  : FutureBuilder<SearchResults>(
                      future: _future,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const _SearchEmptyState();
                        }
                        final results = snapshot.data!;
                        if (results.todos.isEmpty && results.plans.isEmpty) {
                          return const _SearchEmptyState();
                        }
                        return _GroupedResults(
                          query: _query,
                          todos: results.todos,
                          plans: results.plans,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const SizedBox(height: 0),
        Container(
          padding: const EdgeInsets.fromLTRB(15, 4, 15, 2),
          color: Colors.black,
          child: const Text(
            'SEARCH',
            style: TextStyle(
              color: Colors.white,
              letterSpacing: 1,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 27),
        const Text(
          '검색',
          style: TextStyle(
            color: Colors.black,
            fontSize: 30,
            fontWeight: FontWeight.w300,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: Colors.grey[600], size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              onChanged: (value) {
                setState(() => _query = value.trim());
                if (value.trim().isNotEmpty) {
                  _future = searchTodosAndPlans(value.trim());
                } else {
                  _future = null;
                }
              },
              style: const TextStyle(
                fontFamily: 'GothicA1',
                color: Colors.black,
              ),
              decoration: InputDecoration(
                hintText: '할 일 검색...',
                hintStyle: TextStyle(
                  fontFamily: 'GothicA1',
                  color: Colors.grey[500],
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          if (_query.isNotEmpty)
            IconButton(
              splashRadius: 18,
              onPressed: () {
                _controller.clear();
                setState(() {
                  _query = '';
                  _future = null;
                });
              },
              icon: Icon(Icons.close, size: 18, color: Colors.grey[600]),
            ),
        ],
      ),
    );
  }
}

class _GroupedResults extends StatelessWidget {
  final String query;
  final List<Map<String, dynamic>> todos;
  final List<Map<String, dynamic>> plans;
  const _GroupedResults({
    required this.query,
    required this.todos,
    required this.plans,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _SectionTitle("'${query}' 검색 결과"),
        const SizedBox(height: 16),
        _GroupHeader(label: '할 일', count: todos.length),
        const SizedBox(height: 8),
        if (todos.isEmpty)
          const _EmptyGroupCard(text: '일치하는 할 일이 없습니다')
        else
          ...todos.map((t) => _TodoResultItem(data: t)),
        const SizedBox(height: 24),
        _GroupHeader(label: '일정', count: plans.length),
        const SizedBox(height: 8),
        if (plans.isEmpty)
          const _EmptyGroupCard(text: '일치하는 일정이 없습니다')
        else
          ...plans.map((p) => _PlanResultItem(data: p)),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w400,
            letterSpacing: 1.2,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 6),
        Container(width: 48, height: 2, color: Colors.black),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String label;
  final int count;
  const _GroupHeader({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label ($count개)',
      style: TextStyle(color: Colors.grey[600], fontSize: 14),
    );
  }
}

class _EmptyGroupCard extends StatelessWidget {
  final String text;
  const _EmptyGroupCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Center(
        child: Text(text, style: TextStyle(color: Colors.grey[500])),
      ),
    );
  }
}

class _TodoResultItem extends StatelessWidget {
  final Map<String, dynamic> data;
  const _TodoResultItem({required this.data});

  @override
  Widget build(BuildContext context) {
    final completed = (data['isDone'] == true) || (data['completed'] == true);
    final text = (data['text'] ?? data['title'] ?? '').toString();
    final colorValue = data['categoryColor'];
    final tagColor = colorValue is int ? Color(colorValue) : Colors.grey;
    final categoryName = (data['categoryName'] ?? '일반').toString();
    final dateStr = (data['date'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: completed ? Colors.grey[50] : Colors.white,
        border: Border.all(
          color: completed ? Colors.grey[100]! : Colors.grey[200]!,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              border: Border.all(
                color: completed ? Colors.black : Colors.grey[300]!,
                width: 2,
              ),
              color: completed ? Colors.black : Colors.white,
            ),
            child: completed
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: TextStyle(
                    color: completed ? Colors.grey[600] : Colors.black,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      color: tagColor,
                      child: Text(
                        categoryName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (dateStr.isNotEmpty)
                      Text(
                        _formatDate(dateStr),
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.year}년 ${dt.month}월 ${dt.day}일';
    } catch (_) {
      return '';
    }
  }
}

class _PlanResultItem extends StatelessWidget {
  final Map<String, dynamic> data;
  const _PlanResultItem({required this.data});

  @override
  Widget build(BuildContext context) {
    final title = (data['title'] ?? '').toString();
    final startStr = (data['start'] ?? '').toString();
    final colorValue = data['color'];
    final tagColor = colorValue is int ? Color(colorValue) : Colors.grey;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    if (startStr.isNotEmpty)
                      Text(
                        _formatTime(startStr),
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Builder(
                  builder: (context) {
                    final name = (data['categoryName'] ?? '일정').toString();
                    final resolved = data['categoryColor'] is int
                        ? Color((data['categoryColor'] as num).toInt())
                        : tagColor;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      color: resolved,
                      child: Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '${dt.year}년 ${dt.month}월 ${dt.day}일  $h:$m';
    } catch (_) {
      return '';
    }
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search, size: 32, color: Colors.grey[300]),
          const SizedBox(height: 8),
          Text('검색어를 입력하세요', style: TextStyle(color: Colors.grey[500])),
          const SizedBox(height: 4),
          Text(
            '할 일을 빠르게 찾아보세요',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
