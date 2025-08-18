import 'package:flutter/material.dart';
import 'add_event.dart';
import '../../services/firebase_services.dart';
import 'dart:ui';
import '../../widgets/plan/plan_calendar_section.dart';
import '../../widgets/plan/plan_list_section.dart';

class EventView extends StatefulWidget {
  const EventView({super.key});

  @override
  State<EventView> createState() => _EventViewState();
}

class _EventViewState extends State<EventView> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60),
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
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Left - Brand Logo
                      Text(
                        'Schedy',
                        style: TextStyle(
                          fontFamily: 'FiraSans',
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                          fontSize: 18,
                          letterSpacing: 1.5,
                        ),
                      ),
                      // Right - Add Event Button
                      GestureDetector(
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddEvent(
                                focusedDay: _selectedDay ?? _focusedDay,
                              ),
                            ),
                          );
                          if (result != null &&
                              result['start'] != null &&
                              result['title'] != null) {
                            await savePlan(
                              title: result['title'],
                              memo: result['memo'],
                              start: result['start'],
                              end: result['end'],
                              color: result['color'] ?? Colors.amber.value,
                              repeat: result['repeat'],
                              categoryId: result['categoryId'],
                              categoryName: result['categoryName'],
                              categoryColor: result['categoryColor'],
                              allDay: result['allDay'] == true,
                              hasTime: result['hasTime'] == true,
                            );
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.all(0),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.add, size: 20, color: Colors.black),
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 100),
          child: Column(
            children: [
              // Calendar Section
              PlanCalendarSection(
                focusedDay: _focusedDay,
                selectedDay: _selectedDay,
                onDaySelected: (date) {
                  setState(() {
                    _selectedDay = date;
                  });
                },
                onMonthChanged: (date) {
                  setState(() {
                    _focusedDay = date;
                  });
                },
              ),
              const SizedBox(height: 55),
              // 일정 목록 섹션
              PlanListSection(selectedDay: _selectedDay),
              SizedBox(height: 100), // 하단 여백
            ],
          ),
        ),
      ),
    );
  }
}
