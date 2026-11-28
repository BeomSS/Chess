import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/app_settings.dart';
import '../data/models/match_rules.dart';
import '../data/models/saved_match.dart';
import '../engine/engine.dart';
import '../features/game/controller/game_state.dart';

/// Type-safe Korean / English localization strings driven automatically by the
/// device locale (`ko` -> Korean, all other locales -> English).
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  bool get isKo => locale.languageCode == 'ko';

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ko'),
  ];

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static Locale resolveLocale(
    Locale? deviceLocale,
    Iterable<Locale> supported,
  ) {
    if (deviceLocale?.languageCode == 'ko') {
      return const Locale('ko');
    }
    return const Locale('en');
  }

  static AppStrings of(BuildContext context) {
    final found = Localizations.of<AppStrings>(context, AppStrings);
    if (found != null) return found;
    return AppStrings(Localizations.maybeLocaleOf(context) ?? const Locale('en'));
  }

  // ── App / Common ──────────────────────────────────────────────────────────
  String get appTitle => isKo ? '체스' : 'Chess';
  String get settingsTooltip => isKo ? '환경 설정' : 'Settings';
  String get cancel => isKo ? '취소' : 'Cancel';
  String get confirm => isKo ? '확인' : 'Done';
  String get decline => isKo ? '거절' : 'Decline';
  String get accept => isKo ? '수락' : 'Accept';
  String get leave => isKo ? '나가기' : 'Leave';
  String get home => isKo ? '홈으로' : 'Home';
  String get refresh => isKo ? '새로고침' : 'Refresh';
  String get join => isKo ? '참가' : 'Join';

  // ── Enum Labels ───────────────────────────────────────────────────────────
  String gameModeLabel(GameMode mode) => switch (mode) {
        GameMode.vsAi => isKo ? 'AI 대전' : 'vs AI',
        GameMode.localTwoPlayer => isKo ? '로컬 2인' : 'Local 2P',
        GameMode.nearbyP2p => isKo ? '근거리 2인' : 'Nearby 2P',
      };

  String themePreferenceLabel(AppThemePreference pref) => switch (pref) {
        AppThemePreference.system => isKo ? '시스템' : 'System',
        AppThemePreference.light => isKo ? '라이트' : 'Light',
        AppThemePreference.dark => isKo ? '다크' : 'Dark',
      };

  String pieceName(PieceType type) => switch (type) {
        PieceType.queen => isKo ? '퀸' : 'Queen',
        PieceType.rook => isKo ? '룩' : 'Rook',
        PieceType.bishop => isKo ? '비숍' : 'Bishop',
        PieceType.knight => isKo ? '나이트' : 'Knight',
        PieceType.pawn => isKo ? '폰' : 'Pawn',
        PieceType.king => isKo ? '킹' : 'King',
      };

  String difficultyLabel(AiDifficulty d) => switch (d) {
        AiDifficulty.beginner => isKo ? '초급' : 'Beginner',
        AiDifficulty.intermediate => isKo ? '중급' : 'Intermediate',
        AiDifficulty.advanced => isKo ? '고급' : 'Advanced',
        AiDifficulty.expert => isKo ? '전문가' : 'Expert',
      };

  String difficultyDescription(AiDifficulty d) => switch (d) {
        AiDifficulty.beginner =>
          isKo ? '체스 입문자를 위한 편안한 난이도' : 'Relaxed play ideal for newcomers',
        AiDifficulty.intermediate => isKo
            ? '기본 전술과 기물 교환을 읽는 균형 난이도'
            : 'Balanced tactics and piece trades',
        AiDifficulty.advanced => isKo
            ? '오프닝 정석과 포크·핀 전술을 구사하는 난이도'
            : 'Opening book theory and sharp tactical forks',
        AiDifficulty.expert => isKo
            ? '깊은 수읽기와 정교한 엔드게임을 구사하는 최고 난이도'
            : 'Deep iterative search with endgame precision',
      };

  String undoLimitLabel(UndoLimit limit) => switch (limit) {
        UndoLimit.unlimited => isKo ? '무제한' : 'Unlimited',
        UndoLimit.three => isKo ? '3회' : '3x',
        UndoLimit.one => isKo ? '1회' : '1x',
        UndoLimit.none => isKo ? '금지' : 'Off',
      };

  String colorPreferenceLabel(ColorPreference pref) => switch (pref) {
        ColorPreference.white => isKo ? '백 (선공)' : 'White',
        ColorPreference.black => isKo ? '흑 (후공)' : 'Black',
        ColorPreference.random => isKo ? '무작위' : 'Random',
      };

  String colorShortLabel(ChessColor color) => color.isWhite
      ? (isKo ? '백' : 'White')
      : (isKo ? '흑' : 'Black');

  String colorFullLabel(ChessColor color) => color.isWhite
      ? (isKo ? '백(White)' : 'White')
      : (isKo ? '흑(Black)' : 'Black');

  String formatClock(int totalSeconds) {
    final clamped = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = clamped ~/ 60;
    final secs = clamped % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  String minutesShort(int minutes) => isKo ? '$minutes분' : '${minutes}m';
  String secondsShort(int seconds) => isKo ? '+$seconds초' : '+${seconds}s';

  // ── Home Screen ───────────────────────────────────────────────────────────
  String get heroTitle => isKo ? '클래식 체스' : 'Classic Chess';
  String get heroSubtitle => isKo
      ? '오프라인 AI 엔진 · 로컬 & 근거리 Wi-Fi 대전'
      : '100% Offline AI · Local & Nearby Wi-Fi';

  String get ruleSettingsTitle => isKo ? '대국 설정' : 'Match Rules';
  String get changeLabel => isKo ? '변경' : 'Edit';
  String timeLimitPill(MatchRules rules) => rules.useTimeLimit
      ? (isKo
          ? '체스 시계 ${rules.timeControlCode}'
          : 'Clock ${rules.timeControlCode}')
      : (isKo ? '제한시간 없음' : 'No Clock');
  String undoPill(UndoLimit limit) =>
      isKo ? '무르기 ${undoLimitLabel(limit)}' : 'Undo ${undoLimitLabel(limit)}';
  String get standardFidePill => isKo ? 'FIDE 정식 룰' : 'FIDE Rules';

  String get resumeCardTitle => isKo ? '진행 중인 대국' : 'Ongoing Match';
  String resumeCardSubtitle(SavedMatch saved) {
    final diff = difficultyLabel(saved.difficulty);
    final side = colorShortLabel(saved.humanColor);
    final fullMoves = (saved.moveCount + 1) ~/ 2;
    return isKo
        ? '$diff · 내 진영($side) · $fullMoves수 진행'
        : '$diff · $side · Move $fullMoves';
  }

  String get discardSavedTooltip => isKo ? '기록 삭제' : 'Discard match';
  String get resumeButton => isKo ? '이어하기' : 'Resume';

  String get selectDifficultyTitle => isKo ? 'AI 난이도 선택' : 'AI Difficulty';
  String statsBadge(int wins, int losses, int draws, int winRatePercent) => isKo
      ? '$wins승 $draws무 $losses패 ($winRatePercent%)'
      : '${wins}W ${draws}D ${losses}L ($winRatePercent%)';

  String get selectSideTitle => isKo ? '내 진영 선택' : 'Play As';
  String get sideWhiteTitle => isKo ? '백' : 'White';
  String get sideWhiteSubtitle => isKo ? '선공' : 'Moves 1st';
  String get sideBlackTitle => isKo ? '흑' : 'Black';
  String get sideBlackSubtitle => isKo ? '후공' : 'Moves 2nd';
  String get sideRandomTitle => isKo ? '무작위' : 'Random';
  String get sideRandomSubtitle => isKo ? '백/흑 랜덤' : 'White / Black';

  String startAiMatchButton(AiDifficulty difficulty) => isKo
      ? '${difficultyLabel(difficulty)} AI와 대국 시작'
      : 'Play vs ${difficultyLabel(difficulty)} AI';

  // Local 2P Panel
  String get local2pTitle => isKo ? '한 기기에서 둘이서 대국' : 'Pass & Play on One Device';
  String local2pDescription(MatchRules rules) {
    final timer = rules.useTimeLimit
        ? (isKo
            ? '체스 시계(${rules.timeControlCode})'
            : '${rules.timeControlCode} chess clock')
        : (isKo ? '제한시간 없음' : 'no clock');
    final undo = undoLimitLabel(rules.undoLimit);
    return isKo
        ? '백(선공)과 흑(후공)이 한 화면에서 번갈아 수를 둡니다. 캐슬링, 앙파상, 승진 등 정식 체스 규칙과 $timer, 무르기($undo) 설정이 적용됩니다.'
        : 'White and Black alternate turns on one screen with full FIDE rules (castling, en passant, promotion), $timer, and Undo ($undo).';
  }

  String get fullFideChip => isKo ? '캐슬링·앙파상·승진' : 'Full FIDE Rules';
  String get replaySupportedChip => isKo ? '대국 후 복기 지원' : 'Post-game replay';
  String get startLocal2pButton => isKo ? '로컬 2인 대국 시작' : 'Start Local 2P Match';

  // Nearby P2P Panel
  String get nearbyP2pTitle =>
      isKo ? '근거리 Wi-Fi / 핫스팟 2인 대전' : 'Nearby Wi-Fi / Hotspot 2P';
  String nearbyP2pDescription(MatchRules rules) {
    final timer = timeLimitPill(rules);
    return isKo
        ? '외부 서버 없이 같은 Wi-Fi 또는 핫스팟에 연결된 두 기기(iOS ↔ Android)가 직접 연결되어 대국합니다. 방장이 설정한 $timer 및 무르기 룰이 자동으로 동기화됩니다.'
        : 'Connect two devices directly over the same Wi-Fi or Personal Hotspot (iOS ↔ Android) with no external server. Host rules ($timer & undo) sync automatically.';
  }

  String get crossPlatformChip =>
      isKo ? 'iOS ↔ Android 호환' : 'iOS ↔ Android';
  String get serverlessP2pChip =>
      isKo ? '서버 없음 · 로컬 P2P' : 'Serverless P2P';
  String get createRoomButton => isKo ? '방 만들기 (호스트)' : 'Create Room (Host)';
  String get joinRoomButton =>
      isKo ? '주변 방 참가하기 (게스트)' : 'Join Nearby Room (Guest)';

  // ── Rule Settings Sheet ───────────────────────────────────────────────────
  String get ruleSheetTitle => isKo ? '대국 규칙 설정' : 'Match Rules';
  String get ruleSheetSubtitle =>
      isKo ? '새 대국을 시작할 때 적용되는 시계 및 무르기 설정입니다.' : 'Clock and undo rules applied to new matches.';
  String get chessClockSwitchTitle =>
      isKo ? '체스 시계 사용' : 'Use Chess Clock';
  String get chessClockSwitchSubtitle => isKo
      ? '각 플레이어에게 제한시간을 부여하며 0:00이 되면 시간패합니다'
      : 'Each player gets a countdown clock; flagging results in a loss';
  String get clockPresetsLabel => isKo ? '빠른 프리셋' : 'Quick Presets';
  String get initialMinutesLabel => isKo ? '기본 시간' : 'Base Time';
  String get incrementSecondsLabel => isKo ? '수당 추가 시간 (피셔)' : 'Increment per Move';
  String get undoLimitSectionTitle => isKo ? '무르기 횟수 제한' : 'Undo Limit';

  // ── Settings Sheet ────────────────────────────────────────────────────────
  String get settingsSheetTitle => isKo ? '환경 설정' : 'Settings';
  String get themeSectionTitle => isKo ? '테마 (슬레이트 & 크림)' : 'Theme (Slate & Cream)';
  String get showLegalMovesTitle =>
      isKo ? '이동 가능 칸 표시' : 'Show Legal Moves';
  String get showLegalMovesSubtitle => isKo
      ? '기물 선택 시 이동·잡기 가능한 칸에 가이드 표시'
      : 'Display dots and rings on legal destination squares';
  String get showCoordinatesTitle =>
      isKo ? '체스판 좌표 표시' : 'Show Board Coordinates';
  String get showCoordinatesSubtitle => isKo
      ? '가장자리에 a~h, 1~8 좌표 표시'
      : 'Display a–h files and 1–8 ranks along board edges';
  String get autoFlipLocal2pTitle =>
      isKo ? '로컬 2인 자동 보드 회전' : 'Auto-Flip Board (Local 2P)';
  String get autoFlipLocal2pSubtitle => isKo
      ? '로컬 2인 대전 시 차례에 맞춰 보드를 자동 회전'
      : 'Automatically rotate board toward the active player';
  String get soundEffectsTitle => isKo ? '효과음' : 'Sound Effects';
  String get soundEffectsSubtitle => isKo
      ? '기물 이동·잡기·체크·승진 및 승패 효과음 재생'
      : 'Play piece move, capture, check, and result audio';
  String get hapticFeedbackTitle => isKo ? '진동 피드백' : 'Haptic Feedback';
  String get hapticFeedbackSubtitle =>
      isKo ? '기물 이동 및 체크 알림 시 진동' : 'Vibrate on piece moves and check alerts';
  String get resetStatsButton => isKo ? '전적 초기화' : 'Reset Stats';
  String get resetStatsDialogTitle => isKo ? '전적 초기화' : 'Reset Statistics';
  String get resetStatsDialogContent => isKo
      ? '모든 난이도의 승/무/패 기록을 초기화할까요?'
      : 'Reset win/draw/loss records across all AI difficulties?';
  String get resetAction => isKo ? '초기화' : 'Reset';
  String get resetStatsDone =>
      isKo ? '전적이 초기화되었습니다.' : 'Statistics have been reset.';

  // ── Promotion Dialog ──────────────────────────────────────────────────────
  String get promotionDialogTitle => isKo ? '폰 승진 기물 선택' : 'Promote Pawn To';

  // ── Game Screen & HUD ─────────────────────────────────────────────────────
  String gameAppBarTitle(GameState state) => switch (state.mode) {
        GameMode.vsAi => isKo
            ? 'AI 대전 · ${difficultyLabel(state.difficulty)}'
            : 'vs AI · ${difficultyLabel(state.difficulty)}',
        GameMode.localTwoPlayer => isKo ? '로컬 2인 대전' : 'Local 2P Match',
        GameMode.nearbyP2p => isKo ? '근거리 2인 대전' : 'Nearby 2P Match',
      };

  String get flipBoardTooltip => isKo ? '보드 뒤집기' : 'Flip board';
  String moveCountLabel(int halfMoves) =>
      isKo ? '$halfMoves수' : 'Ply $halfMoves';
  String get replayLabel => isKo ? '기보 복기' : 'Replay';
  String replayProgressLabel(int step, int total) =>
      isKo ? '기보 복기 · $step / $total수' : 'Replay · $step / $total';
  String get exitReplay => isKo ? '복기 종료' : 'Exit Replay';
  String get replayFirstTooltip => isKo ? '처음으로' : 'Start';
  String get replayPrevTooltip => isKo ? '이전 수' : 'Previous';
  String get replayNextTooltip => isKo ? '다음 수' : 'Next';
  String get replayLastTooltip => isKo ? '마지막 수' : 'End';

  String playerTitle(GameState state, ChessColor side) {
    final isHumanSide = state.isLocalTwoPlayer || state.humanColor == side;
    final tag = colorShortLabel(side);
    if (state.isLocalTwoPlayer) {
      return side.isWhite
          ? (isKo ? '백 (선공)' : 'White (1st)')
          : (isKo ? '흑 (후공)' : 'Black (2nd)');
    }
    if (state.isNearbyP2p) {
      return isHumanSide
          ? (isKo ? '${state.localPlayerName} (나 · $tag)' : '${state.localPlayerName} (You)')
          : (isKo ? '${state.opponentName} ($tag)' : state.opponentName);
    }
    return isHumanSide
        ? (isKo ? '나 ($tag)' : 'You ($tag)')
        : 'AI · ${difficultyLabel(state.difficulty)}';
  }

  String playerSubtitle(GameState state, ChessColor side, {required bool isActive}) {
    final isHumanSide = state.isLocalTwoPlayer || state.humanColor == side;
    if (state.isLocalTwoPlayer) {
      return isActive
          ? (isKo ? '차례입니다' : 'Your turn')
          : (isKo ? '대기 중' : 'Waiting');
    }
    if (state.isNearbyP2p) {
      if (!isActive) return isKo ? '대기 중' : 'Waiting';
      return isHumanSide
          ? (isKo ? '내 차례' : 'Your turn')
          : (isKo ? '상대방 고민 중...' : 'Opponent thinking...');
    }
    if (isHumanSide) {
      return isActive
          ? (isKo ? '내 차례' : 'Your turn')
          : (isKo ? '대기 중' : 'Waiting');
    }
    return state.isAiThinking
        ? (isKo ? '수읽기 중...' : 'Thinking...')
        : (isKo ? '대기 중' : 'Ready');
  }

  String undoActionLabel(GameState state) {
    final undoMax = state.rules.undoLimit.maxCount;
    final remaining = state.remainingUndos;
    if (undoMax == 0) return isKo ? '무르기 금지' : 'No Undo';
    if (remaining != null) {
      return isKo ? '무르기 ($remaining)' : 'Undo ($remaining)';
    }
    return isKo ? '무르기' : 'Undo';
  }

  String get hintButton => isKo ? '힌트' : 'Hint';
  String get drawOfferButton => isKo ? '무승부' : 'Draw';
  String get resignButton => isKo ? '기권' : 'Resign';
  String get newGameButton => isKo ? '새 대국' : 'Restart';
  String get aiLongThinkBanner =>
      isKo ? 'AI가 오래 고민 중입니다.' : 'AI is taking a while...';
  String get forceMoveNowButton => isKo ? '바로 두기' : 'Move Now';

  String get restartDialogTitle => isKo ? '새 대국 시작' : 'Start New Match';
  String get restartDialogContent => isKo
      ? '현재 진행 중인 대국을 초기화하고 다시 시작할까요?'
      : 'Reset the current board and start a new match?';
  String get restartAction => isKo ? '다시 시작' : 'Restart';

  String get resignDialogTitle => isKo ? '대국 기권' : 'Resign Match';
  String get resignDialogContent => isKo
      ? '정말로 현재 대국을 기권할까요?'
      : 'Are you sure you want to resign this game?';

  String p2pUndoRequestBanner(String opponentName) => isKo
      ? '$opponentName님이 무르기를 요청했습니다.'
      : '$opponentName requested an undo.';
  String p2pDrawOfferBanner(String opponentName) => isKo
      ? '$opponentName님이 무승부를 제안했습니다.'
      : '$opponentName offered a draw.';
  String p2pRematchRequestBanner(String opponentName) => isKo
      ? '$opponentName님이 다시 대국을 요청했습니다.'
      : '$opponentName requested a rematch.';
  String get disconnectedBannerText =>
      isKo ? '상대방과 연결이 끊어졌습니다.' : 'Disconnected from opponent.';

  // ── Result Banner ─────────────────────────────────────────────────────────
  String endReasonLabel(GameEndReason reason) => switch (reason) {
        GameEndReason.checkmate => isKo ? '체크메이트' : 'Checkmate',
        GameEndReason.stalemate => isKo ? '스테일메이트' : 'Stalemate',
        GameEndReason.insufficientMaterial =>
          isKo ? '기물 부족 무승부' : 'Insufficient material',
        GameEndReason.threefoldRepetition =>
          isKo ? '3회 동형 반복' : 'Threefold repetition',
        GameEndReason.fiftyMoveRule => isKo ? '50수 규칙' : '50-move rule',
        GameEndReason.timeout => isKo ? '시간 초과' : 'Time out',
        GameEndReason.resignation => isKo ? '기권' : 'Resignation',
        GameEndReason.agreement => isKo ? '합의 무승부' : 'Draw by agreement',
        GameEndReason.none => '',
      };

  String resultHeadline(GameState state) {
    final status = state.result.status;
    if (status == GameStatus.draw) {
      return isKo ? '무승부!' : 'Draw!';
    }
    final winner = status.winner!;
    if (state.isLocalTwoPlayer) {
      final side = colorShortLabel(winner);
      return isKo ? '$side 승리!' : '$side Wins!';
    }
    final iWon = winner == state.humanColor;
    if (iWon) {
      return isKo ? '승리했습니다!' : 'You Win!';
    }
    if (state.isNearbyP2p) {
      return isKo ? '${state.opponentName} 승리' : '${state.opponentName} Wins';
    }
    return isKo ? 'AI 승리' : 'AI Wins';
  }

  String resultDetail(GameState state) {
    final reason = endReasonLabel(state.result.reason);
    final moves = state.board.moveCount;
    if (state.result.status == GameStatus.draw) {
      return isKo ? '$reason · $moves수 진행' : '$reason · $moves plies';
    }
    final winner = colorShortLabel(state.result.status.winner!);
    return isKo ? '$reason · $winner 승 ($moves수)' : '$reason · $winner ($moves plies)';
  }

  String get replayButton => isKo ? '복기' : 'Replay';
  String get waitingRematchLabel =>
      isKo ? '상대 응답 대기 중...' : 'Waiting for opponent...';
  String get rematchButton => isKo ? '다시 대국' : 'Rematch';

  // ── Game Notices ──────────────────────────────────────────────────────────
  String formatGameNotice(GameNotice notice) => switch (notice) {
        RandomColorAssignedNotice(:final isWhite) => isWhite
            ? (isKo ? '무작위 배정: 백(선공)으로 시작합니다' : 'Random draw: You play White (1st)')
            : (isKo ? '무작위 배정: 흑(후공)으로 시작합니다' : 'Random draw: You play Black (2nd)'),
        P2pConnectedNotice(:final isWhite) => isWhite
            ? (isKo ? '연결 완료! 백(선공)으로 시작합니다' : 'Connected! You play White (1st)')
            : (isKo ? '연결 완료! 흑(후공)으로 시작합니다' : 'Connected! You play Black (2nd)'),
        P2pRematchStartedNotice(:final isWhite) => isWhite
            ? (isKo ? '새 대국! 백(선공)으로 시작합니다' : 'New match! You play White (1st)')
            : (isKo ? '새 대국! 흑(후공)으로 시작합니다' : 'New match! You play Black (2nd)'),
        HintSuggestedNotice(:final notation) =>
          isKo ? '추천 수: $notation' : 'Hint: $notation',
        SimpleGameNotice(:final type) => switch (type) {
            SimpleNoticeType.check => isKo ? '체크!' : 'Check!',
            SimpleNoticeType.undoRequested =>
              isKo ? '상대방에게 무르기를 요청했습니다' : 'Undo request sent',
            SimpleNoticeType.undoDeclinedBySelf =>
              isKo ? '무르기 요청을 거절했습니다' : 'Undo request declined',
            SimpleNoticeType.undoDeclinedByPeer =>
              isKo ? '상대방이 무르기를 거절했습니다' : 'Opponent declined undo',
            SimpleNoticeType.undoApplied =>
              isKo ? '무르기가 적용되었습니다' : 'Move undone',
            SimpleNoticeType.drawOffered =>
              isKo ? '상대방에게 무승부를 제안했습니다' : 'Draw offer sent',
            SimpleNoticeType.drawDeclinedBySelf =>
              isKo ? '무승부 제안을 거절했습니다' : 'Draw offer declined',
            SimpleNoticeType.drawDeclinedByPeer =>
              isKo ? '상대방이 무승부 제안을 거절했습니다' : 'Opponent declined draw',
            SimpleNoticeType.rematchRequested =>
              isKo ? '상대방에게 다시 대국을 요청했습니다' : 'Rematch request sent',
            SimpleNoticeType.rematchDeclinedBySelf =>
              isKo ? '다시 대국 요청을 거절했습니다' : 'Rematch request declined',
            SimpleNoticeType.rematchDeclinedByPeer =>
              isKo ? '상대방이 다시 대국을 거절했습니다' : 'Opponent declined rematch',
            SimpleNoticeType.peerLeft =>
              isKo ? '상대방이 대국에서 나갔습니다' : 'Opponent left the match',
            SimpleNoticeType.peerDisconnected =>
              isKo ? '상대방과 연결이 끊어졌습니다' : 'Connection lost',
          },
      };

  // ── Nearby Lobby Screen ───────────────────────────────────────────────────
  String get defaultHostName => isKo ? '방장' : 'Host';
  String get defaultGuestName => isKo ? '참가자' : 'Guest';
  String roomBroadcastName(String hostName) =>
      isKo ? '$hostName의 체스방' : "$hostName's Chess";

  String get nearbyHostAppBar => isKo ? '근거리 방 만들기' : 'Create Nearby Room';
  String get nearbyGuestAppBar => isKo ? '주변 방 참가하기' : 'Join Nearby Room';
  String get nicknameLabel => isKo ? '내 닉네임' : 'Your Nickname';

  String get openingRoomStatus => isKo ? '로컬 방을 여는 중...' : 'Opening local room...';
  String get waitingGuestStatus =>
      isKo ? '상대방 참가를 기다리는 중...' : 'Waiting for opponent to join...';
  String hostOpenFailedError(Object error) => isKo
      ? '방을 열지 못했습니다. Wi-Fi 또는 핫스팟 연결을 확인해 주세요. ($error)'
      : 'Could not open room. Check your Wi-Fi or hotspot connection. ($error)';
  String get autoScanFailedError => isKo
      ? '자동 탐색을 시작하지 못했습니다. 아래 IP 직접 연결을 이용해 주세요.'
      : 'Could not start auto-discovery. Use Direct IP connection below.';
  String connectingToStatus(String target) =>
      isKo ? '$target에 연결 중...' : 'Connecting to $target...';
  String joinFailedError(List<String> hosts, int port) => isKo
      ? '방에 연결하지 못했습니다. 같은 Wi-Fi/핫스팟인지와 IP·포트를 확인해 주세요.\n(시도: ${hosts.take(3).join(', ')}:$port)'
      : 'Could not connect to room. Check that both devices share the same Wi-Fi/hotspot and verify IP & Port.\n(Tried: ${hosts.take(3).join(', ')}:$port)';

  String portOnlyLabel(int port) => isKo ? '포트 $port' : 'Port $port';
  String hostRulesSummary(MatchRules rules) =>
      '${timeLimitPill(rules)} · ${undoPill(rules.undoLimit)}';
  String get directAddressCaption => isKo
      ? '직접 연결 주소 (자동 탐색이 안 될 때)'
      : 'Direct Address (if auto-discovery fails)';
  String get copyAddressTooltip => isKo ? '주소 복사' : 'Copy address';
  String get addressCopiedSnackbar =>
      isKo ? '연결 주소를 복사했습니다.' : 'Address copied to clipboard.';
  String get closeRoomButton => isKo ? '방 닫기' : 'Close Room';
  String get hostColorSectionTitle => isKo ? '방장 진영 선택' : 'Host Side';
  String get openingRoomButton => isKo ? '방 여는 중...' : 'Opening...';
  String get openRoomAndWaitButton =>
      isKo ? '방 열고 상대 기다리기' : 'Open Room & Wait';

  String get discoveredRoomsTitle => isKo ? '발견된 주변 방' : 'Nearby Rooms';
  String get scanningRoomsHint => isKo
      ? '같은 Wi-Fi 또는 핫스팟에서 열린 체스방을 찾는 중입니다...'
      : 'Searching for Chess rooms on the same Wi-Fi or hotspot...';
  String roomTileSubtitle({
    required int? initialTimeMinutes,
    required int incrementSeconds,
    required String endpoint,
  }) {
    final timer = initialTimeMinutes != null
        ? (isKo
            ? '시계 $initialTimeMinutes+$incrementSeconds'
            : 'Clock $initialTimeMinutes+$incrementSeconds')
        : (isKo ? '제한시간 없음' : 'No Clock');
    return '$timer · $endpoint';
  }

  String get manualConnectTitle =>
      isKo ? 'IP 주소로 직접 연결 (핫스팟/수동 백업)' : 'Direct IP Connection (Manual)';
  String get hostIpFieldLabel =>
      isKo ? '방장 IP (예: 192.168.0.12)' : 'Host IP (e.g. 192.168.0.12)';
  String get portFieldLabel => isKo ? '포트' : 'Port';
  String get connectingButton => isKo ? '연결 중...' : 'Connecting...';
  String get directConnectButton => isKo ? '직접 연결하기' : 'Connect Directly';
  String get invalidIpPortError => isKo
      ? '올바른 IP 주소와 포트 번호(1~65535)를 입력해 주세요.'
      : 'Please enter a valid IP address and port (1–65535).';

  String get networkTipText => isKo
      ? '두 기기(iOS · Android 모두 가능)가 같은 Wi-Fi에 연결되어 있거나, 한쪽 기기의 개인용 핫스팟에 연결되어 있으면 인터넷/서버 없이 대국할 수 있습니다.'
      : 'Two devices (iOS or Android) on the same Wi-Fi or Personal Hotspot can play directly with no internet or server.';
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ko';

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture<AppStrings>(AppStrings(locale));

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppStrings> old) => false;
}
