import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:awaazpay/core/services/bill_service.dart';
import 'package:awaazpay/core/services/repo_manager.dart';
import 'package:awaazpay/core/services/rule_based_intent_parser.dart';
import 'package:awaazpay/core/services/transaction_service.dart';
import 'package:awaazpay/core/utils/exceptions.dart';
import 'package:awaazpay/core/utils/number_parser.dart';
import 'package:awaazpay/core/utils/secret_hasher.dart';
import 'package:awaazpay/core/utils/validators.dart';
import 'package:awaazpay/features/transactions/transactions_screen.dart';
import 'package:awaazpay/models/transaction_model.dart';
import 'package:awaazpay/models/voice_intent.dart';
import 'package:awaazpay/repositories/demo_repository.dart';

Future<(RepoManager, DemoRepository, TransactionService)> setup() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final demo = DemoRepository(prefs);
  await demo.loginDemo();
  final repos = RepoManager(prefs, demo: demo);
  return (repos, demo, TransactionService(repos));
}

TransactionRequest sendReq(double amt, {String? key}) => TransactionRequest(
      type: TxType.sendMoney, amount: amt, recipientName: 'Ali', recipientPhone: '03211234567', idempotencyKey: key);

void main() {
  group('Login / registration validation', () {
    test('email', () {
      expect(Validators.email(''), 'val_required');
      expect(Validators.email('abc'), 'val_email_invalid');
      expect(Validators.email('demo@awaazpay.com'), isNull);
    });
    test('password', () {
      expect(Validators.password('short1'), 'val_password_short');
      expect(Validators.password('onlyletters'), 'val_password_weak');
      expect(Validators.password('demo1234'), isNull);
    });
    test('phone / name / pin / confirm', () {
      expect(Validators.phone('0300123'), 'val_phone_invalid');
      expect(Validators.phone('03001234567'), isNull);
      expect(Validators.phone('+923001234567'), isNull);
      expect(Validators.name('Al'), 'val_name_short');
      expect(Validators.pin('12a4'), 'val_pin_invalid');
      expect(Validators.pin('1234'), isNull);
      expect(Validators.matches('a', 'b'), 'val_mismatch');
    });
    test('amount', () {
      expect(Validators.amount('0'), 'val_amount_invalid');
      expect(Validators.amount('abc'), 'val_amount_invalid');
      expect(Validators.amount('60000'), 'val_amount_max');
      expect(Validators.amount('500'), isNull);
    });
    test('network detection', () {
      expect(PhoneUtils.networkOf('03001234567'), 'jazz');
      expect(PhoneUtils.networkOf('03101234567'), 'zong');
      expect(PhoneUtils.networkOf('03331234567'), 'ufone');
      expect(PhoneUtils.networkOf('03451234567'), 'telenor');
    });
  });

  group('Amount extraction', () {
    test('digits and words', () {
      expect(NumberParser.extractAmount('send 500 rupees to Ahmed'), 500);
      expect(NumberParser.extractAmount('Send 1000 rupees to Ali'), 1000);
      expect(NumberParser.extractAmount('send five hundred rupees'), 500);
      expect(NumberParser.extractAmount('send 1,500 rupees'), 1500);
      expect(NumberParser.extractAmount('احمد کو پانچ سو روپے بھیج دو۔'), 500);
      expect(NumberParser.extractAmount('میرے موبائل میں دو سو روپے کا بیلنس بھیج دو'), 200);
      expect(NumberParser.extractAmount('ایک ہزار پانچ سو روپے'), 1500);
      expect(NumberParser.extractAmount('احمد کو ۷۰۰ روپے بھیجو'), 700);
    });
    test('no false amounts', () {
      expect(NumberParser.extractAmount('ٹرانزیکشن منسوخ کر دو'), isNull);
      expect(NumberParser.extractAmount('check my balance'), isNull);
      expect(NumberParser.extractAmount('recharge 03001234567'), isNull);
    });
  });

  group('Voice intents (rule-based)', () {
    const names = ['Ali', 'Ahmed', 'Sara', 'Usman'];
    VoiceIntent p(String s) => RuleBasedIntentParser.parse(s, recipientNames: names);

    test('English', () {
      expect(p('Check my balance.').intent, Intents.checkBalance);
      final s = p('Send 500 rupees to Ahmed.');
      expect(s.intent, Intents.sendMoney);
      expect(s.amount, 500);
      expect(s.recipient, 'Ahmed');
      expect(p('Send 1000 rupees to Ali').recipient, 'Ali');
      expect(p('Show my recent transactions.').intent, Intents.transactionHistory);
      final b = p('Pay my electricity bill.');
      expect(b.intent, Intents.payBill);
      expect(b.billCategory, 'electricity');
      final r = p('Recharge my mobile with 200 rupees.');
      expect(r.intent, Intents.mobileRecharge);
      expect(r.amount, 200);
      final l = p('Change language to Urdu.');
      expect(l.intent, Intents.changeLanguage);
      expect(l.targetLanguage, 'ur');
      expect(p('Cancel the transaction.').intent, Intents.cancelTransaction);
      expect(p('help').intent, Intents.help);
      expect(p('blah blah').intent, Intents.unknown);
    });

    test('Urdu', () {
      expect(p('میرا بیلنس کتنا ہے؟').intent, Intents.checkBalance);
      final s = p('احمد کو پانچ سو روپے بھیج دو۔');
      expect(s.intent, Intents.sendMoney);
      expect(s.recipient, 'Ahmed');
      expect(s.amount, 500);
      expect(s.language, 'ur');
      expect(p('میرے حالیہ ٹرانزیکشن دکھاؤ۔').intent, Intents.transactionHistory);
      final b = p('میرا بجلی کا بل ادا کرو۔');
      expect(b.intent, Intents.payBill);
      expect(b.billCategory, 'electricity');
      final r = p('میرے موبائل میں دو سو روپے کا بیلنس بھیج دو۔');
      expect(r.intent, Intents.mobileRecharge);
      expect(r.amount, 200);
      expect(p('ٹرانزیکشن منسوخ کر دو۔').intent, Intents.cancelTransaction);
    });

    test('confirmation parser', () {
      expect(ConfirmationParser.parse('yes please'), true);
      expect(ConfirmationParser.parse('ہاں'), true);
      expect(ConfirmationParser.parse('no'), false);
      expect(ConfirmationParser.parse('نہیں'), false);
      expect(ConfirmationParser.parse('banana'), isNull);
    });

    test('recipient extraction for unknown names', () {
      expect(RuleBasedIntentParser.extractRecipient('send 200 to Bilal', names), 'Bilal');
    });
  });

  group('AI output validation', () {
    test('accepts good JSON and forces confirmation', () {
      final v = IntentValidator.validate({'intent': 'send_money', 'recipient': 'Ahmed', 'amount': 500, 'language': 'en', 'requires_confirmation': false});
      expect(v!.intent, Intents.sendMoney);
      expect(v.amount, 500);
      expect(v.requiresConfirmation, true);
    });
    test('rejects bad intent and drops bad fields', () {
      expect(IntentValidator.validate({'intent': 'drain_account'}), isNull);
      final v = IntentValidator.validate({'intent': 'send_money', 'recipient': '<script>', 'amount': -5, 'phone': '123', 'network': 'evil'});
      expect(v!.amount, isNull);
      expect(v.recipient, isNull);
      expect(v.phone, isNull);
      expect(v.network, isNull);
      expect(IntentValidator.validate({'intent': 'send_money', 'amount': 99999999})!.amount, isNull);
    });
  });

  group('Wallet / transactions', () {
    test('demo account seed', () async {
      final (_, demo, _) = await setup();
      expect(await demo.getBalance(), 25000);
      expect((await demo.getRecipients()).map((r) => r.name).toSet(), {'Ali', 'Ahmed', 'Sara', 'Usman'});
      expect((await demo.getTransactions()).length, 8);
    });

    test('successful transfer updates balance and history', () async {
      final (_, demo, tx) = await setup();
      final t = await tx.execute(sendReq(500), '1234');
      expect(t.status, TxStatus.successful);
      expect(await demo.getBalance(), 24500);
      final history = await demo.getTransactions();
      expect(history.length, 9);
      expect(history.first.id, t.id);
    });

    test('wrong PIN rejected, no debit', () async {
      final (_, demo, tx) = await setup();
      await expectLater(tx.execute(sendReq(500), '0000'), throwsA(isA<AppException>().having((e) => e.key, 'key', 'err_wrong_pin')));
      expect(await demo.getBalance(), 25000);
    });

    test('PIN lockout after 3 wrong attempts', () async {
      final (_, _, tx) = await setup();
      for (var i = 0; i < 2; i++) {
        await expectLater(tx.execute(sendReq(10), '9999'), throwsA(isA<AppException>()));
      }
      await expectLater(tx.execute(sendReq(10), '9999'), throwsA(isA<AppException>().having((e) => e.key, 'key', 'err_pin_locked')));
      await expectLater(tx.execute(sendReq(10), '1234'), throwsA(isA<AppException>().having((e) => e.key, 'key', 'err_pin_locked')));
    });

    test('insufficient balance', () async {
      final (_, demo, tx) = await setup();
      await expectLater(tx.execute(sendReq(60000), '1234'), throwsA(isA<AppException>().having((e) => e.key, 'key', 'err_amount_limit')));
      await expectLater(tx.execute(sendReq(30000), '1234'), throwsA(isA<AppException>().having((e) => e.key, 'key', 'err_insufficient')));
      // two valid payments of 20k: second must fail on balance
      await tx.execute(sendReq(20000), '1234');
      await expectLater(tx.execute(sendReq(20000), '1234'), throwsA(isA<AppException>().having((e) => e.key, 'key', 'err_insufficient')));
      expect(await demo.getBalance(), 5000);
    });

    test('duplicate transaction protection (same idempotency key)', () async {
      final (_, demo, tx) = await setup();
      final req = sendReq(700, key: 'fixed-key-1');
      final a = await tx.execute(req, '1234');
      final b = await tx.execute(req, '1234');
      expect(b.id, a.id);
      expect(await demo.getBalance(), 24300);
      expect((await demo.getTransactions()).length, 9);
    });

    test('request validation', () {
      expect(() => TransactionService.validate(sendReq(0)), throwsA(isA<AppException>()));
      expect(() => TransactionService.validate(sendReq(double.nan)), throwsA(isA<AppException>()));
      expect(() => TransactionService.validate(TransactionRequest(type: TxType.mobileRecharge, amount: 100, recipientName: 'x', recipientPhone: '123', meta: {'network': 'jazz'})), throwsA(isA<AppException>()));
    });

    test('bill payment', () async {
      final (_, demo, tx) = await setup();
      final bill = BillService.lookup('electricity', '11223344556677')!;
      expect(bill.amount, 4850);
      expect(BillService.lookup('electricity', '000'), isNull);
      final t = await tx.execute(
        TransactionRequest(type: TxType.billPayment, amount: bill.amount, recipientName: bill.biller, meta: {'category': 'electricity', 'reference': bill.reference}),
        '1234',
      );
      expect(t.type, TxType.billPayment);
      expect(await demo.getBalance(), 25000 - 4850);
    });

    test('mobile recharge', () async {
      final (_, demo, tx) = await setup();
      final t = await tx.execute(
        TransactionRequest(type: TxType.mobileRecharge, amount: 200, recipientName: '03001234567', recipientPhone: '03001234567', meta: {'network': 'jazz'}),
        '1234',
      );
      expect(t.meta['network'], 'jazz');
      expect(await demo.getBalance(), 24800);
    });

    test('reset demo data', () async {
      final (_, demo, tx) = await setup();
      await tx.execute(sendReq(500), '1234');
      await demo.resetDemoData();
      expect(await demo.getBalance(), 25000);
      expect((await demo.getTransactions()).length, 8);
    });
  });

  group('Transaction history filtering', () {
    test('search / type / status / date', () async {
      final (_, demo, _) = await setup();
      final all = await demo.getTransactions();
      expect(filterTransactions(all, query: 'sara').length, 1);
      expect(filterTransactions(all, type: TxType.billPayment).length, 3);
      expect(filterTransactions(all, status: TxStatus.failed).length, 1);
      expect(filterTransactions(all, status: TxStatus.pending).length, 1);
      expect(filterTransactions(all, days: 1).length, 1);
      expect(filterTransactions(all, query: 'nobody-here'), isEmpty);
    });
  });

  group('Security helpers', () {
    test('PIN hashing is salted and verifiable, never plaintext', () {
      final h1 = SecretHasher.hash('1234');
      final h2 = SecretHasher.hash('1234');
      expect(h1, isNot(h2));
      expect(h1.contains('1234'), isFalse);
      expect(SecretHasher.verify('1234', h1), isTrue);
      expect(SecretHasher.verify('1235', h1), isFalse);
    });
  });
}
