import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firebase_services.dart';
import '../../widgets/todo/todo_categories_section.dart';

class AddEvent extends StatefulWidget {
  final DateTime focusedDay;
  final bool editMode;
  final Map<String, dynamic>? editData;

  const AddEvent({
    super.key,
    required this.focusedDay,
    this.editMode = false,
    this.editData,
  });

  @override
  State<AddEvent> createState() => _AddEventState();
}

class _AddEventState extends State<AddEvent> {
  DateTime? _startDateTime;
  DateTime? _endDateTime;
  String _selectedRepeat = "매일"; // 반복 설정

  // Category selection (shared with todos)
  String? _selectedCategoryId;
  String? _selectedCategoryName;
  Color? _selectedCategoryColor;
  bool _swipeFromRight = true;
  bool _isAllDay = false;

  late TextEditingController _titleController;
  late TextEditingController _memoController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _memoController = TextEditingController();

    // 수정 모드인 경우 기존 데이터 로드
    if (widget.editMode && widget.editData != null) {
      _loadEditData();
    } else {
      // 기본값으로 초기화
      _startDateTime = null;
      _endDateTime = null;
      _selectedRepeat = "매일";
      _isAllDay = false;
      // 기본 카테고리를 Firebase에서 불러와 초기 설정 (사용자가 선택하지 않아도 색이 저장되도록)
      _initDefaultCategory();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _loadEditData() {
    final data = widget.editData!;

    // 제목과 메모 설정
    _titleController.text = data['title'] ?? '';
    _memoController.text = data['memo'] ?? '';

    // 시작/종료 시간 설정
    if (data['start'] != null) {
      _startDateTime = DateTime.tryParse(data['start']);
    }
    if (data['end'] != null) {
      _endDateTime = DateTime.tryParse(data['end']);
    }

    // 카테고리 설정
    if (data['categoryId'] != null) {
      _selectedCategoryId = data['categoryId'] as String?;
    }
    if (data['categoryName'] != null) {
      _selectedCategoryName = data['categoryName'] as String?;
    }
    if (data['categoryColor'] != null) {
      _selectedCategoryColor = Color(data['categoryColor'] as int);
    } else if (data['color'] != null) {
      // backward compatibility if only color was provided
      _selectedCategoryColor = Color(data['color'] as int);
    }

    // 편집 모드에서 카테고리 이름/ID가 없고 색만 있는 경우, 색으로 카테고리 역추적
    if ((_selectedCategoryName == null || _selectedCategoryName!.isEmpty) &&
        _selectedCategoryColor != null) {
      _resolveCategoryFromColor(_selectedCategoryColor!);
    }

    // 반복 설정
    _selectedRepeat = data['repeat'] ?? "매일";
    // 하루종일 설정 (있으면 반영)
    if (data['allDay'] == true) {
      _isAllDay = true;
    }
  }

  Future<void> _resolveCategoryFromColor(Color color) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final snap = await FirebaseFirestore.instance
          .collection('categories')
          .where('uid', isEqualTo: uid)
          .get();
      for (final d in snap.docs) {
        final data = d.data();
        final c = data['color'];
        if (c is int && c == color.value) {
          setState(() {
            _selectedCategoryId = d.id;
            _selectedCategoryName = data['name'] as String?;
            _selectedCategoryColor = Color(c);
          });
          return;
        }
      }
    } catch (_) {}
  }

  Future<void> _initDefaultCategory() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('categories')
          .where('uid', isEqualTo: uid)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isEmpty) {
        // 카테고리가 하나도 없으면 "일반"으로 안전한 기본값 설정
        setState(() {
          _selectedCategoryId = null;
          _selectedCategoryName = '일반';
          _selectedCategoryColor = const Color(4288585374);
        });
        return;
      }

      // "일반" 카테고리를 찾고, 없으면 UI 기본값으로 "일반"을 강제 설정
      QueryDocumentSnapshot<Map<String, dynamic>>? generalDoc;
      for (final d in snapshot.docs) {
        final data = d.data();
        if ((data['name'] as String?) == '일반') {
          generalDoc = d;
          break;
        }
      }

      if (generalDoc != null) {
        final data = generalDoc.data();
        final dynamic colorValue = data['color'];

        Color resolvedColor;
        if (colorValue is int) {
          resolvedColor = Color(colorValue);
        } else if (colorValue is String) {
          try {
            final v = colorValue.trim();
            if (v.startsWith('#')) {
              final hex = v.substring(1);
              final intVal = int.parse(hex, radix: 16);
              resolvedColor = Color(intVal).withOpacity(1);
            } else {
              resolvedColor = Color(int.parse(v));
            }
          } catch (_) {
            resolvedColor = const Color(4288585374);
          }
        } else {
          resolvedColor = const Color(4288585374);
        }

        setState(() {
          _selectedCategoryId = null; // "일반"은 id를 null로 유지
          _selectedCategoryName = '일반';
          _selectedCategoryColor = resolvedColor;
        });
      } else {
        // 사용자의 카테고리에 "일반"이 없더라도 UI 기본값은 항상 "일반"
        setState(() {
          _selectedCategoryId = null;
          _selectedCategoryName = '일반';
          _selectedCategoryColor = const Color(4288585374);
        });
      }
    } catch (_) {
      // 실패 시에도 안전한 기본값 설정
      if (!mounted) return;
      setState(() {
        _selectedCategoryId = null;
        _selectedCategoryName = '일반';
        _selectedCategoryColor = const Color(4288585374);
      });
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
            _startDateTime ??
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
                      mode: _isAllDay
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
      setState(() {
        _startDateTime = picked;
      });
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
            _endDateTime ??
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
                      mode: _isAllDay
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
      setState(() {
        _endDateTime = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AddEventAppBar(
        isEditMode: widget.editMode,
        onSave: () async {
          if (_titleController.text.isNotEmpty) {
            var start = _startDateTime ?? widget.focusedDay;
            var end = _endDateTime ?? start;
            if (_isAllDay) {
              start = DateTime(start.year, start.month, start.day, 0, 0);
              end = DateTime(end.year, end.month, end.day, 23, 59);
            }
            Navigator.pop(context, {
              'title': _titleController.text,
              'memo': _memoController.text,
              'start': start,
              'end': end,
              'repeat': _selectedRepeat,
              'allDay': _isAllDay,
              'hasTime':
                  !_isAllDay &&
                  (_startDateTime != null || _endDateTime != null),
              'categoryId': _selectedCategoryId,
              'categoryName': _selectedCategoryName,
              'categoryColor': _selectedCategoryColor?.value,
              // keep legacy color for compatibility
              'color': _selectedCategoryColor?.value,
            });
          }
        },
      ),
      body: AddEventBody(
        titleController: _titleController,
        memoController: _memoController,
        startDateTime: _startDateTime,
        endDateTime: _endDateTime,
        pickStartTime: _pickStartTime,
        pickEndDateTime: _pickEndDateTime,
        isAllDay: _isAllDay,
        onToggleAllDay: () {
          setState(() {
            _isAllDay = !_isAllDay;
          });
        },
        selectedRepeat: _selectedRepeat,
        selectedCategoryId: _selectedCategoryId,
        selectedCategoryName: _selectedCategoryName,
        selectedCategoryColor: _selectedCategoryColor,
        swipeFromRight: _swipeFromRight,
        onCategoryChanged:
            (String? id, String? name, Color? color, bool swipeFromRight) {
              setState(() {
                _selectedCategoryId = id;
                _selectedCategoryName = name;
                _selectedCategoryColor = color;
                _swipeFromRight = swipeFromRight;
              });
            },
        onRepeatChanged: (repeat) {
          setState(() {
            _selectedRepeat = repeat;
          });
        },
        selectedDay: widget.focusedDay,
        onTodoCategorySelected: (String idOrName, Color color) async {
          if (idOrName == '일반') {
            setState(() {
              _selectedCategoryId = null;
              _selectedCategoryName = '일반';
              _selectedCategoryColor = color;
            });
            return;
          }
          try {
            final snap = await FirebaseFirestore.instance
                .collection('categories')
                .doc(idOrName)
                .get();
            final data = snap.data();
            setState(() {
              _selectedCategoryId = idOrName;
              _selectedCategoryName = data != null
                  ? data['name'] as String?
                  : null;
              _selectedCategoryColor = color;
            });
          } catch (_) {
            setState(() {
              _selectedCategoryId = idOrName;
              _selectedCategoryName = null;
              _selectedCategoryColor = color;
            });
          }
        },
      ),
    );
  }
}

class AddEventAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onSave;
  final bool isEditMode;

  const AddEventAppBar({
    super.key,
    required this.onSave,
    this.isEditMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(
        isEditMode ? '일정 수정' : '새 일정',
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w300,
          fontSize: 15,
        ),
      ),
      centerTitle: false,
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

class AddEventBody extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController memoController;
  final DateTime? startDateTime;
  final DateTime? endDateTime;
  final VoidCallback pickStartTime;
  final VoidCallback pickEndDateTime;
  final bool isAllDay;
  final VoidCallback onToggleAllDay;
  final String selectedRepeat;
  final ValueChanged<String> onRepeatChanged;
  final String? selectedCategoryId;
  final String? selectedCategoryName;
  final Color? selectedCategoryColor;
  final bool swipeFromRight;
  final Function(String?, String?, Color?, bool) onCategoryChanged;
  final DateTime selectedDay;
  final void Function(String, Color) onTodoCategorySelected;

  const AddEventBody({
    super.key,
    required this.titleController,
    required this.memoController,
    required this.startDateTime,
    required this.endDateTime,
    required this.pickStartTime,
    required this.pickEndDateTime,
    required this.isAllDay,
    required this.onToggleAllDay,
    required this.selectedRepeat,
    required this.onRepeatChanged,
    required this.selectedCategoryId,
    required this.selectedCategoryName,
    required this.selectedCategoryColor,
    required this.swipeFromRight,
    required this.onCategoryChanged,
    required this.selectedDay,
    required this.onTodoCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CenteredLabel(text: 'TITLE', lineWidth: 48),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: titleController,
                decoration: InputDecoration(
                  hintText: '제목을 입력하세요',
                  hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const CenteredLabel(text: 'CATEGORIES', lineWidth: 48),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: TodoCategoriesSection(
              selectedCategoryId: selectedCategoryId,
              selectedCategoryColor: selectedCategoryColor,
              onCategorySelected: onTodoCategorySelected,
              getColorFromString: (value) {
                try {
                  if (value is int) return Color(value);
                  if (value is String) {
                    final v = value.trim();
                    if (v.startsWith('#')) {
                      final hex = v.substring(1);
                      final intVal = int.parse(hex, radix: 16);
                      return Color(intVal).withOpacity(1);
                    }
                    final intVal = int.parse(v);
                    return Color(intVal);
                  }
                } catch (_) {}
                return Colors.grey;
              },
              showHeader: false,
            ),
          ),
          const SizedBox(height: 24),
          const CenteredLabel(text: 'TIME', lineWidth: 48),
          const SizedBox(height: 12),
          AddEventTimeRow(
            startDateTime: startDateTime,
            endDateTime: endDateTime,
            pickStartTime: pickStartTime,
            pickEndDateTime: pickEndDateTime,
            isAllDay: isAllDay,
            onToggleAllDay: onToggleAllDay,
          ),
          const SizedBox(height: 24),
          const CenteredLabel(text: 'REPEAT', lineWidth: 48),
          const SizedBox(height: 12),
          AddEventRepeatButton(
            selectedRepeat: selectedRepeat,
            onRepeatChanged: onRepeatChanged,
          ),
          const SizedBox(height: 24),
          const CenteredLabel(text: 'MEMO', lineWidth: 48),
          const SizedBox(height: 12),
          AddEventMemoField(controller: memoController),
        ],
      ),
    );
  }
}

// Legacy title field removed in favor of squared style inline

class AddEventTimeRow extends StatelessWidget {
  final DateTime? startDateTime;
  final DateTime? endDateTime;
  final VoidCallback pickStartTime;
  final VoidCallback pickEndDateTime;
  final bool isAllDay;
  final VoidCallback onToggleAllDay;

  const AddEventTimeRow({
    super.key,
    required this.startDateTime,
    required this.endDateTime,
    required this.pickStartTime,
    required this.pickEndDateTime,
    required this.isAllDay,
    required this.onToggleAllDay,
  });

  String _formatDateTime(DateTime? dt, {String empty = '시작 시간'}) {
    if (dt == null) return empty;
    final m = dt.month.toString();
    final d = dt.day.toString();
    if (isAllDay) {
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
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                GestureDetector(
                  onTap: pickStartTime,
                  child: Text(
                    _formatDateTime(
                      startDateTime,
                      empty: isAllDay ? '시작 날짜' : '시작 시간',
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
                      endDateTime,
                      empty: isAllDay ? '종료 날짜' : '종료 시간',
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onToggleAllDay,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isAllDay ? Colors.black : Colors.white,
                border: Border.all(color: Colors.grey[200]!),
                borderRadius: BorderRadius.zero,
              ),
              child: Text(
                'all day',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isAllDay ? Colors.white : Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AddEventMemoField extends StatelessWidget {
  final TextEditingController controller;
  const AddEventMemoField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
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
          ),
          maxLines: 4,
        ),
      ),
    );
  }
}

class AddEventRepeatButton extends StatefulWidget {
  final String selectedRepeat;
  final ValueChanged<String> onRepeatChanged;

  const AddEventRepeatButton({
    super.key,
    required this.selectedRepeat,
    required this.onRepeatChanged,
  });

  @override
  State<AddEventRepeatButton> createState() => _AddEventRepeatButtonState();
}

class _AddEventRepeatButtonState extends State<AddEventRepeatButton> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        // 팝업창 표시
        final result = await showModalBottomSheet<String>(
          context: context,
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          isScrollControlled: true,
          builder: (context) => RepeatSelectionBottomSheet(),
        );

        // 선택된 값이 있으면 콜백 호출
        if (result != null) {
          widget.onRepeatChanged(result);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey[200]!),
        ),
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              widget.selectedRepeat,
              style: TextStyle(
                fontSize: 16,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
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
  const RepeatSelectionBottomSheet({super.key});

  @override
  State<RepeatSelectionBottomSheet> createState() =>
      _RepeatSelectionBottomSheetState();
}

class _RepeatSelectionBottomSheetState
    extends State<RepeatSelectionBottomSheet> {
  String selectedRepeat = "매일";

  final List<String> repeatOptions = ["매일", "매주", "격주", "매월", "매년"];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 상단 드래그 핸들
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
          // 제목
          Text(
            '반복 설정',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 30),
          // 반복 옵션들
          Column(
            children: repeatOptions.map((option) {
              final isSelected = selectedRepeat == option;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedRepeat = option;
                  });
                  // 선택 후 팝업 닫기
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
          // 취소 버튼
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

// 자연어로 파싱된 할일의 최종 확인 화면
class TodoConfirmationScreen extends StatefulWidget {
  final Map<String, dynamic> parsedData;
  final String originalInput;

  const TodoConfirmationScreen({
    super.key,
    required this.parsedData,
    required this.originalInput,
  });

  @override
  State<TodoConfirmationScreen> createState() => _TodoConfirmationScreenState();
}

class _TodoConfirmationScreenState extends State<TodoConfirmationScreen> {
  late TextEditingController _titleController;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late String _selectedCategory;
  late Color _selectedColor;

  final Map<String, Color> categoryColors = {
    '업무': Colors.blue,
    '운동': Colors.green,
    '공부': Colors.purple,
    '쇼핑': Colors.orange,
    '건강': Colors.red,
    '사교': Colors.pink,
    '가사': Colors.teal,
    '여행': Colors.indigo,
    '취미': Colors.amber,
    '기타': Colors.grey,
  };

  @override
  void initState() {
    super.initState();

    // 파싱된 데이터로 초기화
    _titleController = TextEditingController(
      text: widget.parsedData['summary'] ?? '',
    );

    // 날짜 설정
    final dateStr =
        widget.parsedData['date'] ??
        DateTime.now().toIso8601String().split('T')[0];
    _selectedDate = DateTime.parse(dateStr);

    // 시간 설정
    final timeStr = widget.parsedData['time'];
    if (timeStr != null) {
      final parts = timeStr.split(':');
      _selectedTime = TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    } else {
      _selectedTime = TimeOfDay.now();
    }

    // 카테고리 설정
    _selectedCategory = widget.parsedData['category'] ?? '기타';
    _selectedColor = categoryColors[_selectedCategory] ?? Colors.grey;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _selectCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _selectedColor = categoryColors[category] ?? Colors.grey;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          '할일 확인',
          style: TextStyle(
            color: Colors.grey[700],
            fontWeight: FontWeight.w600,
            fontSize: 22,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.grey[700]),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              // 할일 저장
              final dateTime = DateTime(
                _selectedDate.year,
                _selectedDate.month,
                _selectedDate.day,
                _selectedTime.hour,
                _selectedTime.minute,
              );

              try {
                await saveParsedTodo(
                  title: _titleController.text,
                  date: dateTime.toIso8601String(),
                  categoryId: _selectedCategory,
                  categoryName: _selectedCategory,
                  categoryColor: _selectedColor.value,
                );

                if (mounted) {
                  Navigator.pop(context, true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '할일이 저장되었습니다.',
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
                        side: BorderSide(color: Colors.grey[200]!, width: 1),
                      ),
                      behavior: SnackBarBehavior.floating,
                      margin: EdgeInsets.all(16),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '저장 중 오류가 발생했습니다: $e',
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
                        side: BorderSide(color: Colors.grey[200]!, width: 1),
                      ),
                      behavior: SnackBarBehavior.floating,
                      margin: EdgeInsets.all(16),
                    ),
                  );
                }
              }
            },
            child: Text(
              '확인',
              style: TextStyle(
                color: Colors.blue,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 원본 입력 텍스트
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '입력한 텍스트',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    widget.originalInput,
                    style: TextStyle(fontSize: 16, color: Colors.grey[800]),
                  ),
                ],
              ),
            ),

            SizedBox(height: 24),

            // 제목 입력
            Text(
              '할일 제목',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: '할일 제목을 입력하세요',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),

            SizedBox(height: 24),

            // 날짜 선택
            Text(
              '날짜',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 8),
            GestureDetector(
              onTap: _selectDate,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_selectedDate.year}년 ${_selectedDate.month}월 ${_selectedDate.day}일',
                      style: TextStyle(fontSize: 16),
                    ),
                    Icon(Icons.calendar_today, color: Colors.grey[600]),
                  ],
                ),
              ),
            ),

            SizedBox(height: 24),

            // 시간 선택
            Text(
              '시간',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 8),
            GestureDetector(
              onTap: _selectTime,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(fontSize: 16),
                    ),
                    Icon(Icons.access_time, color: Colors.grey[600]),
                  ],
                ),
              ),
            ),

            SizedBox(height: 24),

            // 카테고리 선택
            Text(
              '카테고리',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categoryColors.entries.map((entry) {
                final isSelected = _selectedCategory == entry.key;
                return GestureDetector(
                  onTap: () => _selectCategory(entry.key),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? entry.value : Colors.grey[200],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? entry.value : Colors.grey[300]!,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[700],
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
