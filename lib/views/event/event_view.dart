import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'event_add_view.dart';
import 'dart:ui';
import 'sections/event_calendar_section_view.dart';
import 'sections/event_list_section_view.dart';
import '../../viewmodels/event/event_viewmodel.dart';
import '../../viewmodels/event/event_creation_viewmodel.dart';
import '../../widgets/custom_app_bar.dart';
import 'bottomsheets/event_input_bottom_sheet_view.dart';
import '../search/search_view.dart';

class EventView extends StatefulWidget {
  const EventView({super.key});

  @override
  State<EventView> createState() => _EventViewState();
}

class _EventViewState extends State<EventView> {
  late final EventViewModel _viewModel;
  late final EventCreationViewModel _creationViewModel;
  bool _isPageLoading = true; // 페이지 로딩 상태

  @override
  void initState() {
    super.initState();
    _viewModel = EventViewModel()..init();
    _creationViewModel = EventCreationViewModel();

    // 초기 데이터 로딩 완료 후 로딩 숨기기
    _initializeData();
  }

  @override
  void dispose() {
    _creationViewModel.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    try {
      // 간단한 지연 후 로딩 완료 (복잡한 대기 로직 제거)
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        setState(() {
          _isPageLoading = false;
        });
        print('[EventView] Loading completed, showing content');
      }
    } catch (e) {
      print('[EventView] Error during data initialization: $e');
      if (mounted) {
        setState(() {
          _isPageLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        onSearchTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SearchView()),
          );
        },
        actionWidget: GestureDetector(
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventAddView(
                  focusedDay: _viewModel.selectedDay ?? _viewModel.focusedDay,
                ),
              ),
            );
            if (result != null &&
                result['start'] != null &&
                result['title'] != null) {
              await _viewModel.saveFromResult(result);
            }
          },
          child: Container(
            padding: EdgeInsets.all(0),
            decoration: BoxDecoration(
              color: Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              'assets/plus_icon.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(
                Colors.black,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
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
          : ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) {
                return SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 24, 0, 100),
                    child: Column(
                      children: [
                        // Calendar Section
                        PlanCalendarSection(
                          focusedDay: _viewModel.focusedDay,
                          selectedDay: _viewModel.selectedDay,
                          onDaySelected: (date) {
                            _viewModel.onDaySelected(date);
                          },
                          onMonthChanged: (date) {
                            _viewModel.onMonthChanged(date);
                          },
                        ),
                        // 일정 목록 섹션
                        PlanListSection(selectedDay: _viewModel.selectedDay),
                        SizedBox(height: 100), // 하단 여백
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      onPressed: () => _showEventInputBottomSheet(),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 4,
      shape: const CircleBorder(),
      child: const Icon(Icons.add, size: 20),
    );
  }

  void _showEventInputBottomSheet() {
    // selectedDay가 null일 수 있으므로 안전하게 처리
    final selectedDay = _viewModel.selectedDay ?? _viewModel.focusedDay;

    print('=== 이벤트 입력 바텀시트 디버깅 ===');
    print('selectedDay: $selectedDay (타입: ${selectedDay.runtimeType})');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.white,
      builder: (context) {
        return EventInputBottomSheetView(
          selectedDay: selectedDay,
          onSubmit: (text, selectedDay, categoryId, parsedResult) async {
            print('=== onSubmit 콜백 디버깅 ===');
            print(
              '텍스트: $text, 날짜: $selectedDay (타입: ${selectedDay.runtimeType}), 카테고리: $categoryId, 파싱결과: $parsedResult',
            );

            try {
              // 자연어 파싱 결과를 활용하여 일정 생성
              if (parsedResult != null) {
                print('파싱된 결과로 일정 생성: $parsedResult');
                print('사용할 카테고리 ID: $categoryId');

                // ViewModel의 메서드를 사용하여 이벤트 결과 변환
                final eventResult = await _creationViewModel
                    .convertToEventResult(
                      parsedResult,
                      selectedDay,
                      text,
                      categoryId,
                    );

                print('변환된 eventResult: $eventResult');
                await _viewModel.saveFromResult(eventResult);
              } else {
                // 파싱 결과가 없으면 기본 텍스트로 일정 생성
                print('파싱 결과 없음, 기본 텍스트 사용');
                print('사용할 카테고리 ID: $categoryId');

                final result = await _creationViewModel
                    .createDefaultEventResult(text, selectedDay, categoryId);

                print('생성된 result: $result');
                await _viewModel.saveFromResult(result);
              }

              if (mounted) {
                Navigator.of(context).pop();
                _showSuccessMessage();
              }
            } catch (e) {
              print('일정 생성 중 오류 발생: $e (타입: ${e.runtimeType})');
              if (mounted) {
                _showErrorMessage(e);
              }
            }
          },
        );
      },
    );
  }

  /// 성공 메시지 표시
  void _showSuccessMessage() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('일정이 생성되었습니다.')));
  }

  /// 에러 메시지 표시
  void _showErrorMessage(dynamic error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('일정 생성에 실패했습니다: $error')));
  }
}
