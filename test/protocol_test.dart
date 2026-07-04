import 'package:flutter_test/flutter_test.dart';

import 'package:network_chess/network/protocol.dart';

void main() {
  group('NetMessage', () {
    test('move message round-trips', () {
      final msg = NetMessage.move(from: 52, to: 36, promo: null);
      final decoded = NetMessage.decode(msg.encode());
      expect(decoded, isNotNull);
      expect(decoded!.type, NetMessage.typeMove);
      expect(decoded.data['from'], 52);
      expect(decoded.data['to'], 36);
      expect(decoded.data['promo'], isNull);
    });

    test('promotion move keeps promo piece', () {
      final msg = NetMessage.move(from: 12, to: 4, promo: 'q');
      final decoded = NetMessage.decode(msg.encode());
      expect(decoded!.data['promo'], 'q');
    });

    test('start message carries host color and version', () {
      final msg = NetMessage.start(hostColor: 1);
      final decoded = NetMessage.decode(msg.encode());
      expect(decoded!.type, NetMessage.typeStart);
      expect(decoded.data['hostColor'], 1);
      expect(decoded.data['version'], NetMessage.protocolVersion);
    });

    test('decode rejects garbage', () {
      expect(NetMessage.decode('not json'), isNull);
      expect(NetMessage.decode('42'), isNull);
      expect(NetMessage.decode('{"no_type": true}'), isNull);
    });

    test('resign and bye have no data', () {
      expect(
        NetMessage.decode(const NetMessage.resign().encode())!.type,
        NetMessage.typeResign,
      );
      expect(
        NetMessage.decode(const NetMessage.bye().encode())!.type,
        NetMessage.typeBye,
      );
    });
  });
}
