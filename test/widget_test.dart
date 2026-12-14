import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jeeny_auto_clicker/core/services/supabase_service.dart';
import 'package:jeeny_auto_clicker/main.dart';

void main() {
  test('a database profile with admin role resolves to admin access', () {
    final decision = SupabaseService.resolveAccessFromProfile({
      'email': 'ooenserat@gmail.com',
      'role': 'admin',
      'subscription_status': 'inactive',
    });

    expect(decision, AccessDecision.admin);
  });

  test('malformed subscription expiry resolves safely as expired', () {
    final decision = SupabaseService.resolveAccessFromProfile(
      {
        'role': 'driver',
        'subscription_status': 'active',
        'subscription_expires_at': 'not-a-date',
      },
      now: DateTime.utc(2026, 12, 14),
    );

    expect(decision, AccessDecision.subscriptionExpired);
  });

  test('an unexpired trial profile resolves to active trial access', () {
    final decision = SupabaseService.resolveAccessFromProfile(
      {
        'role': 'driver',
        'subscription_status': 'trial',
        'subscription_expires_at': '2026-12-15T00:00:00Z',
      },
      now: DateTime.utc(2026, 12, 14),
    );

    expect(decision, AccessDecision.trialActive);
  });

  testWidgets('JeenyAutoClickerApp boots without throwing',
      (WidgetTester tester) async {
    await tester.pumpWidget(const JeenyAutoClickerApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
