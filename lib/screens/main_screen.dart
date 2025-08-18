import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../pages/todo/todo_view.dart';
import '../pages/event/event_view.dart';
import '../pages/today/today_view.dart';
import '../pages/search/search_view.dart';
import '../pages/profile/mypage.dart';
// import '../pages/chat/chat.dart';
import '../services/gemini_api.dart'
    show askGeminiWithUserData, parseTodoWithGemini, parsePlanWithGemini;
import '../services/firebase_services.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  late PageController _pageController;
  bool _showPopup = false;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
    _pages = [
      TodoView(
        selectedIndex: _selectedIndex,
        onTabChanged: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
      const EventView(),
      const TodayView(),
      SearchView(), // 검색 페이지
      const MyPage(),
    ];
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _hidePopup() {
    setState(() {
      _showPopup = false;
    });
  }

  void _showTodoAddDialog() {
    _hidePopup();
    showDialog(
      context: context,
      builder: (context) {
        TextEditingController _todoController = TextEditingController();
        bool isLoading = false;
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '할일 생성하기',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                        fontFamily: "GothicA1",
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 24),
                    TextField(
                      controller: _todoController,
                      style: TextStyle(fontFamily: "GothicA1", fontSize: 16),
                      decoration: InputDecoration(
                        hintText: '예) 내일 오후 3시 운동하기',
                        hintStyle: TextStyle(
                          color: Colors.grey[500],
                          fontFamily: "GothicA1",
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      autofocus: true,
                    ),
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: Text(
                            '닫기',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontFamily: "GothicA1",
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  print('=== 등록 버튼 클릭 ===');
                                  print(
                                    '입력된 텍스트: "${_todoController.text.trim()}"',
                                  );

                                  setState(() => isLoading = true);
                                  print('로딩 상태 시작');

                                  final result = await parseTodoWithGemini(
                                    _todoController.text.trim(),
                                  );
                                  print('parseTodoWithGemini 결과: $result');

                                  setState(() => isLoading = false);
                                  print('로딩 상태 종료');

                                  if (result != null) {
                                    print('파싱 성공 - 컨펌 다이얼로그 표시');
                                    Navigator.of(context).pop();
                                    showDialog(
                                      context: context,
                                      builder: (context) =>
                                          _TodoConfirmDialog(result: result),
                                    );
                                  } else {
                                    print('파싱 실패 - 스낵바 표시');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('AI 파싱 실패! 다시 시도해보세요.'),
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: isLoading
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text('등록'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showPlanAddDialog() {
    _hidePopup();
    showDialog(
      context: context,
      builder: (context) {
        TextEditingController _planController = TextEditingController();
        bool isLoading = false;
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '일정 생성하기',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                        fontFamily: "GothicA1",
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 24),
                    TextField(
                      controller: _planController,
                      style: TextStyle(fontFamily: "GothicA1", fontSize: 16),
                      decoration: InputDecoration(
                        hintText: '예) 이번주 화요일부터 금요일 휴가',
                        hintStyle: TextStyle(
                          color: Colors.grey[500],
                          fontFamily: "GothicA1",
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      autofocus: true,
                    ),
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: Text(
                            '닫기',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontFamily: "GothicA1",
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  print('=== 일정 등록 버튼 클릭 ===');
                                  print(
                                    '입력된 텍스트: "${_planController.text.trim()}"',
                                  );

                                  setState(() => isLoading = true);
                                  print('로딩 상태 시작');

                                  final result = await parsePlanWithGemini(
                                    _planController.text.trim(),
                                  );
                                  print('parsePlanWithGemini 결과: $result');

                                  setState(() => isLoading = false);
                                  print('로딩 상태 종료');

                                  if (result != null) {
                                    print('파싱 성공 - 컨펌 다이얼로그 표시');
                                    Navigator.of(context).pop();
                                    showDialog(
                                      context: context,
                                      builder: (context) =>
                                          _PlanConfirmDialog(result: result),
                                    ).then((_) {
                                      if (mounted) {
                                        setState(() {
                                          _selectedIndex = 1; // 캘린더 탭
                                        });
                                        _pageController.jumpToPage(1);
                                      }
                                    });
                                  } else {
                                    print('파싱 실패 - 스낵바 표시');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('AI 파싱 실패! 다시 시도해보세요.'),
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: isLoading
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text('등록'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            physics: NeverScrollableScrollPhysics(), // 스와이프 스크롤 비활성화
            allowImplicitScrolling: false,
            onPageChanged: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            children: _pages
                .map(
                  (page) => AnimatedSwitcher(
                    duration: Duration(milliseconds: 200),
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                    child: page,
                  ),
                )
                .toList(),
          ),
          // 팝업 오버레이
          if (_showPopup)
            GestureDetector(
              onTap: _hidePopup,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                  child: Center(
                    child: Container(
                      margin: EdgeInsets.symmetric(horizontal: 40),
                      padding: EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(height: 8),
                          Row(
                            children: [
                              // 할일 생성하기 버튼
                              Expanded(
                                flex: 1,
                                child: AspectRatio(
                                  aspectRatio: 1.0,
                                  child: GestureDetector(
                                    onTap: _showTodoAddDialog,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.08,
                                            ),
                                            blurRadius: 12,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.check_box_rounded,
                                            size: 32,
                                            color: Colors.black87,
                                          ),
                                          SizedBox(height: 12),
                                          Text(
                                            '할일 생성하기',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 32),
                              // 일정 생성하기 버튼
                              Expanded(
                                flex: 1,
                                child: AspectRatio(
                                  aspectRatio: 1.0,
                                  child: GestureDetector(
                                    onTap: _showPlanAddDialog,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.08,
                                            ),
                                            blurRadius: 12,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.event_rounded,
                                            size: 32,
                                            color: Colors.black87,
                                          ),
                                          SizedBox(height: 12),
                                          Text(
                                            '일정 생성하기',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey[200]!, width: 0.5)),
        ),
        child: SafeArea(
          child: Container(
            height: 68,
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: _buildNavItem(
                    icon: Icons.check_box_outlined, // CheckSquare와 동일
                    label: '할일',
                    isActive: _selectedIndex == 0,
                    onTap: () => _handleNavTap(0),
                  ),
                ),
                Expanded(
                  child: _buildNavItem(
                    icon: Icons.calendar_month_outlined, // Calendar와 동일
                    label: '캘린더',
                    isActive: _selectedIndex == 1,
                    onTap: () => _handleNavTap(1),
                  ),
                ),
                Expanded(
                  child: _buildNavItem(
                    icon: Icons.today_outlined,
                    label: '투데이',
                    isActive: _selectedIndex == 2,
                    onTap: () => _handleNavTap(2),
                  ),
                ),
                Expanded(
                  child: _buildNavItem(
                    icon: Icons.search_outlined, // Search와 동일
                    label: '검색',
                    isActive: _selectedIndex == 3,
                    onTap: () => _handleNavTap(3),
                  ),
                ),
                Expanded(
                  child: _buildNavItem(
                    icon: Icons.menu, // MoreHorizontal과 동일
                    label: '더보기',
                    isActive: _selectedIndex == 4,
                    onTap: () => _handleNavTap(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    bool isActive = false,
    VoidCallback? onTap,
    String? svgAsset, // SVG 아이콘 경로 추가
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      splashFactory: InkSparkle.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // SVG 아이콘이 있으면 SVG 사용, 없으면 Material Icon 사용
            svgAsset != null
                ? SvgPicture.asset(
                    svgAsset,
                    width: 22,
                    height: 22,
                    colorFilter: ColorFilter.mode(
                      isActive ? Colors.black : Colors.grey[600]!,
                      BlendMode.srcIn,
                    ),
                  )
                : Icon(
                    icon,
                    color: isActive ? Colors.black : Colors.grey[600],
                    size: 22,
                  ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w300,
                color: isActive ? Colors.black : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleNavTap(int index) {
    if (_showPopup) {
      _hidePopup();
    }
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
      _pageController.jumpToPage(index);
    }
  }
}

class _TodoConfirmDialog extends StatefulWidget {
  final Map<String, dynamic> result;
  const _TodoConfirmDialog({required this.result});

  @override
  State<_TodoConfirmDialog> createState() => _TodoConfirmDialogState();
}

class _TodoConfirmDialogState extends State<_TodoConfirmDialog> {
  late TextEditingController summaryController;
  late DateTime date;
  late TimeOfDay time;
  String? selectedCategory;
  Color selectedColor = Colors.grey;
  List<Map<String, dynamic>> userCategories = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    summaryController = TextEditingController(
      text: widget.result['summary'] ?? '',
    );
    date = DateTime.tryParse(widget.result['date'] ?? '') ?? DateTime.now();
    final timeStr = widget.result['time'];
    if (timeStr != null) {
      final parts = timeStr.split(':');
      time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } else {
      time = TimeOfDay.now();
    }
    selectedCategory = widget.result['category'];
    _loadUserCategories();
  }

  Future<void> _loadUserCategories() async {
    try {
      final categories = await getUserCategories();
      setState(() {
        userCategories = categories;
        if (selectedCategory != null) {
          final categoryExists = categories.any(
            (cat) => cat['name'] == selectedCategory,
          );
          if (!categoryExists && categories.isNotEmpty) {
            selectedCategory = categories.first['name'];
          }
        } else if (categories.isNotEmpty) {
          selectedCategory = categories.first['name'];
        }
        if (selectedCategory != null) {
          Map<String, dynamic> selectedCat = {'color': Colors.grey.value};
          for (final cat in categories) {
            if (cat['name'] == selectedCategory) {
              selectedCat = cat;
              break;
            }
          }
          selectedColor = Color(selectedCat['color']);
        }
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        selectedColor = Colors.grey;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
    );
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: isLoading
            ? SizedBox(
                height: 120,
                child: Center(
                  child: CircularProgressIndicator(color: Colors.black),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '할일 확인',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: summaryController,
                    style: TextStyle(color: Colors.black, fontSize: 16),
                    decoration: InputDecoration(
                      labelText: '할일 내용',
                      labelStyle: TextStyle(color: Colors.grey[700]),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: border,
                      enabledBorder: border,
                      focusedBorder: border.copyWith(
                        borderSide: BorderSide(color: Colors.black, width: 1.5),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                              builder: (context, child) => Theme(
                                data: ThemeData.light().copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: Colors.black,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Colors.black,
                                  ),
                                  dialogBackgroundColor: Colors.white,
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) setState(() => date = picked);
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: '날짜',
                              labelStyle: TextStyle(color: Colors.grey[700]),
                              filled: true,
                              fillColor: Colors.grey[100],
                              border: border,
                              enabledBorder: border,
                              focusedBorder: border.copyWith(
                                borderSide: BorderSide(
                                  color: Colors.black,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: Text(
                              '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                              style: TextStyle(color: Colors.black),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: time,
                              builder: (context, child) => Theme(
                                data: ThemeData.light().copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: Colors.black,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Colors.black,
                                  ),
                                  dialogBackgroundColor: Colors.white,
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) setState(() => time = picked);
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: '시간',
                              labelStyle: TextStyle(color: Colors.grey[700]),
                              filled: true,
                              fillColor: Colors.grey[100],
                              border: border,
                              enabledBorder: border,
                              focusedBorder: border.copyWith(
                                borderSide: BorderSide(
                                  color: Colors.black,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: Text(
                              time.format(context),
                              style: TextStyle(color: Colors.black),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedCategory,
                    dropdownColor: Colors.white,
                    iconEnabledColor: Colors.black,
                    style: TextStyle(color: Colors.black, fontSize: 16),
                    items: userCategories
                        .map<DropdownMenuItem<String>>(
                          (cat) => DropdownMenuItem<String>(
                            value: cat['name'],
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Color(cat['color']),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  cat['name'],
                                  style: TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => selectedCategory = v),
                    decoration: InputDecoration(
                      labelText: '카테고리',
                      labelStyle: TextStyle(color: Colors.grey[700]),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: border,
                      enabledBorder: border,
                      focusedBorder: border.copyWith(
                        borderSide: BorderSide(color: Colors.black, width: 1.5),
                      ),
                    ),
                  ),
                  SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.black,
                        ),
                        child: Text(
                          '취소',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        onPressed: selectedCategory == null
                            ? null
                            : () async {
                                print('=== 할일 저장 시작 ===');
                                print('날짜: $date');
                                print('시간: $time');
                                print('카테고리: $selectedCategory');
                                print('요약: ${summaryController.text}');

                                try {
                                  final uid =
                                      FirebaseAuth.instance.currentUser?.uid;
                                  if (uid == null) {
                                    print('사용자 로그인 상태가 아닙니다');
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '로그인이 필요합니다',
                                          style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 14,
                                          ),
                                        ),
                                        backgroundColor: Colors.white
                                            .withOpacity(0.5),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          side: BorderSide(
                                            color: Colors.grey[200]!,
                                            width: 1,
                                          ),
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                        margin: EdgeInsets.all(16),
                                      ),
                                    );
                                    return;
                                  }

                                  // 날짜와 시간을 결합
                                  final dateTime = DateTime(
                                    date.year,
                                    date.month,
                                    date.day,
                                    time.hour,
                                    time.minute,
                                  );

                                  // 선택된 카테고리의 ID 찾기
                                  Map<String, dynamic> selectedCat = {
                                    'id': null,
                                    'color': Colors.grey.value,
                                  };
                                  for (final cat in userCategories) {
                                    if (cat['name'] == selectedCategory) {
                                      selectedCat = cat;
                                      break;
                                    }
                                  }

                                  await saveParsedTodo(
                                    title: summaryController.text.trim(),
                                    date: dateTime.toIso8601String(),
                                    categoryId: selectedCat['id'],
                                    categoryName: selectedCategory,
                                    categoryColor: selectedCat['color'],
                                    time:
                                        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                                  );

                                  print('할일 저장 성공');
                                  Navigator.of(context).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('할일이 등록되었습니다')),
                                  );
                                } catch (e) {
                                  print('할일 저장 실패: $e');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('할일 등록에 실패했습니다: $e'),
                                      backgroundColor: Colors.red[600],
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                        child: Text(
                          '등록',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _PlanConfirmDialog extends StatefulWidget {
  final Map<String, dynamic> result;
  const _PlanConfirmDialog({required this.result});

  @override
  State<_PlanConfirmDialog> createState() => _PlanConfirmDialogState();
}

class _PlanConfirmDialogState extends State<_PlanConfirmDialog> {
  late TextEditingController titleController;
  late DateTime startDate;
  late DateTime endDate;
  late TimeOfDay startTime;
  late TimeOfDay endTime;
  Color selectedColor = Colors.amber;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.result['title'] ?? '');

    // 시작일과 종료일 설정
    startDate =
        DateTime.tryParse(widget.result['start'] ?? '') ?? DateTime.now();
    endDate = DateTime.tryParse(widget.result['end'] ?? '') ?? startDate;

    // 시작 시간과 종료 시간 설정
    final startTimeStr = widget.result['startTime'] ?? '00:00';
    final endTimeStr = widget.result['endTime'] ?? '00:00';

    final startParts = startTimeStr.split(':');
    startTime = TimeOfDay(
      hour: int.parse(startParts[0]),
      minute: int.parse(startParts[1]),
    );

    final endParts = endTimeStr.split(':');
    endTime = TimeOfDay(
      hour: int.parse(endParts[0]),
      minute: int.parse(endParts[1]),
    );
  }

  Future<void> _selectStartTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: startTime,
    );
    if (picked != null && picked != startTime) {
      setState(() {
        startTime = picked;
      });
    }
  }

  Future<void> _selectEndTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: endTime,
    );
    if (picked != null && picked != endTime) {
      setState(() {
        endTime = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '일정으로 등록할까요?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: "GothicA1",
              ),
            ),
            if (widget.result['repeat'] != null) ...[
              SizedBox(height: 8),
              Text(
                widget.result['end'] != null
                    ? '반복 일정은 지정된 종료일까지 반복되며, 언제든지 중지하거나 삭제할 수 있습니다.'
                    : '반복 일정은 무한히 반복되며, 언제든지 중지하거나 삭제할 수 있습니다.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            SizedBox(height: 20),

            // 반복 일정 정보 표시 (반복인 경우에만)
            if (widget.result['repeat'] != null) ...[
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.repeat, color: Colors.blue[600], size: 20),
                        SizedBox(width: 8),
                        Text(
                          '${widget.result['repeat']} 반복',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      '시작일: ${widget.result['start']}',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                    Text(
                      widget.result['end'] != null
                          ? '종료일: ${widget.result['end']}'
                          : '종료일: 지정 없음 (무한 반복)',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
            ],

            // 제목 입력
            TextField(
              controller: titleController,
              decoration: InputDecoration(
                labelText: '일정 제목',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.black, width: 2),
                ),
              ),
            ),
            SizedBox(height: 16),

            // 시작일 선택
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: startDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) setState(() => startDate = picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '시작일',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            SizedBox(height: 16),

            // 종료일 선택
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: endDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) setState(() => endDate = picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '종료일',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  widget.result['end'] != null
                      ? '${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}'
                      : '지정 없음 (무한 반복)',
                ),
              ),
            ),
            SizedBox(height: 16),

            // 시작 시간 선택
            InkWell(
              onTap: _selectStartTime,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '시작 시간',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            SizedBox(height: 16),

            // 종료 시간 선택
            InkWell(
              onTap: _selectEndTime,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '종료 시간',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            SizedBox(height: 16),

            // 색상 선택
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '색상',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      [
                        Colors.amber,
                        Colors.red,
                        Colors.blue,
                        Colors.green,
                        Colors.purple,
                        Colors.orange,
                        Colors.pink,
                        Colors.teal,
                      ].map((color) {
                        final isSelected = selectedColor == color;
                        return GestureDetector(
                          onTap: () => setState(() => selectedColor = color),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.grey[300]!,
                                width: isSelected ? 3 : 1,
                              ),
                            ),
                            child: isSelected
                                ? Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 20,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                ),
              ],
            ),
            SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    '취소',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      // 시작일과 시작 시간 결합
                      final startDateTime = DateTime(
                        startDate.year,
                        startDate.month,
                        startDate.day,
                        startTime.hour,
                        startTime.minute,
                      );

                      // 종료일과 종료 시간 결합
                      final endDateTime = DateTime(
                        endDate.year,
                        endDate.month,
                        endDate.day,
                        endTime.hour,
                        endTime.minute,
                      );

                      await savePlan(
                        title: titleController.text.trim(),
                        memo: null, // 자연어 입력 시 메모는 null
                        start: startDateTime,
                        end: widget.result['end'] != null ? endDateTime : null,
                        color: selectedColor.value,
                        repeat: widget.result['repeat'],
                        categoryId: widget.result['categoryId'],
                        categoryName: widget.result['categoryName'],
                        categoryColor: widget.result['categoryColor'],
                      );

                      print('일정 저장 성공');
                      print('제목: ${titleController.text.trim()}');
                      print('시작: $startDateTime');
                      print(
                        '종료: ${widget.result['end'] != null ? endDateTime : "null (무한 반복)"}',
                      );
                      print('반복: ${widget.result['repeat']}');
                      Navigator.of(context).pop();

                      // 성공 메시지 표시
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '일정이 등록되었습니다. 캘린더에서 확인해보세요!',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                          ),
                          backgroundColor: Colors.white.withOpacity(0.5),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Colors.grey[200]!,
                              width: 1,
                            ),
                          ),
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.all(16),
                          duration: Duration(seconds: 3),
                        ),
                      );
                    } catch (e) {
                      print('일정 저장 실패: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('일정 등록에 실패했습니다: $e'),
                          backgroundColor: Colors.red[600],
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Text('확인'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ChatBottomSheetContent extends StatefulWidget {
  @override
  State<ChatBottomSheetContent> createState() => _ChatBottomSheetContentState();
}

class _ChatBottomSheetContentState extends State<ChatBottomSheetContent> {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 바텀시트가 열리면 바로 포커스 (약간의 지연 후)
    Future.delayed(Duration(milliseconds: 300), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    final question = _controller.text.trim();
    if (question.isEmpty) return;

    // Firebase 인증 상태 확인
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _messages.add({'type': 'user', 'message': question});
        _messages.add({'type': 'ai', 'message': '로그인이 필요합니다. 먼저 로그인해주세요.'});
      });
      return;
    }

    setState(() {
      _messages.add({'type': 'user', 'message': question});
      _isLoading = true;
    });

    try {
      final answer = await askGeminiWithUserData(question);
      setState(() {
        _messages.add({'type': 'ai', 'message': answer});
        _isLoading = false;
      });
    } catch (e) {
      print('Chat error: $e');
      setState(() {
        _messages.add({'type': 'ai', 'message': '오류가 발생했습니다: $e'});
        _isLoading = false;
      });
    }

    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 채팅 메시지 영역
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Text(
                    'AI에게 물어보세요',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[500],
                      fontFamily: "GothicA1",
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_isLoading ? 1 : 0),
                  itemBuilder: (context, index) {
                    // 로딩 중이고 마지막 인덱스인 경우 로딩 표시
                    if (_isLoading && index == _messages.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.grey[600]!,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'AI가 응답하고 있습니다...',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                      fontFamily: "GothicA1",
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final message = _messages[index];
                    final isUser = message['type'] == 'user';

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: isUser
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        children: [
                          Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.75,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isUser ? Colors.black : Colors.grey[100],
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              message['message']!,
                              style: TextStyle(
                                color: isUser ? Colors.white : Colors.black,
                                fontSize: 16,
                                fontFamily: "GothicA1",
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // 플로팅 입력 영역
        Container(
          padding: EdgeInsets.only(left: 16, right: 16, bottom: 30, top: 16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    style: TextStyle(fontFamily: "GothicA1", fontSize: 16),
                    decoration: InputDecoration(
                      hintText: '메시지를 입력하세요',
                      hintStyle: TextStyle(
                        color: Colors.grey[500],
                        fontFamily: "GothicA1",
                      ),
                      filled: false,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                Container(
                  margin: EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(Icons.send, color: Colors.white, size: 16),
                    onPressed: _sendMessage,
                    padding: EdgeInsets.all(6),
                    constraints: BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
