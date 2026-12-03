import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../shared/messages/messages_ko.dart';
import '../../../shared/result/result.dart';
import '../../audio/domain/audio_controller.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/domain/auth_snapshot.dart';
import '../../librarian/data/memory_conversation_records.dart';
import '../../recommendation/data/memory_recommendation_history.dart';

enum SettingsSection {
  main,
  consent,
  conversations,
  recommendations,
  privacy,
  conversationDetail,
  historyCard,
  audio,
  deleteConfirm,
  logoutConfirm,
  accountDeleteConfirm,
  appInfo,
  legal,
}

/// K01~K13 are states of one settings route. Server storage and account deletion
/// remain unavailable until the security contract is verified.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    required this.conversations,
    required this.history,
    required this.audio,
    this.auth,
    super.key,
  });

  final MemoryConversationRecords conversations;
  final MemoryRecommendationHistory history;
  final AudioController audio;
  final AuthRepository? auth;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SettingsSection _section = SettingsSection.main;
  AuthSnapshot _auth = const AuthSnapshot.guest();
  StreamSubscription<AuthSnapshot>? _authChanges;
  SavedConversation? _selected;
  RecommendationHistoryItem? _historySelection;
  bool _deleteAll = false;
  bool _busy = false;
  String? _error;
  int _loadEpoch = 0;
  Future<Result<List<SavedConversation>>>? _conversationFuture;
  Future<Result<List<RecommendationHistoryItem>>>? _historyFuture;

  bool get _signedIn => _auth.status == AuthStatus.authenticated;

  @override
  void initState() {
    super.initState();
    _auth = widget.auth?.current ?? const AuthSnapshot.guest();
    _authChanges = widget.auth?.changes.listen((value) {
      if (!mounted) return;
      setState(() {
        _auth = value;
        _selected = null;
        _historySelection = null;
        _section = SettingsSection.main;
        _error = null;
        _loadEpoch++;
        _conversationFuture = null;
        _historyFuture = null;
      });
    });
    widget.audio.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    widget.audio.removeListener(_refresh);
    super.dispose();
  }

  void _show(SettingsSection section) => setState(() {
    _section = section;
    _error = null;
    _loadEpoch++;
    if (section == SettingsSection.conversations) {
      _conversationFuture = widget.conversations.list();
    }
    if (section == SettingsSection.recommendations) {
      _historyFuture = widget.history.list();
    }
  });

  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _error = messageFor('error.unknown'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _row(String title, SettingsSection section, {String? subtitle}) =>
      ListTile(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _show(section),
      );

  Widget _notice(String message) =>
      Padding(padding: const EdgeInsets.all(16), child: Text(message));

  Widget _main() => ListView(
    children: [
      _notice(_signedIn ? '로그인된 계정의 설정' : '게스트 · 기록은 이 기기 세션에만 남아요.'),
      _row('대화 저장 동의', SettingsSection.consent),
      _row('대화 기록', SettingsSection.conversations),
      _row('추천 이력', SettingsSection.recommendations),
      _row('오디오 설정', SettingsSection.audio),
      _row('개인정보 및 계정', SettingsSection.privacy),
      _row('앱 정보 및 출처', SettingsSection.appInfo),
      _row('약관 및 개인정보처리방침', SettingsSection.legal),
    ],
  );

  Widget _consent() => ListView(
    children: [
      _notice('대화 저장은 기본적으로 꺼져 있습니다. 서버 저장 기능은 현재 비활성화되어 있어요.'),
      SwitchListTile(
        title: const Text('대화 저장 동의'),
        subtitle: Text(
          _signedIn ? '이 세션의 합성 테스트 기록에만 적용됩니다.' : '로그인 후 선택할 수 있어요.',
        ),
        value: widget.conversations.saveConversations,
        onChanged: _signedIn
            ? (value) {
                final result = widget.conversations.setConsent(value);
                if (result.failureOrNull case final failure?) {
                  setState(() => _error = messageFor(failure.messageKey));
                } else {
                  setState(() {});
                }
              }
            : null,
      ),
      if (_signedIn && widget.conversations.saveConversations)
        _notice('동의를 철회하면 새 기록 저장이 즉시 중단됩니다.'),
    ],
  );

  Widget _conversations() {
    if (!_signedIn) return _notice('게스트 대화는 영구 저장되지 않습니다.');
    final epoch = _loadEpoch;
    return FutureBuilder(
      future: _conversationFuture,
      builder: (context, snapshot) {
        if (epoch != _loadEpoch) return const SizedBox.shrink();
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final result = snapshot.data!;
        if (result.failureOrNull case final failure?) {
          return _notice(messageFor(failure.messageKey));
        }
        final records = result.valueOrNull!;
        if (records.isEmpty) return _notice('저장된 대화가 없어요.');
        return ListView(
          children: [
            for (final item in records)
              ListTile(
                title: Text(
                  '${item.savedAt.toLocal().year}.${item.savedAt.toLocal().month}.${item.savedAt.toLocal().day} 대화',
                ),
                subtitle: const Text('저장된 대화 보기'),
                onTap: () {
                  _selected = item;
                  _show(SettingsSection.conversationDetail);
                },
              ),
            ListTile(
              title: const Text('모든 대화 기록 삭제'),
              onTap: () {
                _deleteAll = true;
                _show(SettingsSection.deleteConfirm);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _detail() {
    final item = _selected;
    if (!_signedIn || item == null) return _notice('대화를 표시할 수 없어요.');
    return ListView(
      children: [
        for (final message in item.messages) _notice(message),
        ListTile(
          title: const Text('이 대화 삭제'),
          onTap: () {
            _deleteAll = false;
            _show(SettingsSection.deleteConfirm);
          },
        ),
      ],
    );
  }

  Widget _recommendations() {
    final epoch = _loadEpoch;
    return FutureBuilder(
      future: _historyFuture,
      builder: (context, snapshot) {
        if (epoch != _loadEpoch) return const SizedBox.shrink();
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final result = snapshot.data!;
        if (result.failureOrNull case final failure?) {
          return _notice(messageFor(failure.messageKey));
        }
        final items = result.valueOrNull!;
        if (items.isEmpty) return _notice('이 세션의 추천 이력이 없어요.');
        return ListView(
          children: [
            _notice('추천 이력은 개인 책장과 별개이며, 이 세션이 끝나면 사라집니다.'),
            for (final item in items)
              ListTile(
                title: Text(item.book.title),
                subtitle: Text(
                  item.response == null
                      ? '추천됨'
                      : item.response == RecommendationResponse.accepted
                      ? '수락'
                      : '거절',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _historySelection = item;
                  _show(SettingsSection.historyCard);
                },
              ),
          ],
        );
      },
    );
  }

  Widget _historyCard() {
    final item = _historySelection;
    if (item == null) return _notice('도서를 표시할 수 없어요.');
    return ListView(
      children: [
        _notice('이 세션의 추천 · 개인 책장과 별개'),
        ListTile(
          title: Text(item.book.title),
          subtitle: Text(item.book.author),
        ),
        _notice(item.book.summary),
        _notice('카탈로그 버전: ${item.catalogVersion}'),
      ],
    );
  }

  Widget _audio() => ListView(
    children: [
      for (final (channel, label) in [
        (AudioChannel.music, '음악 음량'),
        (AudioChannel.nature, '자연음 음량'),
        (AudioChannel.effects, '효과음 음량'),
      ])
        ListTile(
          title: Text(label),
          subtitle: Slider(
            value: widget.audio.stateOf(channel).volume,
            label: '${(widget.audio.stateOf(channel).volume * 100).round()}%',
            onChanged: (value) =>
                _act(() => widget.audio.setVolume(channel, value)),
          ),
        ),
      SwitchListTile(
        title: const Text('몽글 발화음'),
        value: widget.audio.voiceSfxEnabled,
        onChanged: (value) =>
            _act(() => widget.audio.setVoiceSfxEnabled(value)),
      ),
      SwitchListTile(
        title: const Text('전체 음소거'),
        value: widget.audio.stateOf(AudioChannel.music).muted,
        onChanged: (value) => _act(() => widget.audio.setMuted(value)),
      ),
      _notice('소리는 직접 재생을 선택한 뒤에만 시작됩니다. 설정은 현재 앱 세션에만 유지됩니다.'),
    ],
  );

  Widget _privacy() => ListView(
    children: [
      _notice(_signedIn ? '기록 삭제 및 로그아웃을 관리합니다.' : '게스트 기록은 앱 세션 종료 시 삭제됩니다.'),
      if (_signedIn) ...[
        ListTile(
          title: const Text('모든 대화 기록 삭제'),
          onTap: () {
            _deleteAll = true;
            _show(SettingsSection.deleteConfirm);
          },
        ),
        _row('로그아웃', SettingsSection.logoutConfirm),
        _row('계정 삭제', SettingsSection.accountDeleteConfirm),
      ],
    ],
  );

  Widget _deleteConfirm() => ListView(
    children: [
      _notice(_deleteAll ? '저장된 대화를 모두 삭제할까요?' : '이 대화를 삭제할까요?'),
      FilledButton(
        onPressed: _busy
            ? null
            : () => _act(() async {
                final result = _deleteAll
                    ? await widget.conversations.deleteAll()
                    : await widget.conversations.delete(_selected!.id);
                if (!mounted) return;
                if (result.failureOrNull case final failure?) {
                  setState(() => _error = messageFor(failure.messageKey));
                } else {
                  _selected = null;
                  _show(SettingsSection.conversations);
                }
              }),
        child: const Text('삭제하기'),
      ),
    ],
  );

  Widget _logoutConfirm() => ListView(
    children: [
      _notice('로그아웃하면 이 세션의 기록과 설정이 정리됩니다.'),
      FilledButton(
        onPressed: _busy || widget.auth == null
            ? null
            : () => _act(() async {
                await widget.auth!.signOut();
                await widget.audio.stopRest();
              }),
        child: const Text('로그아웃'),
      ),
    ],
  );

  Widget _appInfo() => ListView(
    children: [
      _notice('포근문고 · 개발 빌드'),
      _notice('도서·이미지·음원의 출처와 배포 권리는 출시 전 확인이 필요합니다.'),
      ListTile(
        title: const Text('오픈소스 라이선스'),
        onTap: () => showLicensePage(context: context),
      ),
    ],
  );

  Widget _legal() => ListView(
    children: [
      _notice('약관 및 개인정보처리방침은 아직 확정되지 않았습니다. 정식 서비스 문서가 준비되면 이곳에 표시됩니다.'),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final title = switch (_section) {
      SettingsSection.main => '설정',
      SettingsSection.consent => '대화 저장 동의',
      SettingsSection.conversations => '대화 기록',
      SettingsSection.recommendations => '추천 이력',
      SettingsSection.privacy => '개인정보 및 계정',
      SettingsSection.conversationDetail => '저장 대화',
      SettingsSection.historyCard => '추천 도서 카드',
      SettingsSection.audio => '오디오 설정',
      SettingsSection.deleteConfirm => '기록 삭제 확인',
      SettingsSection.logoutConfirm => '로그아웃 확인',
      SettingsSection.accountDeleteConfirm => '계정 삭제',
      SettingsSection.appInfo => '앱 정보 및 출처',
      SettingsSection.legal => '약관 및 개인정보처리방침',
    };
    final content = switch (_section) {
      SettingsSection.main => _main(),
      SettingsSection.consent => _consent(),
      SettingsSection.conversations => _conversations(),
      SettingsSection.recommendations => _recommendations(),
      SettingsSection.privacy => _privacy(),
      SettingsSection.conversationDetail => _detail(),
      SettingsSection.historyCard => _historyCard(),
      SettingsSection.audio => _audio(),
      SettingsSection.deleteConfirm => _deleteConfirm(),
      SettingsSection.logoutConfirm => _logoutConfirm(),
      SettingsSection.accountDeleteConfirm => _notice(
        '계정 삭제는 서버 삭제와 보안 검증이 완료된 뒤 사용할 수 있습니다.',
      ),
      SettingsSection.appInfo => _appInfo(),
      SettingsSection.legal => _legal(),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(
          onPressed: () {
            if (_section == SettingsSection.main) {
              Navigator.of(context).pop();
            } else if (_section == SettingsSection.deleteConfirm) {
              _show(
                _deleteAll
                    ? SettingsSection.conversations
                    : SettingsSection.conversationDetail,
              );
            } else if (_section == SettingsSection.historyCard) {
              _show(SettingsSection.recommendations);
            } else {
              _show(SettingsSection.main);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_error != null)
              MaterialBanner(
                content: Text(_error!),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => _error = null),
                    child: const Text('닫기'),
                  ),
                ],
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                ),
                child: content,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
