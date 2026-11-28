import 'package:chess/data/models/match_rules.dart';
import 'package:chess/data/models/saved_match.dart';
import 'package:chess/data/repositories/local_storage_repository.dart';
import 'package:chess/engine/engine.dart';
import 'package:chess/features/game/controller/game_controller.dart';
import 'package:chess/multiplayer/multiplayer.dart';
import 'package:chess/shared/providers/app_providers.dart';
import 'package:chess/shared/services/sound_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Chess P2P Wire Protocol & Discovery', () {
    test('Bonjour service type is _chess._tcp', () {
      expect(LanDiscoveryService.serviceType, '_chess._tcp');
    });

    test('all MatchPacket variants round-trip through JSON cleanly', () {
      final packets = <MatchPacket>[
        const HelloPacket(playerName: 'Alice'),
        const MatchStartPacket(
          matchId: 'm1',
          rules: MatchRules(
            useTimeLimit: true,
            initialTimeMinutes: 5,
            incrementSeconds: 3,
            undoLimit: UndoLimit.three,
          ),
          hostColor: ChessColor.white,
          hostName: 'Alice',
          guestName: 'Bob',
        ),
        const MovePacket(seq: 1, uci: 'e2e4', color: ChessColor.white),
        const MoveAckPacket(seq: 1, accepted: true),
        const UndoRequestPacket(
          requesterColor: ChessColor.black,
          currentMoveCount: 2,
        ),
        const UndoResponsePacket(accepted: true),
        const DrawOfferPacket(),
        const DrawResponsePacket(accepted: true),
        const ResignPacket(resigningColor: ChessColor.white),
        const TimeoutPacket(winner: ChessColor.black),
        const RematchRequestPacket(),
        const RematchResponsePacket(accepted: true),
        const LeavePacket(),
        const PingPacket(timestampMs: 123456),
        const PongPacket(timestampMs: 123456),
      ];

      for (final p in packets) {
        final decoded = MatchPacket.fromJsonString(p.toJsonString());
        expect(decoded.type, p.type);
      }
    });

    test('Host and Guest GameControllers stay synchronized over LoopbackMatchTransport', () async {
      final (hostTransport, guestTransport) =
          LoopbackMatchTransport.createPair();

      ProviderContainer makeContainer() => ProviderContainer(
            overrides: [
              storageRepositoryProvider
                  .overrideWithValue(InMemoryStorageRepository()),
              soundServiceProvider.overrideWithValue(const SilentSoundService()),
            ],
          );

      final hostContainer = makeContainer();
      final guestContainer = makeContainer();
      addTearDown(() async {
        hostContainer.dispose();
        guestContainer.dispose();
        await hostTransport.close();
        await guestTransport.close();
      });

      const rules = MatchRules(useTimeLimit: false, undoLimit: UndoLimit.unlimited);
      hostContainer.read(gameControllerProvider.notifier).startNearbyP2pGame(
            transport: hostTransport,
            isHost: true,
            localColor: ChessColor.white,
            hostColorPreference: ColorPreference.white,
            rules: rules,
            localName: 'Host',
            opponentName: 'Guest',
          );
      guestContainer.read(gameControllerProvider.notifier).startNearbyP2pGame(
            transport: guestTransport,
            isHost: false,
            localColor: ChessColor.black,
            hostColorPreference: ColorPreference.white,
            rules: rules,
            localName: 'Guest',
            opponentName: 'Host',
          );

      // Host plays 1. e4
      final hostCtrl = hostContainer.read(gameControllerProvider.notifier);
      hostCtrl.onSquareTapped(Square.fromNotation('e2')!);
      hostCtrl.onSquareTapped(Square.fromNotation('e4')!);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(guestContainer.read(gameControllerProvider).board.moveCount, 1);
      expect(
        guestContainer.read(gameControllerProvider).board.lastMove?.uci,
        'e2e4',
      );

      // Guest plays 1... e5
      final guestCtrl = guestContainer.read(gameControllerProvider.notifier);
      guestCtrl.onSquareTapped(Square.fromNotation('e7')!);
      guestCtrl.onSquareTapped(Square.fromNotation('e5')!);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(hostContainer.read(gameControllerProvider).board.moveCount, 2);
      expect(
        hostContainer.read(gameControllerProvider).board.lastMove?.uci,
        'e7e5',
      );

      // Host offers draw, Guest accepts -> both reach agreed draw
      hostCtrl.offerP2pDraw();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        guestContainer.read(gameControllerProvider).hasIncomingDrawOffer,
        isTrue,
      );

      guestCtrl.respondToDrawOffer(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(
        hostContainer.read(gameControllerProvider).result.status,
        GameStatus.draw,
      );
      expect(
        guestContainer.read(gameControllerProvider).result.reason,
        GameEndReason.agreement,
      );
    });
  });
}
