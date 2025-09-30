import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'services/firebase_options.dart';
import 'views/main/main_view.dart';
import 'views/auth/auth_welcome_view.dart';
import 'views/todo/category_settings_view.dart';
import 'views/todo/category_management_view.dart';
import 'models/common/loading_state_model.dart';
import 'widgets/global_loading_overlay.dart';

// 앱 시작
void main() async {
  print('=== App Starting ===');
  print('WidgetsFlutterBinding.ensureInitialized() called');
  WidgetsFlutterBinding.ensureInitialized();

  // 시스템 UI 스타일 설정
  print('Setting system UI overlay style');
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.white,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  try {
    print('Initializing Firebase...');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('Firebase initialized successfully');

    // Firebase 초기화 완료 후 올해 이미지들을 모두 로딩하고 앱 시작
  } catch (e) {
    print('Firebase initialization error: $e');
    print('Error stack trace: ${StackTrace.current}');
  }

  print('Running MyApp...');

  // Firebase 초기화 완료 후 앱 실행
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    print('Building MyApp widget');
    return ChangeNotifierProvider(
      create: (context) => LoadingStateModel(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        supportedLocales: const [Locale('ko', 'KR'), Locale('en', 'US')],
        locale: const Locale('ko', 'KR'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          brightness: Brightness.light,
          primarySwatch: Colors.grey,
          fontFamily: "Pretendard",
          textSelectionTheme: TextSelectionThemeData(
            selectionColor: Colors.grey.shade400,
            cursorColor: Colors.grey.shade700,
            selectionHandleColor: Colors.grey.shade700,
          ),
        ),
        builder: (context, child) => CupertinoTheme(
          data: const CupertinoThemeData(primaryColor: Color(0xFF616161)),
          child: GlobalLoadingOverlay(child: child!),
        ),
        home: const AuthWrapper(), // MainScreen() 대신 AuthWrapper 사용
        routes: {
          '/category_settings': (context) => const CategorySettingsPage(),
          '/category_management': (context) => const CategoryManagement(),
        },
      ),
    );
  }
}

// 인증 상태를 감지하고 적절한 화면을 보여주는 래퍼
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    print('Building AuthWrapper widget');
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        print('AuthWrapper - Connection state: ${snapshot.connectionState}');
        print('AuthWrapper - Has data: ${snapshot.hasData}');
        print('AuthWrapper - Has error: ${snapshot.hasError}');
        if (snapshot.hasError) {
          print('AuthWrapper - Error: ${snapshot.error}');
        }

        // 로딩 중일 때
        if (snapshot.connectionState == ConnectionState.waiting) {
          print('AuthWrapper - Showing loading screen');
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
              ),
            ),
          );
        }

        // 로그인된 상태 - 게스트 사용자 또는 인증된 사용자
        if (snapshot.hasData && snapshot.data != null) {
          final user = snapshot.data!;

          // 게스트 사용자인 경우 바로 MainView로
          if (user.isAnonymous) {
            print('AuthWrapper - Guest user, showing MainView');
            return const MainView();
          }

          // 일반 사용자이지만 이메일 미인증인 경우
          if (user.emailVerified == false) {
            print(
              'AuthWrapper - User not verified, redirecting to AuthWelcomeScreen',
            );
            return const AuthWelcomeScreen();
          }

          print('AuthWrapper - User is verified, showing MainView');
          return const MainView();
        }

        // 로그인되지 않은 상태 - 웰컴 화면으로 (게스트 모드 지원)
        print('AuthWrapper - User is not logged in, showing AuthWelcomeScreen');
        return const AuthWelcomeScreen();
      },
    );
  }
}
