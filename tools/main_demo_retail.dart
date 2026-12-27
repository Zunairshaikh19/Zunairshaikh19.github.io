// Web demo entry point for the Retail Banking app. build_demos.sh copies it
// into lib/ for the build. Unlike the normal entry points it can:
//   ?demo=1        sign the demo user in (real login + OTP flow, mock backend)
//   ?brand=harbor  switch the white-label tenant
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/di.dart';
import 'core/config/brand_config.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/otp/domain/otp.dart';
import 'features/profile/domain/profile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final brand = Brands.byId(query['brand'] ?? 'zenith');
  await configureDependencies(brand);

  Profile? profile;
  if (query['demo'] == '1') {
    final auth = sl<AuthRepository>();
    final challenge = await auth.login('demo', 'Demo@1234');
    final token = await sl<OtpRepository>().verify(challenge.id, '123456');
    profile = await auth.createSession(token);
  }
  runApp(BankApp(brand: brand, demoProfile: profile));
}
