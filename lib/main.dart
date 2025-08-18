import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'screens/main_screen.dart';
import 'pages/auth/auth_welcome_screen.dart';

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
  } catch (e) {
    print('Firebase initialization error: $e');
    print('Error stack trace: ${StackTrace.current}');
  }

  print('Running MyApp...');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    print('Building MyApp widget');
    return MaterialApp(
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
        fontFamily: "GothicA1",
        textSelectionTheme: TextSelectionThemeData(
          selectionColor: Colors.grey.shade400,
          cursorColor: Colors.grey.shade700,
          selectionHandleColor: Colors.grey.shade700,
        ),
      ),
      builder: (context, child) => CupertinoTheme(
        data: const CupertinoThemeData(primaryColor: Color(0xFF616161)),
        child: child!,
      ),
      home: const AuthWrapper(), // MainScreen() 대신 AuthWrapper 사용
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

        // 로그인된 상태 - 이메일 인증 여부 확인 후 메인 화면으로
        if (snapshot.hasData && snapshot.data != null) {
          final user = snapshot.data!;
          // 미인증이면 즉시 차단하고 환영 화면으로 보냄
          if (user.emailVerified == false) {
            print(
              'AuthWrapper - User not verified, redirecting to AuthWelcomeScreen',
            );
            return const AuthWelcomeScreen();
          }

          print('AuthWrapper - User is verified, showing MainScreen');
          return const MainScreen();
        }

        // 로그인되지 않은 상태 - 웰컴 화면으로
        print('AuthWrapper - User is not logged in, showing AuthWelcomeScreen');
        return const AuthWelcomeScreen();
      },
    );
  }
}
