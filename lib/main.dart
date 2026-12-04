import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'admin.dart';
import 'cart.dart';
import 'firebase_options.dart'; // generiše se sa: flutterfire configure
import 'pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Cart.i.load();
  runApp(const App());
}

const cream = Color(0xFFFBF6EF), terracotta = Color(0xFFC8643B), brown = Color(0xFF3B2A20), sand = Color(0xFFF1E4D3);

final _router = GoRouter(routes: [
  GoRoute(path: '/', builder: (_, __) => const ShopPage()),
  GoRoute(path: '/artikal/:id', builder: (_, s) => ProductPage(s.pathParameters['id']!)),
  GoRoute(path: '/korpa', builder: (_, __) => const CartPage()),
  GoRoute(path: '/checkout', builder: (_, __) => const CheckoutPage()),
  GoRoute(path: '/hvala/:id', builder: (_, s) => ThanksPage(s.pathParameters['id']!)),
  GoRoute(path: '/admin', builder: (_, __) => const AdminPage()),
]);

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: terracotta, surface: cream),
      scaffoldBackgroundColor: cream,
    );
    return MaterialApp.router(
      title: 'Topli dom',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: base.copyWith(
        textTheme: GoogleFonts.nunitoTextTheme(base.textTheme).apply(bodyColor: brown, displayColor: brown),
        //cardTheme: CardTheme(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
        inputDecorationTheme: InputDecorationTheme(
            filled: true, fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
                backgroundColor: terracotta, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
      ),
    );
  }
}
