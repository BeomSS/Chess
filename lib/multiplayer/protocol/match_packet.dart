import 'dart:convert';

import '../../data/models/match_rules.dart';
import '../../engine/engine.dart';

/// Protocol version checked during initial Host <-> Guest handshake.
const int kP2pProtocolVersion = 1;

/// Sealed wire-protocol messages exchanged over serverless P2P transports
/// for 2-player Chess over LAN / Personal Hotspot.
sealed class MatchPacket {
  const MatchPacket();

  String get type;

  Map<String, dynamic> toPayload();

  String toJsonString() => jsonEncode({
        'type': type,
        ...toPayload(),
      });

  static MatchPacket fromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final type = map['type'] as String? ?? '';
    return switch (type) {
      'hello' => HelloPacket.fromJson(map),
      'match_start' => MatchStartPacket.fromJson(map),
      'move' => MovePacket.fromJson(map),
      'move_ack' => MoveAckPacket.fromJson(map),
      'undo_request' => UndoRequestPacket.fromJson(map),
      'undo_response' => UndoResponsePacket.fromJson(map),
      'draw_offer' => const DrawOfferPacket(),
      'draw_response' => DrawResponsePacket.fromJson(map),
      'resign' => ResignPacket.fromJson(map),
      'timeout' => TimeoutPacket.fromJson(map),
      'rematch_request' => const RematchRequestPacket(),
      'rematch_response' => RematchResponsePacket.fromJson(map),
      'leave' => const LeavePacket(),
      'ping' => PingPacket.fromJson(map),
      'pong' => PongPacket.fromJson(map),
      _ => throw FormatException('Unknown MatchPacket type: $type'),
    };
  }
}

final class HelloPacket extends MatchPacket {
  const HelloPacket({
    required this.playerName,
    this.protocolVersion = kP2pProtocolVersion,
  });

  factory HelloPacket.fromJson(Map<String, dynamic> json) => HelloPacket(
        playerName: json['playerName'] as String? ?? 'Player',
        protocolVersion: json['protocolVersion'] as int? ?? 1,
      );

  final String playerName;
  final int protocolVersion;

  @override
  String get type => 'hello';

  @override
  Map<String, dynamic> toPayload() => {
        'playerName': playerName,
        'protocolVersion': protocolVersion,
      };
}

final class MatchStartPacket extends MatchPacket {
  const MatchStartPacket({
    required this.matchId,
    required this.rules,
    required this.hostColor,
    required this.hostName,
    required this.guestName,
  });

  factory MatchStartPacket.fromJson(Map<String, dynamic> json) =>
      MatchStartPacket(
        matchId: json['matchId'] as String? ?? '',
        rules: MatchRules.fromJson(
          (json['rules'] as Map<String, dynamic>?) ?? const {},
        ),
        hostColor:
            ChessColor.fromCode(json['hostColor'] as int? ?? ChessColor.white.code),
        hostName: json['hostName'] as String? ?? 'Host',
        guestName: json['guestName'] as String? ?? 'Guest',
      );

  final String matchId;
  final MatchRules rules;
  final ChessColor hostColor;
  final String hostName;
  final String guestName;

  ChessColor get guestColor => hostColor.opponent;

  @override
  String get type => 'match_start';

  @override
  Map<String, dynamic> toPayload() => {
        'matchId': matchId,
        'rules': rules.toJson(),
        'hostColor': hostColor.code,
        'hostName': hostName,
        'guestName': guestName,
      };
}

/// Chess move packet carrying 1-based half-move sequence number and UCI string
/// (e.g. `'e2e4'`, `'e7e8q'`).
final class MovePacket extends MatchPacket {
  const MovePacket({
    required this.seq,
    required this.uci,
    required this.color,
  });

  factory MovePacket.fromJson(Map<String, dynamic> json) => MovePacket(
        seq: json['seq'] as int,
        uci: json['uci'] as String,
        color: ChessColor.fromCode(json['color'] as int),
      );

  final int seq;
  final String uci;
  final ChessColor color;

  @override
  String get type => 'move';

  @override
  Map<String, dynamic> toPayload() => {
        'seq': seq,
        'uci': uci,
        'color': color.code,
      };
}

final class MoveAckPacket extends MatchPacket {
  const MoveAckPacket({
    required this.seq,
    required this.accepted,
    this.reason,
  });

  factory MoveAckPacket.fromJson(Map<String, dynamic> json) => MoveAckPacket(
        seq: json['seq'] as int,
        accepted: json['accepted'] as bool? ?? false,
        reason: json['reason'] as String?,
      );

  final int seq;
  final bool accepted;
  final String? reason;

  @override
  String get type => 'move_ack';

  @override
  Map<String, dynamic> toPayload() => {
        'seq': seq,
        'accepted': accepted,
        if (reason != null) 'reason': reason,
      };
}

final class UndoRequestPacket extends MatchPacket {
  const UndoRequestPacket({
    required this.requesterColor,
    required this.currentMoveCount,
  });

  factory UndoRequestPacket.fromJson(Map<String, dynamic> json) =>
      UndoRequestPacket(
        requesterColor: ChessColor.fromCode(json['requesterColor'] as int),
        currentMoveCount: json['currentMoveCount'] as int,
      );

  final ChessColor requesterColor;
  final int currentMoveCount;

  @override
  String get type => 'undo_request';

  @override
  Map<String, dynamic> toPayload() => {
        'requesterColor': requesterColor.code,
        'currentMoveCount': currentMoveCount,
      };
}

final class UndoResponsePacket extends MatchPacket {
  const UndoResponsePacket({required this.accepted});

  factory UndoResponsePacket.fromJson(Map<String, dynamic> json) =>
      UndoResponsePacket(accepted: json['accepted'] as bool? ?? false);

  final bool accepted;

  @override
  String get type => 'undo_response';

  @override
  Map<String, dynamic> toPayload() => {'accepted': accepted};
}

final class DrawOfferPacket extends MatchPacket {
  const DrawOfferPacket();

  @override
  String get type => 'draw_offer';

  @override
  Map<String, dynamic> toPayload() => const {};
}

final class DrawResponsePacket extends MatchPacket {
  const DrawResponsePacket({required this.accepted});

  factory DrawResponsePacket.fromJson(Map<String, dynamic> json) =>
      DrawResponsePacket(accepted: json['accepted'] as bool? ?? false);

  final bool accepted;

  @override
  String get type => 'draw_response';

  @override
  Map<String, dynamic> toPayload() => {'accepted': accepted};
}

final class ResignPacket extends MatchPacket {
  const ResignPacket({required this.resigningColor});

  factory ResignPacket.fromJson(Map<String, dynamic> json) => ResignPacket(
        resigningColor: ChessColor.fromCode(json['resigningColor'] as int),
      );

  final ChessColor resigningColor;

  @override
  String get type => 'resign';

  @override
  Map<String, dynamic> toPayload() => {'resigningColor': resigningColor.code};
}

final class TimeoutPacket extends MatchPacket {
  const TimeoutPacket({required this.winner});

  factory TimeoutPacket.fromJson(Map<String, dynamic> json) => TimeoutPacket(
        winner: ChessColor.fromCode(json['winner'] as int),
      );

  final ChessColor winner;

  @override
  String get type => 'timeout';

  @override
  Map<String, dynamic> toPayload() => {'winner': winner.code};
}

final class RematchRequestPacket extends MatchPacket {
  const RematchRequestPacket();

  @override
  String get type => 'rematch_request';

  @override
  Map<String, dynamic> toPayload() => const {};
}

final class RematchResponsePacket extends MatchPacket {
  const RematchResponsePacket({required this.accepted});

  factory RematchResponsePacket.fromJson(Map<String, dynamic> json) =>
      RematchResponsePacket(accepted: json['accepted'] as bool? ?? false);

  final bool accepted;

  @override
  String get type => 'rematch_response';

  @override
  Map<String, dynamic> toPayload() => {'accepted': accepted};
}

final class LeavePacket extends MatchPacket {
  const LeavePacket();

  @override
  String get type => 'leave';

  @override
  Map<String, dynamic> toPayload() => const {};
}

final class PingPacket extends MatchPacket {
  const PingPacket({required this.timestampMs});

  factory PingPacket.fromJson(Map<String, dynamic> json) => PingPacket(
        timestampMs: json['ts'] as int? ?? 0,
      );

  final int timestampMs;

  @override
  String get type => 'ping';

  @override
  Map<String, dynamic> toPayload() => {'ts': timestampMs};
}

final class PongPacket extends MatchPacket {
  const PongPacket({required this.timestampMs});

  factory PongPacket.fromJson(Map<String, dynamic> json) => PongPacket(
        timestampMs: json['ts'] as int? ?? 0,
      );

  final int timestampMs;

  @override
  String get type => 'pong';

  @override
  Map<String, dynamic> toPayload() => {'ts': timestampMs};
}
