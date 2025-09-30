import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../viewmodels/event/event_add_viewmodel.dart';
import '../../widgets/custom_app_bar.dart';

class EventAddView extends StatefulWidget {
  final DateTime focusedDay;
  final bool editMode;
  final Map<String, dynamic>? editData;

  const EventAddView({
    super.key,
    required this.focusedDay,
    this.editMode = false,
    this.editData,
  });

  @override
  State<EventAddView> createState() => _EventAddViewState();
}

class _EventAddViewState extends State<EventAddView> {
  late final EventAddViewModel _viewModel;
  late TextEditingController _titleController;
  late TextEditingController _memoController;
  bool _isPageLoading = true; // 페이지 로딩 상태

  @override
  void initState() {
    super.initState();

    _viewModel = EventAddViewModel();
    _titleController = TextEditingController();
    _memoController = TextEditingController();

    // 수정 모드인 경우 기존 데이터 로드
    if (widget.editMode && widget.editData != null) {
      _loadEditData();
    }

    // ViewModel 초기화
    _viewModel.init(widget.focusedDay, editData: widget.editData);

    // 초기 데이터 로딩 완료 후 로딩 숨기기
    _initializeData();
  }

  void _loadEditData() {
    final data = widget.editData!;
    _titleController.text = data['title'] ?? '';
    _memoController.text = data['memo'] ?? '';
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _titleController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    try {
      // ViewModel의 데이터 로딩 상태 확인
      await Future.delayed(const Duration(milliseconds: 200));

      // 이벤트 관련 데이터가 로드될 때까지 대기
      int attempts = 0;
      while (attempts < 30 && mounted) {
        // 최대 3초 대기
        if (_viewModel.startDateTime != null ||
            _viewModel.endDateTime != null) {
          break;
        }
        await Future.delayed(const Duration(milliseconds: 100));
        attempts++;
      }

      // 모든 데이터가 준비되었는지 확인
      if (mounted) {
        setState(() {
          _isPageLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPageLoading = false;
        });
      }
    }
  }

  Future<void> _pickStartTime() async {
    print('시작 시간 선택 팝업 오픈');
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        DateTime tempTime =
            _viewModel.startDateTime ??
            DateTime(
              widget.focusedDay.year,
              widget.focusedDay.month,
              widget.focusedDay.day,
            );
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(top: 16, bottom: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 250,
                    child: CupertinoDatePicker(
                      mode: _viewModel.isAllDay
                          ? CupertinoDatePickerMode.date
                          : CupertinoDatePickerMode.dateAndTime,
                      initialDateTime: tempTime,
                      use24hFormat: true,
                      onDateTimeChanged: (DateTime newDateTime) {
                        setState(() {
                          tempTime = newDateTime;
                        });
                        print('팝업에서 날짜/시간 선택: $tempTime');
                      },
                    ),
                  ),
                  SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      print('시작 날짜/시간 확정: $tempTime');
                      Navigator.of(context).pop(tempTime);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: Text('완료'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (picked != null) {
      _viewModel.setStartDateTime(picked);
    }
  }

  Future<void> _pickEndDateTime() async {
    print('종료 시간 선택 팝업 오픈');
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        DateTime tempTime =
            _viewModel.endDateTime ??
            DateTime(
              widget.focusedDay.year,
              widget.focusedDay.month,
              widget.focusedDay.day,
            );
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(top: 16, bottom: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 250,
                    child: CupertinoDatePicker(
                      mode: _viewModel.isAllDay
                          ? CupertinoDatePickerMode.date
                          : CupertinoDatePickerMode.dateAndTime,
                      initialDateTime: tempTime,
                      use24hFormat: true,
                      onDateTimeChanged: (DateTime newDateTime) {
                        setState(() {
                          tempTime = newDateTime;
                        });
                        print('팝업에서 종료 날짜/시간 선택: $tempTime');
                      },
                    ),
                  ),
                  SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      print('종료 날짜/시간 확정: $tempTime');
                      Navigator.of(context).pop(tempTime);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: Text('완료'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (picked != null) {
      _viewModel.setEndDateTime(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: EventAddAppBar(
            isEditMode: widget.editMode,
            onSave: () async {
              if (_titleController.text.isNotEmpty) {
                final result = await _viewModel.saveEvent(
                  title: _titleController.text,
                  memo: _memoController.text,
                  focusedDay: widget.focusedDay,
                );

                if (result != null) {
                  Navigator.pop(context, result);
                }
              }
            },
          ),
          body: _isPageLoading
              ? Container(
                  color: Colors.white,
                  child: const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                    ),
                  ),
                )
              : EventAddBody(
                  titleController: _titleController,
                  memoController: _memoController,
                  viewModel: _viewModel,
                  pickStartTime: _pickStartTime,
                  pickEndDateTime: _pickEndDateTime,
                  selectedDay: widget.focusedDay,
                ),
        );
      },
    );
  }
}

class EventAddAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onSave;
  final bool isEditMode;

  const EventAddAppBar({
    super.key,
    required this.onSave,
    this.isEditMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomAppBar(
      isSubPage: true,
      centerTitle: isEditMode ? '일정 수정' : '새 일정',
      showSearchButton: false,
      actions: [
        TextButton(
          onPressed: onSave,
          child: const Text(
            '완료',
            style: TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight);
}

class EventAddBody extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController memoController;
  final EventAddViewModel viewModel;
  final VoidCallback pickStartTime;
  final VoidCallback pickEndDateTime;
  final DateTime selectedDay;

  const EventAddBody({
    super.key,
    required this.titleController,
    required this.memoController,
    required this.viewModel,
    required this.pickStartTime,
    required this.pickEndDateTime,
    required this.selectedDay,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 8.0),
            child: Text(
              '제목',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAEAEB2),
                fontFamily: 'Pretendard',
                height: 1.571,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    hintText: '제목을 입력하세요',
                    hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 0,
                      vertical: 4,
                    ),
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontFamily: 'Pretendard',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 8.0),
            child: Text(
              '카테고리',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAEAEB2),
                fontFamily: 'Pretendard',
                height: 1.571,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: EventCategorySelector(
                  selectedCategoryId: viewModel.selectedCategoryId,
                  selectedCategoryName: viewModel.selectedCategoryName,
                  selectedCategoryColor: viewModel.selectedCategoryColor,
                  onCategoryChanged: viewModel.setCategory,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 8.0),
            child: Text(
              '시간',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAEAEB2),
                fontFamily: 'Pretendard',
                height: 1.571,
              ),
            ),
          ),
          const SizedBox(height: 12),
          EventAddTimeRow(
            viewModel: viewModel,
            pickStartTime: pickStartTime,
            pickEndDateTime: pickEndDateTime,
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 8.0),
            child: Text(
              '반복',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAEAEB2),
                fontFamily: 'Pretendard',
                height: 1.571,
              ),
            ),
          ),
          const SizedBox(height: 12),
          EventAddRepeatButton(
            selectedRepeat: viewModel.selectedRepeat,
            onRepeatChanged: viewModel.setRepeat,
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 8.0),
            child: Text(
              '메모',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFFAEAEB2),
                fontFamily: 'Pretendard',
                height: 1.571,
              ),
            ),
          ),
          const SizedBox(height: 12),
          EventAddMemoField(controller: memoController),
        ],
      ),
    );
  }
}

class EventAddTimeRow extends StatelessWidget {
  final EventAddViewModel viewModel;
  final VoidCallback pickStartTime;
  final VoidCallback pickEndDateTime;

  const EventAddTimeRow({
    super.key,
    required this.viewModel,
    required this.pickStartTime,
    required this.pickEndDateTime,
  });

  String _formatDateTime(DateTime? dt, {String empty = '시작 시간'}) {
    if (dt == null) return empty;
    final m = dt.month.toString();
    final d = dt.day.toString();
    if (viewModel.isAllDay) {
      return '$m/$d';
    }
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$m/$d $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                GestureDetector(
                  onTap: pickStartTime,
                  child: Text(
                    _formatDateTime(
                      viewModel.startDateTime,
                      empty: viewModel.isAllDay ? '시작 날짜' : '시작 시간',
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: Colors.grey[400]),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: pickEndDateTime,
                  child: Text(
                    _formatDateTime(
                      viewModel.endDateTime,
                      empty: viewModel.isAllDay ? '종료 날짜' : '종료 시간',
                    ),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                      fontFamily: 'Pretendard',
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: viewModel.toggleAllDay,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: viewModel.isAllDay ? Colors.black : Colors.white,
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Text(
                'all day',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: viewModel.isAllDay ? Colors.white : Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EventAddMemoField extends StatelessWidget {
  final TextEditingController controller;
  const EventAddMemoField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: '메모를 입력하세요',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
              border: InputBorder.none,
            ),
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
              fontWeight: FontWeight.w400,
              fontFamily: 'Pretendard',
            ),
            maxLines: 4,
          ),
        ),
      ),
    );
  }
}

class EventAddRepeatButton extends StatefulWidget {
  final String selectedRepeat;
  final ValueChanged<String> onRepeatChanged;

  const EventAddRepeatButton({
    super.key,
    required this.selectedRepeat,
    required this.onRepeatChanged,
  });

  @override
  State<EventAddRepeatButton> createState() => _EventAddRepeatButtonState();
}

class _EventAddRepeatButtonState extends State<EventAddRepeatButton> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final result = await showModalBottomSheet<String>(
          context: context,
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          isScrollControlled: true,
          builder: (context) => RepeatSelectionBottomSheet(
            initialSelected: widget.selectedRepeat,
          ),
        );

        if (result != null) {
          widget.onRepeatChanged(result);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
        ),
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              widget.selectedRepeat,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
                fontFamily: 'Pretendard',
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 18),
          ],
        ),
      ),
    );
  }
}

class CenteredLabel extends StatelessWidget {
  final String text;
  final double lineWidth;
  const CenteredLabel({super.key, required this.text, required this.lineWidth});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 6),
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
        Center(
          child: Container(width: lineWidth, height: 2, color: Colors.black),
        ),
      ],
    );
  }
}

class RepeatSelectionBottomSheet extends StatefulWidget {
  final String initialSelected;

  const RepeatSelectionBottomSheet({super.key, required this.initialSelected});

  @override
  State<RepeatSelectionBottomSheet> createState() =>
      _RepeatSelectionBottomSheetState();
}

class _RepeatSelectionBottomSheetState
    extends State<RepeatSelectionBottomSheet> {
  late String selectedRepeat;

  final List<String> repeatOptions = ["매일", "매주", "격주", "매월", "매년"];

  @override
  void initState() {
    super.initState();
    selectedRepeat = widget.initialSelected;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              margin: EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          Text(
            '반복 설정',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 30),
          Column(
            children: repeatOptions.map((option) {
              final isSelected = selectedRepeat == option;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedRepeat = option;
                  });
                  Navigator.pop(context, option);
                },
                child: Container(
                  margin: EdgeInsets.only(bottom: 12),
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.grey[200] : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? Colors.black : Colors.grey[300]!,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        option,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected ? Colors.black : Colors.grey[700],
                        ),
                      ),
                      if (isSelected)
                        Icon(Icons.check, color: Colors.black, size: 20),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[100],
                foregroundColor: Colors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                '취소',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EventCategorySelector extends StatefulWidget {
  final String? selectedCategoryId;
  final String? selectedCategoryName;
  final Color? selectedCategoryColor;
  final Function(String?, String?, Color?, bool) onCategoryChanged;

  const EventCategorySelector({
    super.key,
    required this.selectedCategoryId,
    required this.selectedCategoryName,
    required this.selectedCategoryColor,
    required this.onCategoryChanged,
  });

  @override
  State<EventCategorySelector> createState() => _EventCategorySelectorState();
}

class _EventCategorySelectorState extends State<EventCategorySelector> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _getCategoriesStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('카테고리를 불러올 수 없습니다.'));
        }

        if (!snapshot.hasData) {
          return const SizedBox.shrink(); // 로딩 상태는 전역에서 처리
        }

        final categories = snapshot.data!;

        return Column(
          children: [
            _buildCategoryItem(
              id: null,
              name: '일반',
              color: const Color(4288585374),
              isSelected: widget.selectedCategoryName == '일반',
            ),
            ...categories
                .map(
                  (category) => _buildCategoryItem(
                    id: category['id'] as String,
                    name: category['name'] as String,
                    color: _parseColor(category['color']),
                    isSelected: widget.selectedCategoryId == category['id'],
                  ),
                )
                .toList(),
            if (categories.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Center(
                  child: Text(
                    '사용자 정의 카테고리가 없습니다.\n"일반" 카테고리를 사용하세요.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                      height: 1.4,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCategoryItem({
    required String? id,
    required String name,
    required Color color,
    required bool isSelected,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        widget.onCategoryChanged(id, name, color, true);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: name == '일반' ? Colors.black : color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                  color: isSelected ? Colors.black : Colors.black87,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check, color: Colors.black, size: 18),
          ],
        ),
      ),
    );
  }

  Stream<List<Map<String, dynamic>>> _getCategoriesStream() {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return Stream.value([]);

      return FirebaseFirestore.instance
          .collection('categories')
          .where('uid', isEqualTo: uid)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(
                  (doc) => {
                    'id': doc.id,
                    'name': doc.data()['name'],
                    'color': doc.data()['color'],
                  },
                )
                .toList(),
          );
    } catch (e) {
      return Stream.value([]);
    }
  }

  Color _parseColor(dynamic colorValue) {
    if (colorValue is int) {
      return Color(colorValue);
    } else if (colorValue is String) {
      try {
        final v = colorValue.trim();
        if (v.startsWith('#')) {
          final hex = v.substring(1);
          final intVal = int.parse(hex, radix: 16);
          return Color(intVal).withOpacity(1);
        } else {
          return Color(int.parse(v));
        }
      } catch (_) {
        return const Color(4288585374);
      }
    }
    return const Color(4288585374);
  }
}
