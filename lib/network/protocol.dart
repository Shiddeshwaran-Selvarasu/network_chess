import 'dart:convert';

/// Wire protocol shared by the LAN (Wi-Fi) and Nearby (Bluetooth) transports.
///
/// Every message is a single JSON object: `{"type": ..., "data": {...}}`.
/// Over TCP, messages are newline-delimited. Over Nearby Connections, each
/// message is one bytes payload.
class NetMessage {
  static const int protocolVersion = 2;

  /// Sent by the joiner right after connecting, to introduce themselves.
  /// data: {'name': String, 'version': int}
  static const String typeHello = 'hello';

  /// Sent by the host right after a client connects.
  /// data: {'hostColor': int, 'timerMin': int, 'name': String, 'version': int}
  static const String typeStart = 'start';

  /// A chess move. data: {'from': int, 'to': int, 'promo': String?}
  /// Square indices use the squares package convention (0 = a8 .. 63 = h1).
  static const String typeMove = 'move';

  /// The sender resigns. data: {}
  static const String typeResign = 'resign';

  /// The sender's clock ran out (they lose on time). data: {}
  static const String typeFlag = 'flag';

  /// The sender started a rematch (same colors). data: {}
  static const String typeRematch = 'rematch';

  /// The sender asks to take back their last move. data: {}
  static const String typeTakeback = 'takeback';

  /// The sender accepts the pending takeback request. data: {}
  static const String typeTakebackAccept = 'takebackAccept';

  /// The sender declines the pending takeback request. data: {}
  static const String typeTakebackDecline = 'takebackDecline';

  /// The sender is leaving (back button / app closed). data: {}
  static const String typeBye = 'bye';

  /// Heartbeat probe. Sent periodically to prove the link is still alive;
  /// the peer answers with a [typePong]. Never surfaced to the UI. data: {}
  static const String typePing = 'ping';

  /// Heartbeat reply to a [typePing]. Never surfaced to the UI. data: {}
  static const String typePong = 'pong';

  final String type;
  final Map<String, dynamic> data;

  const NetMessage(this.type, [this.data = const {}]);

  NetMessage.hello({required String name})
      : this(typeHello, {'name': name, 'version': protocolVersion});

  NetMessage.start({
    required int hostColor,
    required int timerMin,
    required String name,
  }) : this(typeStart, {
          'hostColor': hostColor,
          'timerMin': timerMin,
          'name': name,
          'version': protocolVersion,
        });

  NetMessage.move({required int from, required int to, String? promo})
      : this(typeMove, {'from': from, 'to': to, 'promo': promo});

  const NetMessage.resign() : this(typeResign);

  const NetMessage.flag() : this(typeFlag);

  const NetMessage.rematch() : this(typeRematch);

  const NetMessage.takeback() : this(typeTakeback);

  const NetMessage.takebackAccept() : this(typeTakebackAccept);

  const NetMessage.takebackDecline() : this(typeTakebackDecline);

  const NetMessage.bye() : this(typeBye);

  const NetMessage.ping() : this(typePing);

  const NetMessage.pong() : this(typePong);

  String encode() => jsonEncode({'type': type, 'data': data});

  /// Returns null if [raw] isn't a valid message.
  static NetMessage? decode(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      final type = json['type'];
      if (type is! String) return null;
      final data = json['data'];
      return NetMessage(
        type,
        data is Map<String, dynamic> ? data : const {},
      );
    } catch (_) {
      return null;
    }
  }
}
