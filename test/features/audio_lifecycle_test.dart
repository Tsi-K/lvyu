import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_port.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('安卓通知栏/系统手势只让应用 inactive：当前页面录音继续；真正隐藏后台才收麦', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    final FakeRecorder recorder = FakeRecorder();
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await tester.pumpWidget(LvyuApp(
      askProfile: false,
      recorder: recorder,
      player: player,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ));
    await tester.pumpAndSettle();
    await recorder.start();
    expect(recorder.current, RecorderState.recording);

    // 下拉通知栏、控制中心或系统手势：应用仍停留当前页面，只进入 inactive。
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(recorder.current, RecorderState.recording,
        reason: '通知栏遮挡或系统手势失焦不应打断当前页面的录音');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(recorder.current, RecorderState.recording);

    // 手势过程中可能连续收到 inactive，不能累积成停止。
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(recorder.current, RecorderState.recording);

    // 真正离开可见页面进入后台才停止，避免后台偷偷占用麦克风。
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(recorder.current, isNot(RecorderState.recording));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
