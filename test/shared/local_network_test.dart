import 'package:flutter_test/flutter_test.dart';
import 'package:perch/shared/network/local_network.dart';

void main() {
  test('isValidIPv4', () {
    expect(LocalNetwork.isValidIPv4('192.168.1.11'), isTrue);
    expect(LocalNetwork.isValidIPv4('256.1.1.1'), isFalse);
    expect(LocalNetwork.isValidIPv4('1.2.3'), isFalse);
    expect(LocalNetwork.isValidIPv4('01.2.3.4'), isFalse);
    expect(LocalNetwork.isValidIPv4('a.b.c.d'), isFalse);
  });

  test('isPrivateIPv4', () {
    expect(LocalNetwork.isPrivateIPv4('10.1.2.3'), isTrue);
    expect(LocalNetwork.isPrivateIPv4('172.16.0.1'), isTrue);
    expect(LocalNetwork.isPrivateIPv4('172.32.0.1'), isFalse);
    expect(LocalNetwork.isPrivateIPv4('192.168.0.10'), isTrue);
    expect(LocalNetwork.isPrivateIPv4('8.8.8.8'), isFalse);
  });

  test('subnetHosts excludes the own address', () {
    final hosts = LocalNetwork.subnetHosts('192.168.1.2');
    expect(hosts, hasLength(253));
    expect(hosts, isNot(contains('192.168.1.2')));
    expect(hosts.first, '192.168.1.1');
    expect(hosts.last, '192.168.1.254');
  });
}
